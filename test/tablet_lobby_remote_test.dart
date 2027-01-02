import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_game_picker.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (final ms in const [50, 500, 800, 900]) {
      await tester.pump(Duration(milliseconds: ms));
    }
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await settle(tester);
  }

  void tv(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1280, 720);
    addTearDown(tester.view.reset);
  }

  Widget app(Widget home) => MaterialApp(
    theme: PlatformTheme.light(),
    builder: (_, child) => MosiRemoteControl(child: child!),
    home: Scaffold(body: home),
  );

  bool onPicker() =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<TabletLobbyGamePicker>() !=
      null;

  testWidgets('방향키로 게임을 고르고 위아래로 버튼에 간다', (tester) async {
    tv(tester);
    final picked = <String>[];
    var started = 0;
    await tester.pumpWidget(
      app(
        TabletLobbyPrototype(
          games: previewLobbyGames,
          storeGames: previewStoreGames,
          players: previewLobbyPlayers,
          roomCode: 'K7M2Q',
          selectedGameId: previewLobbyGames.first.id,
          languageCode: 'korean',
          startFromBoot: false,
          onSelectGame: (game) => picked.add(game.id),
          onStartGame: (_) => started++,
        ),
      ),
    );
    await settle(tester);
    expect(onPicker(), isTrue);

    for (final key in [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowLeft,
    ]) {
      await press(tester, key);
      if (!onPicker()) break;
    }
    expect(picked, isNotEmpty);

    // 아래로 계속 가면 표지를 벗어나 버튼에 닿고, 위로 돌아올 수 있습니다.
    for (var i = 0; i < 4 && onPicker(); i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(onPicker(), isFalse);
    expect(MosiRemoteControl.idle, isFalse);
    expect(started, 0);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(onPicker(), isTrue);
  });

  test('게임이 몇 개든 방향키로 모두 닿는다', () {
    for (
      var count = 1;
      count <= LobbySphereGeometry.slotOrder.length;
      count++
    ) {
      final lobby = TabletLobbyController(
        vsync: const TestVSync(),
        reduceMotion: true,
        startFromBoot: false,
        slotCount: count,
        storeCount: 0,
      );
      final reached = {0}, next = [0];
      while (next.isNotEmpty) {
        final from = next.removeLast();
        for (final (rows, columns) in const [
          (1, 0),
          (-1, 0),
          (0, 1),
          (0, -1),
        ]) {
          lobby
            ..select(from)
            ..pickBeside(rows: rows, columns: columns);
          if (reached.add(lobby.selected)) next.add(lobby.selected);
        }
      }
      expect(reached, hasLength(count), reason: '게임 $count개');
      lobby.dispose();
    }
  });

  testWidgets('설명 보기는 확인으로 열고 뒤로 가기로 닫는다', (tester) async {
    tv(tester);
    await tester.pumpWidget(
      app(
        TabletLobbyPrototype(
          games: previewLobbyGames,
          storeGames: previewStoreGames,
          players: previewLobbyPlayers,
          roomCode: 'K7M2Q',
          selectedGameId: previewLobbyGames.first.id,
          languageCode: 'korean',
          startFromBoot: false,
        ),
      ),
    );
    await settle(tester);
    expect(onPicker(), isTrue);
    await press(tester, LogicalKeyboardKey.select);
    await settle(tester);
    expect(find.byType(TabletLobbyGamePicker), findsNothing);
    expect(MosiRemoteControl.idle, isFalse);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(onPicker(), isTrue);
  });

  testWidgets('자리는 확인을 두 번 눌러 서로 바꾼다', (tester) async {
    tv(tester);
    await tester.pumpWidget(
      app(
        PlayerLayoutEditor(
          initialLayout: const PlayerLayoutModel(
            players: [
              PlayerLayoutPlayer(
                uid: 'a',
                nickname: '지우',
                characterId: 'cat',
                seatIndex: 0,
              ),
              PlayerLayoutPlayer(
                uid: 'b',
                nickname: '하준',
                characterId: 'bee',
                seatIndex: 1,
              ),
            ],
          ),
          seatTheme: MosiSeatTheme.finalCall,
          onPrepare: (_) async => true,
          onComplete: (_) {},
          onCancel: () async => false,
        ),
      ),
    );
    await settle(tester);

    FocusNode seat(String name) =>
        Focus.of(tester.element(find.text(name).first));
    Offset at(String name) => tester.getCenter(find.text(name).first);
    final before = {'지우': at('지우'), '하준': at('하준')};
    seat('지우').requestFocus();
    await tester.pump();
    await press(tester, LogicalKeyboardKey.select);
    seat('하준').requestFocus();
    await tester.pump();
    await press(tester, LogicalKeyboardKey.select);
    expect((at('지우') - before['하준']!).distance, lessThan(12));
    expect((at('하준') - before['지우']!).distance, lessThan(12));
  });
}
