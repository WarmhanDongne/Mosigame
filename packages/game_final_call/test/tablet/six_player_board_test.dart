import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/tablet/animations/center_card_reveal.dart';
import 'package:game_final_call/tablet/providers/game_stage.dart';
import 'package:game_final_call/tablet/screens/seat_geometry.dart';
import 'package:game_final_call/tablet/tablet_board.dart';
import 'package:game_final_call/tablet/widgets/result_overlay.dart';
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

  testWidgets('팀 동반 탈락 문구는 카드 공개와 하트 연출이 끝난 뒤 표시한다', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final game = _BoardGame()..currentPhase = 'roundResult';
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
    game.currentRoundResult = FinalCallRoundResult(
      scores: const {'p0': 20, 'p3': 10},
      lifeLosses: const {'p0': 1, 'p3': 0},
      revealedHands: const {
        'p0': [FinalCallCard(id: 'red_10', color: 'red', value: 10)],
        'p3': [FinalCallCard(id: 'blue_10', color: 'blue', value: 10)],
      },
      automaticCall: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FinalCallTabletGameLayer(
          controller: game,
          stage: FinalCallTabletStage.roundResult,
          flowConfig: buildFinalCallTabletFlowConfig(closingMessage: ''),
          onRoundRevealCompleted: () {},
          onDealingCompleted: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('레드팀 탈락'), findsNothing);
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('레드팀 탈락'), findsNWidgets(2));
  });

  testWidgets('포카드 CALL 연출은 4인과 6인의 선택한 자리배치와 좌석 번호를 따른다', (tester) async {
    const boardSize = Size(1280, 800);
    tester.view.physicalSize = boardSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final playerCount in [4, 6]) {
      for (final mode in SeatLayoutMode.values) {
        final game = _BoardGame()..currentPhase = 'roundResult';
        game.players.removeWhere(
          (uid, _) => int.parse(uid.substring(1)) >= playerCount,
        );
        for (var index = 0; index < playerCount; index++) {
          final uid = 'p$index';
          final player = game.players[uid]!;
          game.players[uid] = FinalCallPlayer(
            uid: player.uid,
            nickname: player.nickname,
            characterId: player.characterId,
            seatIndex: (index + 1) % playerCount,
            team: player.team,
            status: player.status,
            lives: player.lives,
          );
        }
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

        await tester.pumpWidget(
          MaterialApp(
            home: SizedBox(
              width: boardSize.width,
              height: boardSize.height,
              child: FinalCallTabletGameLayer(
                controller: game,
                stage: FinalCallTabletStage.roundResult,
                flowConfig: buildFinalCallTabletFlowConfig(closingMessage: ''),
                seatLayoutMode: mode,
                onRoundRevealCompleted: () {},
                onDealingCompleted: () {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final expectedCenters = finalCallSeatCenters(
          playerCount: playerCount,
          boardSize: boardSize,
          mode: mode,
        );
        for (final player in game.players.values) {
          final seat = find.byKey(
            ValueKey('final-call-four-card-seat-${player.uid}'),
          );
          expect(seat, findsOneWidget);
          final actual = tester.getCenter(seat);
          final expected = expectedCenters[player.seatIndex];
          expect(actual.dx, closeTo(expected.dx, 0.01));
          expect(actual.dy, closeTo(expected.dy, 0.01));
        }

        final titleLayer = find.byKey(
          const ValueKey('final-call-four-card-title-layer'),
        );
        final callerSeatLayer = find.byKey(
          const ValueKey('final-call-four-card-seat-layer-p0'),
        );
        expect(titleLayer, findsOneWidget);
        expect(callerSeatLayer, findsOneWidget);
        final revealStack = tester.widget<Stack>(
          find.ancestor(of: titleLayer, matching: find.byType(Stack)).first,
        );
        final titleWidget = tester.widget<Positioned>(titleLayer);
        final callerSeatWidget = tester.widget<Positioned>(callerSeatLayer);
        expect(
          revealStack.children.indexOf(titleWidget),
          greaterThan(revealStack.children.indexOf(callerSeatWidget)),
          reason: 'FOUR CARD CALL 문구는 좌석 프로필보다 위에 그려져야 합니다.',
        );

        await tester.pumpWidget(const SizedBox.shrink());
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
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(events, ['duck', 'restore', 'ended', 'completed']);

    await tester.pumpWidget(const SizedBox.shrink());
    events.clear();
    await tester.pumpWidget(board());
    expect(events, ['duck']);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(events, ['duck', 'ended']);
  });

  testWidgets('6인 보드는 세 팀의 하트를 표시하고 탈락 팀은 하트 대신 탈락 표시를 유지한다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final game = _BoardGame();
    Widget board() => MaterialApp(
      home: Scaffold(
        body: FinalCallTabletGameLayer(
          controller: game,
          stage: FinalCallTabletStage.playing,
          flowConfig: buildFinalCallTabletFlowConfig(closingMessage: ''),
          onRoundRevealCompleted: () {},
          onDealingCompleted: () {},
        ),
      ),
    );
    await tester.pumpWidget(board());
    await tester.pumpAndSettle();
    for (final team in FinalCallTeam.values) {
      for (var heart = 0; heart < 3; heart++) {
        expect(
          find.byKey(ValueKey('final-call-${team.name}-heart-$heart')),
          findsNWidgets(2),
        );
      }
    }
    for (final uid in ['p2', 'p5']) {
      final player = game.players[uid]!;
      game.players[uid] = FinalCallPlayer(
        uid: uid,
        nickname: player.nickname,
        characterId: player.characterId,
        seatIndex: player.seatIndex,
        team: player.team,
        status: 'eliminated',
        lives: uid == 'p2' ? 0 : 3,
      );
    }
    await tester.pumpWidget(board());
    await tester.pumpAndSettle();
    expect(find.text('그린팀 탈락'), findsNWidgets(2));
    expect(
      find.byKey(const ValueKey('final-call-green-heart-0')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('final-call-blue-heart-0')),
      findsNWidgets(2),
    );
    // Party Pop 테이블: 차례 알약, 덱 카드 위 별 스티커(장수), 라운드
    // 안내를 표시합니다. 덱 장수는 글자 대신 스티커 숫자로만 보입니다.
    expect(find.text('참가자 1 차례예요'), findsOneWidget);
    expect(find.text('덱 17'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(FinalCallDeckCountSticker),
        matching: find.text('17'),
      ),
      findsOneWidget,
    );
    expect(find.text('2라운드 · 같은 색 = 맞은편 짝꿍'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('그린팀 우승 화면은 양쪽 팀원의 이름과 올바른 팀명을 표시한다', (tester) async {
    final winners = _BoardGame().players.values
        .where((p) => p.team == FinalCallTeam.green)
        .toList();
    await tester.pumpWidget(
      MaterialApp(
        home: FinalCallResultOverlay(
          winners: winners,
          winningTeam: FinalCallTeam.green,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('그린팀 승리'), findsOneWidget);
    expect(find.textContaining('참가자 2'), findsOneWidget);
    expect(find.textContaining('참가자 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
