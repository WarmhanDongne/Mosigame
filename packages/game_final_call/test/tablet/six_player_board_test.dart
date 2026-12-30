import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/tablet/providers/game_stage.dart';
import 'package:game_final_call/tablet/screens/seat_geometry.dart';
import 'package:game_final_call/tablet/show/show_stage.dart';
import 'package:game_final_call/tablet/show/show_tokens.dart';
import 'package:game_final_call/tablet/tablet_board.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';

class _BoardGame extends Fake implements FinalCallController {
  String currentPhase = 'playing';
  FinalCallRoundResult? currentRoundResult;
  @override
  final Map<String, FinalCallPlayer> players = {
    for (var i = 0; i < 6; i++)
      'p$i': FinalCallPlayer(
        uid: 'p$i',
        nickname: '참가자 $i',
        characterId: 'frog',
        seatIndex: i,
        team: FinalCallTeam.values[i % 3],
        status: 'alive',
        lives: 3,
      ),
  };
  @override
  int get round => 2;
  @override
  FinalCallCard get discardCard =>
      const FinalCallCard(id: 'red_5', color: 'red', value: 5);
  @override
  FinalCallDiscardEvent? get discardEvent => null;
  @override
  String? get pendingDrawUid => null;
  @override
  String? get pendingDrawSource => null;
  @override
  String? get turnUid => 'p1';
  @override
  FinalCallPlayer? get turnPlayer => players[turnUid];
  @override
  int? get turnDeadlineAt => null;
  @override
  String? get callerUid => null;
  @override
  String get phase => currentPhase;
  @override
  FinalCallRoundResult? get roundResult => currentRoundResult;
  @override
  int get deckRemainingCount => 17;
}

