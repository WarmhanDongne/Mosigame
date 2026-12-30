import 'dart:math' as math;

// ignore: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/firebase/firebase_options_test.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:game_russian_roulette/game_russian_roulette.dart';
import 'package:game_russian_roulette/game_sounds.dart';
import 'package:game_russian_roulette/src/phone.dart';
import 'package:game_russian_roulette/src/session.dart';
import 'package:game_russian_roulette/src/show_stage.dart';
import 'package:game_russian_roulette/src/show_tokens.dart';
import 'package:game_russian_roulette/src/stage.dart';
import 'package:game_russian_roulette/src/tablet.dart';
import 'package:game_russian_roulette/src/timing.dart';
import 'package:game_russian_roulette/src/view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(() async {
    await Firebase.initializeApp();
    await Firebase.initializeApp(
      name: 'mosigame-test',
      options: TestFirebaseOptions.currentPlatform,
    );
  });

  test('game entrypoint exposes the 2-8 player portrait game', () {
    const game = RussianRouletteGame();
    expect(game.id, 'russian_roulette');
    expect(game.supportedPlayerCounts, [2, 3, 4, 5, 6, 7, 8]);
    expect(game.leaveFunctionName, 'game_russian_roulette_leave_game');
  });

  // 새 휴대폰 결과는 순위 목록 대신 최후의 1인과 내 승패만 크게 알립니다.
  for (final (uid, title, sub) in const [
    ('me', '마지막까지 살았어요!', '최후의 1인이에요'),
    ('second', '아쉽게 졌어요', '최후의 1인은 나'),
  ]) {
    testWidgets('휴대폰 결과는 $uid에게 승패와 최후의 1인을 알려 준다', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final size in const [Size(320, 568), Size(390, 844)]) {
        tester.view.physicalSize = size;
        final args = RussianRouletteSessionArgs(
          roomCode: 'RESULT',
          uid: uid,
          watchPrivate: true,
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              russianRouletteUidProvider.overrideWithValue(uid),
              russianRouletteSessionProvider(
                args,
              ).overrideWith(() => _ResultSession(args)),
            ],
            child: MaterialApp(
              home: RussianRoulettePhoneScreen(
                roomCode: 'RESULT',
                provider: _Room(),
                onExitRoom: () async => true,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 1000));

        expect(find.text(title), findsOneWidget);
        expect(find.text(sub), findsOneWidget);
        // 끝난 게임에는 고르기 버튼이 남지 않습니다.
        expect(find.text('하나를 골라 주세요'), findsNothing);
        final face = tester.widget<ShowPhoneFace>(
          find.byWidgetPredicate((w) => w is ShowPhoneFace && w.size > 100),
        );
        expect(face.characterId, 'milk');
        expect(
          (Offset.zero & size).contains(tester.getCenter(find.text(sub))),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  test('game seats and gun targets share both lobby layout positions', () {
    for (final mode in SeatLayoutMode.values) {
      for (var count = 2; count <= 8; count++) {
        final lobby = normalizedSeatCenters(count, mode: mode);
        for (var index = 0; index < count; index++) {
          final game = RouletteStageGeometry.seatCenter(
            index,
            count,
            mode: mode,
          );
          final expected = Offset(
            lobby[index].dx * RouletteStageGeometry.width,
            lobby[index].dy * RouletteStageGeometry.height,
          );
          expect(
            (game - expected).distance,
            lessThan(.001),
            reason: '$mode, $count players, seat $index',
          );
        }
      }
    }
  });

  test('방패 윗면은 캐릭터 머리와 같은 바깥쪽을 보고 끝은 가운데를 향한다', () {
    final layout = RouletteShowLayout(const Size(1194, 834));
    for (var i = 0; i < 8; i++) {
      final theta = i * math.pi / 4;
      final turn = layout.shieldTurn(theta);
      // 돌리기 전 방패는 위쪽(-y)이 윗면입니다.
      final top = Offset(math.sin(turn), -math.cos(turn));
      final head = Offset.fromDirection(layout.direction(theta));
      expect((top - head).distance, lessThan(1e-9), reason: '자리 $i');
    }
  });

  test('총구와 이름표 사이는 어느 화면 비율에서도 비어 있다', () {
    const u = RouletteShowSpec.unit;
    const gunTip =
        RouletteShowSpec.gunImageUnits * RouletteShowSpec.gunScale / 2;
    for (final size in const [
      Size(1194, 834),
      Size(1024, 768),
      Size(1280, 720),
      Size(1000, 900),
    ]) {
      final layout = RouletteShowLayout(size);
      expect(layout.width * layout.scale, closeTo(size.width, 1e-6));
      expect(layout.height * layout.scale, closeTo(size.height, 1e-6));
      for (var i = 0; i < 16; i++) {
        final theta = i * math.pi / 8;
        final tag = (layout.tag(theta) - layout.center).distance / u;
        // 이름표 두께의 절반(.28)을 빼고도 총구에서 떨어져 있어야 합니다.
        expect(tag - .28 - gunTip, greaterThan(.8), reason: '$size $i');
        expect(tag - .28, greaterThan(RouletteShowSpec.discOuter));
      }
    }
  });

  test('public state is converted into ordered player and action views', () {
    final view = RussianRouletteView.fromPublic({
      'status': 'playing',
      'phase': 'revealing',
      'round': 2,
      'targetUid': 'b',
      'choiceCount': 3,
      'spinCount': 1,
      'players': {
        'b': {
          'nickname': 'B',
          'characterId': 'frog',
          'seatIndex': 1,
          'status': 'alive',
          'shieldLocked': true,
        },
        'a': {
          'nickname': 'A',
          'characterId': 'milk',
          'seatIndex': 0,
          'status': 'eliminated',
        },
      },
      'revealedActions': {'b': 'shield', 'a': 'spin'},
    });

    expect(view.loaded, isTrue);
    expect(view.orderedPlayers.map((player) => player.uid), ['a', 'b']);
    expect(view.players['b']!.shieldLocked, isTrue);
    expect(view.actions['b'], RouletteAction.shield);
    expect(view.aliveCount, 1);
  });

  test('empty state remains a safe loading view', () {
    final view = RussianRouletteView.fromPublic(const {});
    expect(view.loaded, isFalse);
    expect(view.players, isEmpty);
    expect(view.finished, isFalse);
  });

  test('presentation timing keeps tension without dragging the turn', () {
    expect(
      RussianRouletteTiming.revealing(5),
      const Duration(milliseconds: 5300),
    );
    expect(
      RussianRouletteTiming.rotating(3),
      const Duration(milliseconds: 4250),
    );
    expect(
      RussianRouletteTiming.firingHold,
      const Duration(milliseconds: 1400),
    );
    expect(
      RussianRouletteTiming.outcome(blocked: true),
      const Duration(milliseconds: 3200),
    );
    expect(
      RussianRouletteTiming.outcome(blocked: false),
      const Duration(milliseconds: 4200),
    );
  });

  test('phase clock follows the server start time when it is trustworthy', () {
    expect(
      rouletteLocalPhaseStart(
        localNow: 10000,
        serverNow: 50400,
        phaseStartedAt: 50000,
      ),
      9600,
    );
    // 서버 값이 없거나 보정 전이면 받은 순간부터 셉니다.
    expect(
      rouletteLocalPhaseStart(
        localNow: 10000,
        serverNow: null,
        phaseStartedAt: 50000,
      ),
      10000,
    );
    expect(
      rouletteLocalPhaseStart(
        localNow: 10000,
        serverNow: 50400,
        phaseStartedAt: 0,
      ),
      10000,
    );
    // 시계 오차로 음수이거나 지나치게 오래된 값은 믿지 않습니다.
    expect(
      rouletteLocalPhaseStart(
        localNow: 10000,
        serverNow: 49000,
        phaseStartedAt: 50000,
      ),
      10000,
    );
    expect(
      rouletteLocalPhaseStart(
        localNow: 10000,
        serverNow: 200000,
        phaseStartedAt: 50000,
      ),
      10000,
    );
    expect(
      RussianRouletteView.fromPublic(const {
        'phaseStartedAt': 1234,
      }).phaseStartedAt,
      1234,
    );
  });

  test('early phase request stays inside every phase tail', () {
    final lead = RussianRouletteTiming.phaseRequestLead;
    expect(lead < RussianRouletteTiming.revealTail, isTrue);
    expect(lead < RussianRouletteTiming.rotationTail, isTrue);
    expect(lead < RussianRouletteTiming.firingHold, isTrue);
    expect(
      RussianRouletteTiming.gunTurn < RussianRouletteTiming.rotationStep,
      isTrue,
    );
  });

  test('reveal and rotation wait before their first visible step', () {
    expect(RussianRouletteTiming.revealedCount(Duration.zero, 4), 0);
    expect(
      RussianRouletteTiming.revealedCount(const Duration(milliseconds: 699), 4),
      0,
    );
    expect(
      RussianRouletteTiming.revealedCount(RussianRouletteTiming.revealLead, 4),
      1,
    );
    expect(
      RussianRouletteTiming.showsSpinSummary(
        const Duration(milliseconds: 3899),
        4,
      ),
      isFalse,
    );
    expect(
      RussianRouletteTiming.showsSpinSummary(
        const Duration(milliseconds: 3900),
        4,
      ),
      isTrue,
    );
    expect(
      RussianRouletteTiming.completedRotationSteps(
        const Duration(milliseconds: 499),
        3,
      ),
      0,
    );
    expect(
      RussianRouletteTiming.completedRotationSteps(
        RussianRouletteTiming.rotationLead,
        3,
      ),
      1,
    );
    expect(
      RussianRouletteTiming.completedRotationSteps(
        const Duration(milliseconds: 1549),
        3,
      ),
      1,
    );
    expect(
      RussianRouletteTiming.completedRotationSteps(
        const Duration(milliseconds: 1550),
        3,
      ),
      2,
    );
  });

  test('presentation clock does not consume a stalled or inactive gap', () {
    final clock = RoulettePresentationClock();
    clock.tick(Duration.zero, active: true);
    clock.tick(const Duration(milliseconds: 16), active: true);
    expect(clock.nowMilliseconds, 16);

    // 2초 동안 프레임을 못 그려도 다음 프레임에서 2초를 한 번에 소비하지 않습니다.
    clock.tick(const Duration(milliseconds: 2016), active: true);
    expect(
      clock.nowMilliseconds,
      16 + RoulettePresentationClock.maxFrameDelta.inMilliseconds,
    );

    clock.detach();
    clock.tick(const Duration(milliseconds: 4000), active: false);
    clock.tick(const Duration(milliseconds: 5000), active: false);
    clock.detach();
    clock.tick(const Duration(milliseconds: 6000), active: true);
    expect(
      clock.nowMilliseconds,
      16 + RoulettePresentationClock.maxFrameDelta.inMilliseconds,
    );
    clock.tick(const Duration(milliseconds: 6016), active: true);
    expect(
      clock.nowMilliseconds,
      32 + RoulettePresentationClock.maxFrameDelta.inMilliseconds,
    );
  });

  test('gun turn crosses the angle boundary clockwise without reversing', () {
    final from = 350 * math.pi / 180;
    final to = RouletteStageGeometry.clockwiseFrom(from, 10 * math.pi / 180);

    expect(to, greaterThan(from));
    var previous = from;
    for (var step = 0; step <= 100; step++) {
      final progress = RussianRouletteTiming.gunTurnCurve.transform(step / 100);
      final angle = from + (to - from) * progress;
      expect(angle, greaterThanOrEqualTo(previous));
      expect(angle, lessThanOrEqualTo(to));
      previous = angle;
    }
    expect(previous, closeTo(to, 1e-9));
  });

  test(
    'new first turn replays the opening once even when screen setup is late',
    () {
      RussianRouletteView game({
        int round = 1,
        String phase = 'selecting',
        bool paused = false,
        int deadlineAt = 123000,
      }) => RussianRouletteView.fromPublic({
        'status': 'playing',
        'phase': phase,
        'round': round,
        'targetUid': 'a',
        'turnDeadlineAt': deadlineAt,
        'startedAt': 90000,
        'players': {
          'a': {
            'nickname': 'A',
            'characterId': 'frog',
            'seatIndex': 0,
            'status': 'alive',
          },
          'b': {
            'nickname': 'B',
            'characterId': 'milk',
            'seatIndex': 1,
            'status': 'alive',
          },
        },
        if (paused) 'recovery': {'paused': true},
      });

      // 화면 준비가 3초 이상 걸려 예전의 31.5초 조건 아래로 내려가도 재생합니다.
      expect(
        rouletteShouldStartIntro(
          game(),
          presentedStartedAt: 0,
          serverNow: 100000,
        ),
        isTrue,
      );
      // 서버 시각 보정 전에는 기기 시계로 후반이라고 오판하지 않고 새 게임
      // 시작 연출을 보존합니다.
      expect(
        rouletteShouldStartIntro(
          game(),
          presentedStartedAt: 0,
          serverNow: null,
        ),
        isTrue,
      );
      // 같은 게임을 이미 보여 줬거나 연출을 끝낼 시간도 남지 않은 첫 턴
      // 후반·중단 중이면 다시 재생하지 않습니다.
      expect(
        rouletteShouldStartIntro(
          game(),
          presentedStartedAt: 90000,
          serverNow: 100000,
        ),
        isFalse,
      );
      expect(
        rouletteShouldStartIntro(
          game(deadlineAt: 107000),
          presentedStartedAt: 0,
          serverNow: 100000,
        ),
        isFalse,
      );
      expect(
        rouletteShouldStartIntro(
          game(paused: true),
          presentedStartedAt: 0,
          serverNow: 100000,
        ),
        isFalse,
      );
      expect(
        rouletteShouldStartIntro(
          game(round: 2),
          presentedStartedAt: 0,
          serverNow: 100000,
        ),
        isFalse,
      );
    },
  );

  group('연출 단계 예약', () {
    Map<String, dynamic> publicState({
      required String phase,
      bool paused = false,
      String status = 'playing',
    }) => {
      'status': status,
      'phase': phase,
      'round': 2,
      'targetUid': 'a',
      'spinCount': 3,
      'players': {
        'a': {
          'nickname': 'A',
          'characterId': 'frog',
          'seatIndex': 0,
          'status': 'alive',
        },
        'b': {
          'nickname': 'B',
          'characterId': 'milk',
          'seatIndex': 1,
          'status': 'alive',
        },
      },
      if (paused) 'recovery': {'paused': true},
    };

    test('중단 중에는 진행 명령을 예약하지 않는다', () {
      final running = RussianRouletteView.fromPublic(
        publicState(phase: 'revealing'),
      );
      final paused = RussianRouletteView.fromPublic(
        publicState(phase: 'revealing', paused: true),
      );

      expect(roulettePhaseDelay(running), RussianRouletteTiming.revealing(2));
      expect(roulettePhaseDelay(paused), isNull);
    });

    test('첫 시작 준비 중에는 공개된 선택 화면 대신 어두운 시작 프레임을 유지한다', () {
      // 멈춘 동안 서버는 마감 시각을 비웁니다.
      final paused = RussianRouletteView.fromPublic({
        ...publicState(phase: 'selecting', paused: true),
        'round': 1,
        'startedAt': 1000,
      });
      final running = RussianRouletteView.fromPublic({
        ...publicState(phase: 'selecting'),
        'round': 1,
        'startedAt': 1000,
        'turnDeadlineAt': 36340,
      });

      // 아직 이 게임의 시작 연출을 보여 주지 않았으면 어둡게 기다립니다.
      expect(
        rouletteShouldHoldIntroFrame(paused, presentedStartedAt: 0),
        isTrue,
      );
      // 다시 시작한 새 게임도 연출 전이라 어둡게 기다립니다.
      expect(
        rouletteShouldHoldIntroFrame(paused, presentedStartedAt: 500),
        isTrue,
      );
      // 연출을 이미 보여 준 첫 턴 중간 멈춤은 기존 화면을 유지합니다.
      expect(
        rouletteShouldHoldIntroFrame(paused, presentedStartedAt: 1000),
        isFalse,
      );
      expect(
        rouletteShouldHoldIntroFrame(running, presentedStartedAt: 0),
        isFalse,
      );
    });

    test('중단으로 버린 예약은 재개에서 다시 걸린다', () {
      // 태블릿은 식별자가 같으면 다시 예약하지 않습니다. 중단 중 예약을
      // 버리므로 재개의 식별자가 중단 중 식별자와 달라야 연출이 이어집니다.
      for (final phase in ['revealing', 'rotating', 'firing', 'outcome']) {
        final paused = RussianRouletteView.fromPublic(
          publicState(phase: phase, paused: true),
        );
        final resumed = RussianRouletteView.fromPublic(
          publicState(phase: phase),
        );
        expect(roulettePhaseDelay(paused), isNull, reason: phase);
        expect(roulettePhaseDelay(resumed), isNotNull, reason: phase);
        expect(
          roulettePhaseKey(resumed),
          isNot(roulettePhaseKey(paused)),
          reason: phase,
        );
      }
    });

    test('선택 단계와 종료는 태블릿이 단계를 넘기지 않는다', () {
      expect(
        roulettePhaseDelay(
          RussianRouletteView.fromPublic(publicState(phase: 'selecting')),
        ),
        isNull,
      );
      expect(
        roulettePhaseDelay(
          RussianRouletteView.fromPublic(
            publicState(phase: 'outcome', status: 'finished'),
          ),
        ),
        isNull,
      );
    });

    test('같은 단계의 진행 중 상태는 한 번만 예약된다', () {
      final first = RussianRouletteView.fromPublic(
        publicState(phase: 'rotating'),
      );
      final again = RussianRouletteView.fromPublic(
        publicState(phase: 'rotating'),
      );
      expect(roulettePhaseKey(again), roulettePhaseKey(first));
    });
  });

  testWidgets('supplied audio files are included in the package bundle', (
    tester,
  ) async {
    for (final asset in [
      RussianRouletteSounds.background,
      ...RussianRouletteSounds.preloadTargets,
    ]) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(0), reason: asset);
    }
  });

  testWidgets('태블릿 화면은 작은 분할 화면과 16:9 화면에서도 넘치지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final size in const [
      Size(900, 600),
      Size(960, 600),
      Size(1280, 720),
      Size(1366, 1024),
    ]) {
      tester.view.physicalSize = size;
      const args = RussianRouletteSessionArgs(
        roomCode: 'SIZES',
        uid: 'controller',
        watchPrivate: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            russianRouletteUidProvider.overrideWithValue('controller'),
            russianRouletteSessionProvider(
              args,
            ).overrideWith(() => _RotatingSession(args)),
          ],
          child: MaterialApp(
            home: RussianRouletteTabletScreen(
              roomCode: 'SIZES',
              provider: _Room(),
              playerLayout: _tabletLayout,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('회전 마지막 칸을 그린 뒤 빌드 밖에서 사격 단계 전환을 요청한다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const args = RussianRouletteSessionArgs(
      roomCode: 'SPIN1',
      uid: 'controller',
      watchPrivate: false,
    );
    final session = _RotatingSession(args);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          russianRouletteUidProvider.overrideWithValue('controller'),
          russianRouletteSessionProvider(args).overrideWith(() => session),
        ],
        child: MaterialApp(
          home: RussianRouletteTabletScreen(
            roomCode: 'SPIN1',
            provider: _Room(),
            playerLayout: _tabletLayout,
          ),
        ),
      ),
    );

    // 한 칸 회전(2.15초)에서 조기 요청 0.3초를 뺀 1.85초까지 실제 프레임을
    // 진행합니다. 마지막 build 중 provider를 변경하면 이 테스트가 예외로
    // 실패하고, 프레임 뒤 정상 요청되면 한 번만 기록됩니다.
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(session.completePhaseCalls, 1);
    expect(session.state.publicState['phase'], 'firing');
  });

  testWidgets('표지가 다 걷힌 뒤 총 시작 연출을 첫 프레임부터 재생한다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const args = RussianRouletteSessionArgs(
      roomCode: 'COVER1',
      uid: 'controller',
      watchPrivate: false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          russianRouletteUidProvider.overrideWithValue('controller'),
          russianRouletteSessionProvider(
            args,
          ).overrideWith(() => _SelectingSession(args)),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                GameCoverEntryPageRoute<void>(
                  cover: (_) => const ColoredBox(color: Colors.black),
                  pageBuilder: (_, _, _) => RussianRouletteTabletScreen(
                    roomCode: 'COVER1',
                    provider: _Room(),
                    playerLayout: _tabletLayout,
                  ),
                ),
              ),
              child: const Text('게임 열기'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('게임 열기'));
    await tester.pump();
    // 게임 화면은 표지 아래에서 먼저 만들어지지만, 실제 기기 프레임처럼
    // 50ms씩 흘려도 총 등장 시간은 소비되지 않아야 합니다.
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final coveredStage = tester.widget<RouletteShowStage>(
      find.byType(RouletteShowStage),
    );
    expect(coveredStage.introMs, 0);
    expect(coveredStage.model.cylinderReveal, 0);
    expect(coveredStage.model.gunPose?.roll, 90);

    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final openedStage = tester.widget<RouletteShowStage>(
      find.byType(RouletteShowStage),
    );
    expect(openedStage.introMs, 0);
    expect(openedStage.model.cylinderReveal, 0);
    expect(openedStage.model.gunPose?.roll, 90);

    // 연출 시계는 긴 프레임을 50ms로 제한하므로 실제 기기처럼 두 프레임으로
    // 100ms를 흘립니다. 완료 시 clock을 잘못 detach하면 여전히 50ms만 누적돼
    // 이 검사가 실패합니다.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    final startedStage = tester.widget<RouletteShowStage>(
      find.byType(RouletteShowStage),
    );
    expect(startedStage.introMs, greaterThan(50));
    expect(startedStage.model.cylinderReveal, greaterThan(0));
    expect(startedStage.model.gunPose?.roll, 90);
    expect(tester.takeException(), isNull);
  });

  group('시작 연출 총', () {
    final game = RussianRouletteView.fromPublic({
      'status': 'playing',
      'phase': 'selecting',
      'round': 1,
      'targetUid': 'b',
      'players': {
        'a': {
          'nickname': 'A',
          'characterId': 'frog',
          'seatIndex': 0,
          'status': 'alive',
        },
        'b': {
          'nickname': 'B',
          'characterId': 'milk',
          'seatIndex': 1,
          'status': 'alive',
        },
        'c': {
          'nickname': 'C',
          'characterId': 'frog',
          'seatIndex': 2,
          'status': 'alive',
        },
      },
    });

    test('눕혀 놓았다가 첫 불빛이 켜질 때 세워져 내려앉는다', () {
      expect(rouletteIntroGunPose(100)!.roll, 90);
      expect(rouletteIntroGunPose(600)!.roll, 90);
      // 세우는 중에는 들렸다가(그림자가 멀어짐) 굴러 섭니다.
      final rising = rouletteIntroGunPose(900)!;
      expect(rising.lift, greaterThan(0));
      expect(rising.roll, lessThan(90));
      // 첫 불빛(1.2초)에 판에 닿아 먼지가 일기 시작합니다.
      final landed = rouletteIntroGunPose(1200)!;
      expect(landed.lift, closeTo(0, .01));
      expect(landed.dust, closeTo(0, .01));
      // 다 세우고 먼지도 걷히면 평소 총과 같습니다.
      expect(rouletteIntroGunPose(1800), isNull);
    });

    test('총은 처음부터 첫 총구 대상 쪽을 보고 돌지 않는다', () {
      final aims = {
        for (final ms in [100, 1200, 1700, 2200, 3000])
          rouletteIntroFrame(game, ms).desiredAim,
      };
      expect(aims, hasLength(1));
      expect(rouletteIntroFrame(game, 3000).gunPose, isNull);
    });
  });
}

