import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_art.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_motion.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/preview/lobby_game_cover_preview.dart';

const _games = <LobbyGameView>[
  LobbyGameView(id: 'final_call', name: '파이널콜', players: '2–6', playTime: 15),
  LobbyGameView(id: 'eleven', name: '일레븐', players: '2–4', playTime: 15),
];

LobbyCoverMotionPhase _motionOf(WidgetTester tester, String id) => tester
    .widget<LobbyGameCover>(
      find.byWidgetPredicate(
        (widget) => widget is LobbyGameCover && widget.game.id == id,
      ),
    )
    .motion;

void main() {
  test('네 게임은 표지 그림과 미리보기 영상을 함께 가진다', () {
    for (final id in [
      'final_call',
      'russian_roulette',
      'yut',
      'strategy_yut',
    ]) {
      final art = LobbyCoverArt.of(id);
      expect(art, isNotNull, reason: id);
      expect(art!.image.path, endsWith('.webp'));
      expect(
        art.preview,
        'packages/game_kit/${art.image.path.replaceFirst('.webp', '.mp4')}',
      );
    }
    expect(LobbyCoverArt.of('eleven'), isNull);
  });

  testWidgets('설명 보기로 다 커진 뒤에만 고른 표지가 움직이고 작아지면 멈춘다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TabletLobbyPrototype(
            games: _games,
            players: <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: 'final_call',
            startFromBoot: false,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(_motionOf(tester, 'final_call'), LobbyCoverMotionPhase.still);

    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is LobbyGameCover && widget.game.id == 'final_call',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_motionOf(tester, 'final_call'), LobbyCoverMotionPhase.ready);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(_motionOf(tester, 'final_call'), LobbyCoverMotionPhase.playing);

    await tester.tap(find.byKey(const ValueKey('lobby-detail-back')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_motionOf(tester, 'final_call'), LobbyCoverMotionPhase.still);
    await tester.pump(const Duration(milliseconds: 900));
    // 영상을 재생할 수 없는 환경에서도 표지 그림만으로 화면이 유지됩니다.
    expect(tester.takeException(), isNull);
  });

  testWidgets('표지 Preview가 독립 실행된다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(buildLobbyGameCoverPreview());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LobbyGameCover), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
