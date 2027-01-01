import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_game_start_loading.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_game_start_gate.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/preview/support/preview_room.dart';

/// 게임 화면을 덮은 시작 화면이 준비 신호에 맞춰 걷히는지 봅니다.
void main() {
  const games = [
    'final_call',
    'russian_roulette',
    'yut',
    'strategy_yut',
    'heavy_thirteen',
    'mafia',
    'liars_poker',
    'eleven',
  ];
  LobbyGameView view(String id) =>
      LobbyGameView(id: id, name: '게임 이름', players: '', playTime: 0);

  Future<void> pumpGate(
    WidgetTester tester,
    GameRecoverySession session, {
    bool showsFailure = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: GameStartGate(
        session: session,
        limit: GameStartSpec.phoneLimit,
        showsFailure: showsFailure,
        loading: (_, stage) => Text('로딩 ${stage.name}'),
        child: const Text('게임'),
      ),
    ),
  );

  void ready(GameRecoverySession session) => session
    ..localUsable = true
    ..serverConfirmed = true
    ..changed();

  Future<void> lift(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(GameStartSpec.ready);
    await tester.pumpAndSettle();
  }

  testWidgets('지난 게임의 준비 값은 믿지 않고, 새 알림이 온 뒤에 걷힌다', (tester) async {
    final session = GameRecoverySession()
      ..localUsable = true
      ..serverConfirmed = true;
    await pumpGate(tester, session);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('로딩 opening'), findsOneWidget);
    ready(session);
    await lift(tester);
    expect(find.textContaining('로딩'), findsNothing);
    expect(find.text('게임'), findsOneWidget);
  });

  testWidgets('서버가 모두를 기다리며 멈춰 있는 동안에는 걷지 않는다', (tester) async {
    final session = GameRecoverySession()
      ..publicValue = {
        'recovery': {'paused': true, 'purpose': 'initialReadiness'},
      };
    await pumpGate(tester, session);
    ready(session);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('로딩 checking'), findsOneWidget);
    session.publicValue = const {};
    session.changed();
    await lift(tester);
    expect(find.textContaining('로딩'), findsNothing);
  });

  testWidgets('이미 멈춘 게임에 돌아오면 바로 걷어 중단 안내를 보여 준다', (tester) async {
    final session = GameRecoverySession()
      ..publicValue = {
        'recovery': {'paused': true, 'purpose': 'recovery'},
      };
    await pumpGate(tester, session);
    session.changed();
    await tester.pumpAndSettle();
    expect(find.textContaining('로딩'), findsNothing);
  });

  testWidgets('신호가 끝내 오지 않아도 정한 시간이 지나면 게임 화면을 보여 준다', (tester) async {
    await pumpGate(tester, GameRecoverySession());
    await tester.pump(GameStartSpec.phoneLimit);
    await tester.pumpAndSettle();
    expect(find.textContaining('로딩'), findsNothing);
  });

  testWidgets('휴대폰은 실패하면 걷고, 태블릿은 실패를 보여 준 뒤 다시 이어 간다', (tester) async {
    final phone = GameRecoverySession();
    await pumpGate(tester, phone);
    phone
      ..recoveryError = 'x'
      ..changed();
    await tester.pumpAndSettle();
    expect(find.textContaining('로딩'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    final tablet = GameRecoverySession();
    await pumpGate(tester, tablet, showsFailure: true);
    tablet
      ..recoveryError = 'x'
      ..changed();
    await tester.pump();
    expect(find.text('로딩 failed'), findsOneWidget);
    tablet.recoveryError = null;
    ready(tablet);
    await lift(tester);
    expect(find.textContaining('로딩'), findsNothing);
  });

  for (final id in games) {
    testWidgets('$id 태블릿과 휴대폰 시작 화면이 넘치지 않는다', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      final room = PreviewRoom(gameId: id);
      for (final size in const [Size(1194, 834), Size(1024, 768)]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: TabletGameStartGate(
              session: GameRecoverySession(),
              roomCode: room.roomCode,
              skin: LobbySeatSkin(game: view(id), people: room),
              layout: PlayerLayoutModel(
                players: [
                  for (final player in room.players)
                    PlayerLayoutPlayer(
                      uid: player.uid,
                      nickname: player.nickname,
                      characterId: player.characterId,
                      seatIndex: player.seatIndex,
                    ),
                ],
              ),
              child: const SizedBox(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull, reason: '$size');
        expect(find.byType(TabletGameStartLoading), findsOneWidget);
        expect(find.text('민서님 휴대폰을 기다리고 있어요'), findsOneWidget);
      }
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(568, 320),
        Size(844, 390),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: PhoneGameStartLoading(
              game: view(id),
              room: room,
              uid: 'p1',
              stage: GameStartStage.opening,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull, reason: '$size');
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