class _ResultSession extends RussianRouletteSessionController {
  _ResultSession(super.args);

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  RussianRouletteSessionState build() => const RussianRouletteSessionState(
    loading: false,
    publicState: {
      'status': 'finished',
      'phase': 'finished',
      'round': 5,
      'winnerUid': 'me',
      'players': {
        'me': {
          'nickname': '나',
          'characterId': 'milk',
          'seatIndex': 0,
          'status': 'alive',
          'rank': 1,
        },
        'second': {
          'nickname': '두 번째',
          'characterId': 'frog',
          'seatIndex': 1,
          'status': 'eliminated',
          'rank': 2,
        },
        'third': {
          'nickname': '세 번째',
          'characterId': 'water',
          'seatIndex': 2,
          'status': 'eliminated',
          'rank': 3,
        },
      },
    },
  );

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

const _tabletLayout = PlayerLayoutModel(
  players: [
    PlayerLayoutPlayer(
      uid: 'a',
      nickname: 'A',
      characterId: 'frog',
      seatIndex: 0,
    ),
    PlayerLayoutPlayer(
      uid: 'b',
      nickname: 'B',
      characterId: 'milk',
      seatIndex: 1,
    ),
  ],
);

class _RotatingSession extends RussianRouletteSessionController {
  _RotatingSession(super.args);

