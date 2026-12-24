import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/sound/services/sound_service.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/preview/seat_layout.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_eleven/tablet/src/draw_to_game_clock.dart';
import 'package:game_eleven/tablet/tablet_board.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
// game_kit 설정 창이 런타임에서 쓰는 provider를 검수 호스트에도 붙입니다.
// ignore: depend_on_referenced_packages
import 'package:provider/provider.dart';
// 검수에서는 저장소를 읽지 않으며 game_kit의 런타임 타입만 구현합니다.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

const _surface = ValueKey('tablet-review-surface');

Future<void> _loadModalFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final root = '../../packages/game_kit/assets/fonts';
  final body = FontLoader('packages/game_kit/IBMPlexSansKR');
  for (final weight in ['Regular', 'SemiBold', 'Bold']) {
    body.addFont(read('$root/IBMPlexSansKR-$weight.ttf'));
  }
  final display = FontLoader('packages/game_kit/SpaceGrotesk')
    ..addFont(read('$root/SpaceGrotesk-Bold.ttf'));
  final serif = FontLoader('packages/game_kit/PlayfairDisplay')
    ..addFont(read('$root/PlayfairDisplay-Black.ttf'));
  final flutterBinary = (Process.runSync('which', ['flutter']).stdout as String)
      .trim();
  final flutterRoot = File(File(flutterBinary).resolveSymbolicLinksSync());
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      read(
        '${flutterRoot.parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    );
  await Future.wait([body.load(), display.load(), serif.load(), icons.load()]);
}

class _ReviewGame implements GameRoomMetadata {
  @override
  String get id => 'eleven';
  @override
  String get name => 'ELEVEN';
  @override
  String get imageUrl => '';
  @override
  String get ruleVideoUrl => '';
}

class _ReviewPlayer implements GameRoomPlayer {
  const _ReviewPlayer(this.uid, this.nickname, this.seatIndex);

  @override
  final String uid;
  @override
  final String nickname;
  @override
  final int seatIndex;
  @override
  String get characterId => '';
  @override
  bool get isConnected => true;
  @override
  String get role => 'player';
  @override
  String get status => 'playing';
  @override
  bool get isPlayer => true;
  @override
  bool get isActive => true;
}

