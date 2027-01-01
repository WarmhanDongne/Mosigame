import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_game_start_gate.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/preview/game_menu_preview.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';
import 'package:project00/preview/support/preview_room.dart';

import 'layout_sweep.dart';

final _people = [
  for (var i = 0; i < 8; i++)
    LobbyPlayerView(
      id: 'p$i',
      name: sweepNames[i % sweepNames.length],
      characterAsset: roomCharacters[i % roomCharacters.length].assetPath,
      floatAsset: roomCharacters[i % roomCharacters.length].floatAssetPath,
      moodAsset: roomCharacters[i % roomCharacters.length].moodAssetPath,
      offline: i == 2,
    ),
];

Widget _lobby({
  int count = 8,
  String? game,
  bool boot = false,
  bool buyable = false,
}) => Scaffold(
  body: TabletLobbyPrototype(
    games: previewLobbyGames,
    storeGames: buyable
        ? previewStoreGames.where((game) => !game.owned).toList()
        : previewStoreGames,
    players: _people.take(count).toList(),
    roomCode: 'K7M2Q',
    selectedGameId: game ?? previewLobbyGames.first.id,
    languageCode: 'korean',
    startFromBoot: boot,
    onStartGame: (_) {},
    onOpenTutorial: (_) {},
    onRemovePlayer: (_) {},
    onLanguage: (_) {},
    onCreateRoom: () {},
  ),
);

PlayerLayoutModel _seats(int count) => PlayerLayoutModel(
  players: [
    for (var i = 0; i < count; i++)
      PlayerLayoutPlayer(
        uid: 'p$i',
        nickname: sweepNames[i % sweepNames.length],
        characterId: 'cat',
        seatIndex: i,
      ),
  ],
);

Future<void> Function(WidgetTester) _tap(List<String> keys) => (tester) async {
  for (final key in keys) {
    await tester.tap(find.byKey(ValueKey(key)).first, warnIfMissed: false);
    for (final ms in const [50, 500, 800, 900]) {
      await tester.pump(Duration(milliseconds: ms));
    }
  }
};

/// 표지는 단추와 떠다니는 캐릭터 뒤에서 도는 구에 붙어 있습니다.
final _sphere = RegExp(r'(잘림\(\w+\)|겹침|가림) \| "(파이널콜|라이어스|러시안 룰렛|윷놀이|일레븐)"');

void main() {
  setUpLayoutSweep();
  const settle = [100, 600, 900, 900];
  sweepLayouts(
    '로비 태블릿',
    allow: _sphere,
    devices: sweepTablets,
    scenes: () => {
      '첫 화면': LayoutScene(() => _lobby(boot: true), settle: settle),
      for (final count in const [0, 2, 8])
        '$count명': LayoutScene(() => _lobby(count: count), settle: settle),
      for (final game in previewLobbyGames)
        '고름 ${game.id}': LayoutScene(
          () => _lobby(count: 4, game: game.id),
          settle: settle,
        ),
      '설명 보기': LayoutScene(
        _lobby,
        settle: settle,
        act: _tap(['lobby-see-info']),
      ),
      '상점': LayoutScene(
        _lobby,
        settle: settle,
        act: _tap(['lobby-menu-store']),
      ),
      '상점 사기': LayoutScene(
        () => _lobby(buyable: true),
        settle: settle,
        act: _tap(['lobby-menu-store', 'lobby-store-buy']),
      ),
      '언어': LayoutScene(
        _lobby,
        settle: settle,
        act: _tap(['lobby-menu-language']),
      ),
      '게임 중 메뉴': LayoutScene(
        buildGameMenuPreview,
        settle: settle,
        home: true,
        act: (tester) async {
          await tester.tap(
            find
                .descendant(
                  of: find.byType(TabletGameMenu),
                  matching: find.byType(MosiText),
                )
                .first,
            warnIfMissed: false,
          );
          for (final ms in settle) {
            await tester.pump(Duration(milliseconds: ms));
          }
        },
      ),
      '첫 안내': LayoutScene(
        () => Scaffold(
          body: FirstLaunchGuide(forTablet: true, onFinished: () {}),
        ),
        settle: settle,
      ),
      for (final count in const [2, 4, 6, 8])
        '자리 $count명': LayoutScene(
          () => Scaffold(
            body: PlayerLayoutEditor(
              skin: LobbySeatSkin(game: previewLobbyGames.first),
              initialLayout: _seats(count),
              seatTheme: MosiSeatTheme.finalCall,
              onPrepare: (_) async => true,
              onComplete: (_) {},
              onCancel: () async => false,
            ),
          ),
          settle: settle,
        ),
      '시작': LayoutScene(() {
        final room = PreviewRoom(
          people: [
            for (final (i, name) in sweepNames.indexed)
              PreviewPlayer('p$i', name, 'cat', i, isConnected: i != 1),
          ],
        );
        return Scaffold(
          body: TabletGameStartGate(
            session: GameRecoverySession(),
            roomCode: room.roomCode,
            skin: LobbySeatSkin(game: previewLobbyGames.first, people: room),
            layout: _seats(8),
            child: const SizedBox(),
          ),
        );
      }, settle: settle),
    },
  );
}