  int completePhaseCalls = 0;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  static const _rotating = {
    'status': 'playing',
    'phase': 'rotating',
    'round': 2,
    'targetUid': 'b',
    'spinCount': 1,
    'players': {
      'a': {
        'nickname': 'A',
        'characterId': 'frog',
        'seatIndex': 0,
        'status': 'alive',
      },
      'b': {
        'nickname': 'B',
        'characterId': 'milk',
        'seatIndex': 1,
        'status': 'alive',
      },
    },
    'revealedActions': {'a': 'none', 'b': 'spin'},
  };

  @override
  RussianRouletteSessionState build() =>
      const RussianRouletteSessionState(loading: false, publicState: _rotating);

  @override
  Future<bool> execute(Future<Object?> Function() command) async {
    completePhaseCalls += 1;
    state = state.copyWith(
      publicState: {...state.publicState, 'phase': 'firing'},
    );
    return true;
  }

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _SelectingSession extends RussianRouletteSessionController {
  _SelectingSession(super.args);

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  RussianRouletteSessionState build() => const RussianRouletteSessionState(
    loading: false,
    publicState: {
      'status': 'playing',
      'phase': 'selecting',
      'round': 1,
      'startedAt': 1000,
      'turnDeadlineAt': 9999999999999,
      'targetUid': 'b',
      'players': {
        'a': {
          'nickname': 'A',
          'characterId': 'frog',
          'seatIndex': 0,
          'status': 'alive',
        },
        'b': {
          'nickname': 'B',
          'characterId': 'milk',
          'seatIndex': 1,
          'status': 'alive',
        },
      },
    },
  );

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}