void main() {
  test('좌석 프로필은 가운데 테이블을 바라보도록 돌아간다', () {
    const boardSize = Size(1200, 800);
    double rotation(Offset center) =>
        finalCallSeatRotationForCenter(center: center, boardSize: boardSize);
    // 위·아래·좌·우 자리는 그 변의 사람이 똑바로 읽는 각도입니다.
    expect(rotation(const Offset(600, 80)), closeTo(math.pi, 1e-9));
    expect(rotation(const Offset(600, 720)), closeTo(0, 1e-9));
    expect(rotation(const Offset(1120, 400)), closeTo(-math.pi / 2, 1e-9));
    expect(rotation(const Offset(80, 400)), closeTo(math.pi / 2, 1e-9));
    // 모서리 자리는 테이블 중심을 향하는 대각선 각도입니다.
    const corner = Offset(1000, 100);
    final angle = rotation(corner);
    // 프로필의 위(0, -1)를 돌린 방향이 테이블 중심을 가리키고, 아래는 그
    // 자리에 앉은 사람 쪽입니다.
    final up = Offset(math.sin(angle), -math.cos(angle));
    final toCenter = boardSize.center(Offset.zero) - corner;
    final cosine =
        (up.dx * toCenter.dx + up.dy * toCenter.dy) / toCenter.distance;
    expect(cosine, closeTo(1, 1e-9));
  });

  test('4인 게임 프로필과 자리배치는 모서리가 아닌 네 면의 같은 좌표를 쓴다', () {
    const boardSize = Size(1280, 800);
    const expected = [
      Offset(640, 128),
      Offset(1075.2, 400),
      Offset(640, 672),
      Offset(204.8, 400),
    ];
    final gameCenters = finalCallSeatCenters(
      playerCount: 4,
      boardSize: boardSize,
    );
    expect(gameCenters.length, expected.length);
    for (var index = 0; index < expected.length; index++) {
      expect(gameCenters[index].dx, closeTo(expected[index].dx, 1e-9));
      expect(gameCenters[index].dy, closeTo(expected[index].dy, 1e-9));
    }

    const cardSize = Size(220, 92);
    final setupPositions = finalCallSeatingCardTopLeftPositions(
      playerCount: 4,
      boardSize: boardSize,
      cardSize: cardSize,
    );
    final setupCenters = setupPositions
        .map(
          (position) => Offset(
            position.dx * boardSize.width + cardSize.width / 2,
            position.dy * boardSize.height + cardSize.height / 2,
          ),
        )
        .toList(growable: false);
    for (var index = 0; index < gameCenters.length; index++) {
      expect(setupCenters[index].dx, closeTo(gameCenters[index].dx, 1e-9));
      expect(setupCenters[index].dy, closeTo(gameCenters[index].dy, 1e-9));
    }
  });

  test('6인 좌석은 네 면 위에 있고 반대 좌석끼리 같은 팀이다', () {
    const boardSize = Size(1280, 800);
    final centers = finalCallSeatCenters(playerCount: 6, boardSize: boardSize);
    for (final center in centers) {
      final normalized = Offset(
        center.dx / boardSize.width,
        center.dy / boardSize.height,
      );
      final onFace =
          (normalized.dx - 0.16).abs() < 1e-9 ||
          (normalized.dx - 0.84).abs() < 1e-9 ||
          (normalized.dy - 0.16).abs() < 1e-9 ||
          (normalized.dy - 0.84).abs() < 1e-9;
      expect(onFace, isTrue);
    }
    for (var seat = 0; seat < 3; seat++) {
      final oppositePair = centers[seat] + centers[seat + 3];
      final tableCenter = boardSize.center(Offset.zero) * 2;
      expect(oppositePair.dx, closeTo(tableCenter.dx, 1e-9));
      expect(oppositePair.dy, closeTo(tableCenter.dy, 1e-9));
    }
  });

  test('이번에 잃은 하트와 탈락은 카드 공개가 끝날 때까지 숨긴다', () {
    final game = _BoardGame();
    for (final uid in ['p0', 'p3']) {
      final player = game.players[uid]!;
      game.players[uid] = FinalCallPlayer(
        uid: uid,
        nickname: player.nickname,
        characterId: player.characterId,
        seatIndex: player.seatIndex,
        team: player.team,
        status: 'eliminated',
        lives: uid == 'p0' ? 0 : 3,
      );
    }
    final plan = FinalCallRevealPlan(
      game.players,
      const FinalCallRoundResult(
        scores: {'p0': 20, 'p3': 10},
        lifeLosses: {'p0': 1, 'p3': 0},
        revealedHands: {
          'p0': [FinalCallCard(id: 'red_10', color: 'red', value: 10)],
          'p3': [FinalCallCard(id: 'blue_10', color: 'blue', value: 10)],
        },
        automaticCall: false,
      ),
    );
    final before = plan.seats(0).first;
    expect(before.out, isFalse);
    expect(before.player.lives, 1);
    expect(before.lost, isFalse);
    expect(before.score, isNull);
    final after = plan.seats(plan.total.toDouble()).first;
    expect(after.score, 20);
    expect(after.lost, isTrue);
    expect(after.popping, 1);
    expect(plan.seats(plan.total.toDouble())[3].lost, isFalse);
  });

  test('포카드는 선언자의 네 장만 펼치고 상대팀의 하트를 터뜨린다', () {
    final game = _BoardGame();
    FinalCallShowModel at(double elapsed) => finalCallFourCardModel(
      players: game.players,
      result: const FinalCallRoundResult(
        scores: {},
        lifeLosses: {'p1': 1},
        revealedHands: {
          'p0': [
            FinalCallCard(id: 'red_7', color: 'red', value: 7),
            FinalCallCard(id: 'blue_7', color: 'blue', value: 7),
            FinalCallCard(id: 'green_7', color: 'green', value: 7),
            FinalCallCard(id: 'yellow_7', color: 'yellow', value: 7),
          ],
        },
        automaticCall: false,
        callerUid: 'p0',
        callerFourOfAKind: true,
      ),
      round: 2,
      deckCount: 10,
      mode: SeatLayoutMode.sides,
      elapsed: elapsed,
    );
    expect(at(0).seats.first.shine, isFalse);
    final done = at(5600);
    // 총점은 알리지 않고 네 장만 빛냅니다.
    expect(done.seats.every((seat) => seat.score == null), isTrue);
    expect(done.seats.first.shine, isTrue);
    expect(done.seats.first.open, 1);
    expect(done.seats[2].cards, isEmpty);
    expect(done.seats[2].open, 0);
    expect(done.seats[1].lost, isTrue);
    expect(done.seats[2].lost, isFalse);
  });

  test('좌석 이름은 그 자리에 앉은 사람 쪽에서 똑바로 읽힌다', () {
    for (final count in [4, 6]) {
      for (final mode in SeatLayoutMode.values) {
        final layout = FinalCallShowLayout(const Size(1194, 834), count, mode);
        for (final center in finalCallNormalizedSeatCenters(
          count,
          mode: mode,
        )) {
          final place = layout.place(center);
          final down = Offset(-math.sin(place.turn), math.cos(place.turn));
          expect((down - place.out).distance, lessThan(1e-6));
          expect(place.at.dx, inInclusiveRange(0, layout.width));
          expect(place.at.dy, inInclusiveRange(0, 834));
        }
      }
    }
  });

  test('캐릭터·이름표·카드·회전판은 어느 화면 비율에서도 서로 가리지 않는다', () {
    const u = FinalCallShowSpec.unit;
    // 발 아래로 내려오는 그림과 이름표·카드 두께의 절반입니다(판 좌표).
    const paw = .4, name = .29, card = .37;
    expect(
      FinalCallShowSpec.nameIn - name,
      greaterThanOrEqualTo(FinalCallShowSpec.footIn + paw),
    );
    expect(
      FinalCallShowSpec.handIn - card,
      greaterThanOrEqualTo(FinalCallShowSpec.nameIn + name - .01),
    );
    for (final size in const [
      Size(1194, 834),
      Size(1024, 768),
      Size(1280, 720),
      Size(1000, 900),
    ]) {
      for (final count in [2, 4, 6]) {
        for (final mode in SeatLayoutMode.values) {
          final layout = FinalCallShowLayout(size, count, mode);
          expect(layout.width / layout.height, closeTo(size.aspectRatio, 1e-6));
          final screen = Offset.zero & Size(layout.width, layout.height);
          for (final center in finalCallNormalizedSeatCenters(
            count,
            mode: mode,
          )) {
            final place = layout.place(center);
            final reason = '$size $count명 $mode';
            final hand = place.plus(
              -FinalCallShowSpec.handIn * layout.seatScale,
              0,
            );
            expect(
              (hand - layout.center).distance / u,
              greaterThan(FinalCallShowSpec.tableInner + card),
              reason: reason,
            );
            for (final side in [-.7, 0.0, .7]) {
              final heart = place.balloon(
                (place.balloonReach + .1) * layout.seatScale,
                side * layout.seatScale,
              );
              expect(
                screen.deflate(.3 * u).contains(heart),
                isTrue,
                reason: reason,
              );
            }
          }
        }
      }
    }
  });

  test('여섯 명은 가운데 원 둘레에 같은 거리·같은 간격으로 앉는다', () {
    for (final mode in SeatLayoutMode.values) {
      final layout = FinalCallShowLayout(const Size(1194, 834), 6, mode);
      final places = [
        for (final center in finalCallNormalizedSeatCenters(6, mode: mode))
          layout.place(center),
      ];
      for (var i = 0; i < 6; i++) {
        final from = places[i].at - layout.center;
        final next = places[(i + 1) % 6].at - layout.center;
        expect(from.distance, closeTo(next.distance, 1e-6));
        // 자리 순서가 그대로이고 옆 사람과 정확히 60° 떨어집니다.
        final gap = (next.direction - from.direction) % (math.pi * 2);
        expect(gap, closeTo(math.pi / 3, 1e-6), reason: '$mode $i');
        expect((from / from.distance - places[i].out).distance, lessThan(1e-6));
      }
    }
  });

  testWidgets('포카드 CALL 연출은 완료와 조기 해제에서 BGM 감쇠를 한 번씩 끝낸다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final game = _BoardGame()..currentPhase = 'roundResult';
    game.currentRoundResult = FinalCallRoundResult(
      scores: const {},
      lifeLosses: const {},
      revealedHands: const {
        'p0': [
          FinalCallCard(id: 'red_7', color: 'red', value: 7),
          FinalCallCard(id: 'blue_7', color: 'blue', value: 7),
          FinalCallCard(id: 'green_7', color: 'green', value: 7),
          FinalCallCard(id: 'yellow_7', color: 'yellow', value: 7),
        ],
      },
      automaticCall: false,
      callerUid: 'p0',
      callerFourOfAKind: true,
    );
    final events = <String>[];
    Widget board() => MaterialApp(
      home: FinalCallTabletGameLayer(
        controller: game,
        stage: FinalCallTabletStage.roundResult,
        flowConfig: buildFinalCallTabletFlowConfig(closingMessage: ''),
        onRoundRevealCompleted: () => events.add('completed'),
        onDealingCompleted: () {},
        onFourCardRevealStarted: () => events.add('duck'),
        onFourCardRevealEnding: () => events.add('restore'),
        onFourCardRevealEnded: () => events.add('ended'),
      ),
    );

    await tester.pumpWidget(board());
    expect(events, ['duck']);
    // 무대는 계속 움직이므로 정해진 연출 시간만큼만 흘려보냅니다.
    for (var i = 0; i < 64; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(events, ['duck', 'restore', 'ended', 'completed']);

    await tester.pumpWidget(const SizedBox.shrink());
    events.clear();
    await tester.pumpWidget(board());
    expect(events, ['duck']);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(events, ['duck', 'ended']);
  });

  testWidgets('6인 보드는 모두의 이름과 라운드를 표시한다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = _BoardGame();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FinalCallTabletGameLayer(
            controller: game,
            stage: FinalCallTabletStage.playing,
            flowConfig: buildFinalCallTabletFlowConfig(closingMessage: ''),
            onRoundRevealCompleted: () {},
            onDealingCompleted: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 6; i++) {
      expect(find.text('참가자 $i'), findsOneWidget);
    }
    expect(find.text('2라운드'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