class _ReviewRoom extends GameRoomContext {
  @override
  String? get roomCode => 'ABCDE';
  @override
  GameRoomMetadata? get selectedGame => _ReviewGame();
  @override
  List<GameRoomPlayer> get players => const [
    _ReviewPlayer('a', 'Ann', 0),
    _ReviewPlayer('b', 'Bo', 1),
  ];
  @override
  bool get isLeaving => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReviewPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReviewSoundService implements SoundService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _capture(
  WidgetTester tester,
  ElevenTabletScreen screen,
  String name, {
  bool reveal = true,
  int? resultMs,
  ElevenResultTimeline resultTimeline = ElevenResultTimeline.round,
  int elapsedMs = 0,
  int? displayRound,
  bool showCream = true,
  bool showRing = true,
  int transitionStep = -1,
  bool boardOpen = true,
  double? transitionFlyProgress,
  double? transitionFlattenProgress,
  bool transitionReturned = true,
  Set<int>? flownSlots,
  Set<int>? flattenedSlots,
  double? drawFirstScale,
  bool drawFirstOut = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RepaintBoundary(
        key: _surface,
        child: Scaffold(
          body: ElevenTabletBoardView(
            key: ValueKey(name),
            game: tabletFixture(screen, elapsedMs: elapsedMs),
            screen: screen,
            drawRevealed: reveal,
            resultClock: resultMs == null
                ? null
                : AlwaysStoppedAnimation(
                    resultMs /
                        ElevenV2ResultTimeline.total(
                          resultTimeline,
                        ).inMilliseconds,
                  ),
            resultTimeline: resultTimeline,
            animate: false,
            displayRound: displayRound,
            showCream: showCream,
            showRing: showRing,
            drawTransitionStep: transitionStep,
            boardOpen: boardOpen,
            drawTransition: transitionStep >= 0
                ? tabletFixture(ElevenTabletScreen.t03DrawReveal).public.draw
                : null,
            transitionFlyProgress: transitionFlyProgress,
            transitionFlattenProgress: transitionFlattenProgress,
            transitionReturned: transitionReturned,
            flownSlots: flownSlots,
            flattenedSlots: flattenedSlots,
            drawFirstScale: drawFirstScale,
            drawFirstOut: drawFirstOut,
            onPick: (_) {},
            onRules: () {},
            onSettings: () {},
            onRestart: () {},
            onHome: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull, reason: name);
  await captureElevenReview(
    tester,
    find.byKey(_surface),
    lane: 'v2-lane-b',
    name: name,
  );
}

Future<void> _captureDialog(
  WidgetTester tester, {
  required String name,
  required bool rules,
}) async {
  final room = _ReviewRoom();
  final sound = SoundProvider(
    service: _ReviewSoundService(),
    preferences: _ReviewPreferences(),
  );
  addTearDown(room.dispose);
  addTearDown(sound.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<SoundProvider>.value(
      value: sound,
      child: RepaintBoundary(
        key: _surface,
        child: MaterialApp(
          key: ValueKey('review-dialog-$name'),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevenTabletBoardView(
                game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
                screen: ElevenTabletScreen.t04FirstChoosing,
                animate: false,
                onPick: (_) {},
                onRules: () => unawaited(showElevenTabletRules(context)),
                onSettings: () => unawaited(
                  showElevenTabletSettings(
                    context,
                    provider: room,
                    onRestartGame: () {},
                    onEndGame: () {},
                  ),
                ),
                onRestart: () {},
                onHome: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(
    find.byTooltip(
      rules ? ElevenScreenCopy.menuRules : ElevenScreenCopy.menuSettings,
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: name);
  await captureElevenReview(
    tester,
    find.byKey(_surface),
    lane: 'v2-lane-b',
    name: name,
  );
}

void main() {
  setUpAll(() async {
    await loadElevenTestFonts();
    await _loadModalFonts();
  });

  testWidgets('all Page 1 tablet states', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final screen in ElevenTabletScreen.values.where((s) => s.id != null)) {
      await _capture(tester, screen, screen.id!);
    }
    await _capture(tester, ElevenTabletScreen.t01DrawStart, 'F4B-a');
    await _capture(tester, ElevenTabletScreen.t02DrawSecondPick, 'F4B-b');
  }, skip: !elevenReviewEnabled);

  testWidgets('seat layout felt table (SeatTableC1)', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // 보드 배치: 테이블 (417, 237) 360, 자리 카드 좌우 196px · 위 337px.
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: _surface,
          child: const Material(
            type: MaterialType.transparency,
            child: SizedBox(
              width: 1194,
              height: 834,
              child: Stack(
                children: [
                  Positioned.fill(child: ElevenNoirStage()),
                  Positioned(
                    left: 417,
                    top: 237,
                    width: 360,
                    height: 360,
                    child: ElevenLayoutTable(),
                  ),
                  Positioned(
                    left: 196,
                    top: 337,
                    width: 136,
                    child: ElevenLayoutSeat(seatIndex: 0),
                  ),
                  Positioned(
                    right: 196,
                    top: 337,
                    width: 136,
                    child: ElevenLayoutSeat(seatIndex: 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await captureElevenReview(
      tester,
      find.byKey(_surface),
      lane: 'v2-lane-b',
      name: 'SeatTableC1',
    );
  }, skip: !elevenReviewEnabled);

  testWidgets('actual rules and settings dialog states', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // 규칙 창은 휴대폰과 같은 한 화면 요약판(룰북 B안)이라 넘길 쪽이 없습니다.
    await _captureDialog(tester, name: 'RulesSummary', rules: true);
    await _captureDialog(tester, name: 'Settings', rules: false);
  }, skip: !elevenReviewEnabled);

  testWidgets('specified motion reference frames', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final ms in [0, 200, 330, 1230, 1430]) {
      final screen = ms < 330 || ms >= 1430
          ? ElevenTabletScreen.t03DrawReveal
          : ElevenTabletScreen.t03DrawFirst;
      await _capture(
        tester,
        screen,
        'T03-F4-D-${ms.toString().padLeft(5, '0')}',
        reveal: ms >= 200,
        drawFirstScale: ms == 330 ? 1.04 : 1,
      );
    }
    // 언딤 끝 장면(1.83초 직전) — 다음 연결의 0초 장면과 같아야 한다.
    await _capture(
      tester,
      ElevenTabletScreen.t03DrawFirst,
      'T03-F4-D-01830',
      drawFirstScale: 1,
      drawFirstOut: true,
    );
    // 픽스처의 뽑힌 덱 자리(a 4번, b 10번). 시계로 정지 프레임을 만들고, 날기·납작
    // 시작 순간은 진행도 0으로 고정한다.
    final clock = ElevenDrawToGameClock();
    addTearDown(clock.dispose);
    for (final ms in [0, 1440, 1920, 2520, 2640, 2880, 4560, 6240]) {
      clock.seek(const {4, 10}, Duration(milliseconds: ms));
      await _capture(
        tester,
        ElevenTabletScreen.t04FirstChoosing,
        'DrawToGameV2-${ms.toString().padLeft(5, '0')}',
        transitionStep: clock.step,
        transitionReturned: clock.returned,
        flownSlots: clock.flownSlots,
        flattenedSlots: clock.flattenedSlots,
        transitionFlyProgress: ms == 2640 || ms == 2880 ? 0 : 1,
        transitionFlattenProgress: ms == 4560 ? 0 : 1,
        showRing: !clock.active,
        boardOpen: clock.boardOpen,
      );
    }
    // 카드 모으기(T07/T08-N-D 4.0초, T10/T11-N-D 5.6초) 보드 keyframes 시점.
    for (final screen in [
      ElevenTabletScreen.t07RoundWin,
      ElevenTabletScreen.t08RoundTie,
    ]) {
      for (final ms in [600, 800, 1000, 1200, 1330, 1400, 2500, 2700, 2900]) {
        await _capture(
          tester,
          screen,
          '${screen.id}-${ms.toString().padLeft(5, '0')}',
          resultMs: ms,
        );
      }
    }
    for (final screen in [
      ElevenTabletScreen.t10EarlyEnd,
      ElevenTabletScreen.t11AllRounds,
    ]) {
      for (final ms in [1400, 2900, 3100, 3300, 3430, 4400, 4600, 4800]) {
        await _capture(
          tester,
          screen,
          '${screen.id}-${ms.toString().padLeft(5, '0')}',
          resultMs: ms,
          resultTimeline: ElevenResultTimeline.end,
        );
      }
    }
    for (final ms in [2500, 3100, 3400, 3800]) {
      await _capture(
        tester,
        ElevenTabletScreen.t09RoundIntro,
        'T09-N-R-${ms.toString().padLeft(5, '0')}',
        displayRound: ms < 3100 ? 4 : null,
        showCream: ms >= 3400,
        showRing: ms >= 3800,
      );
    }
    for (final ms in [50000, 51000, 59900]) {
      await _capture(
        tester,
        ElevenTabletScreen.t04FirstChoosing,
        'T04-N-ring-${ms.toString().padLeft(5, '0')}',
        elapsedMs: ms,
      );
    }
  }, skip: !elevenReviewEnabled);
}
