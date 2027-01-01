import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/preview/support/preview_chrome.dart';

/// 새 로비 디자인의 자리 배치와, 설정 완료 뒤 표지가 커지며 게임으로 넘어가는
/// 연출을 서버 없이 확인합니다.
///
/// `flutter run -t lib/preview/new_gui_seat_preview.dart`
void main() => runApp(buildNewGuiSeatPreview());

Widget buildNewGuiSeatPreview() => const MosigamePreviewApp(
  title: '새 자리 배치 Preview',
  home: _NewGuiSeatPreview(),
);

class _NewGuiSeatPreview extends StatefulWidget {
  const _NewGuiSeatPreview();

  @override
  State<_NewGuiSeatPreview> createState() => _NewGuiSeatPreviewState();
}

class _NewGuiSeatPreviewState extends State<_NewGuiSeatPreview> {
  static const _people = <(String, String)>[
    ('민준', 'kindbear'),
    ('지우', 'bee'),
    ('현서', 'hedgehog'),
    ('서윤', 'whale'),
    ('도윤이다', 'frog'),
    ('하은', 'dice'),
    ('시우', 'kindbear'),
    ('유나', 'bee'),
    ('준호', 'hedgehog'),
    ('수아', 'whale'),
    ('은우', 'frog'),
    ('다인', 'dice'),
  ];
  static const _counts = <int>[2, 3, 4, 6, 9, 12];

  static const _games = <LobbyGameView>[
    LobbyGameView(
      id: 'final_call',
      name: '파이널 콜',
      players: '4, 6',
      playTime: 20,
    ),
    LobbyGameView(
      id: 'russian_roulette',
      name: '러시안 룰렛',
      players: '2–8',
      playTime: 10,
    ),
    LobbyGameView(id: 'yut', name: '윷놀이', players: '2–4', playTime: 20),
    LobbyGameView(
      id: 'strategy_yut',
      name: '전략 윷놀이',
      players: '4',
      playTime: 30,
    ),
    LobbyGameView(id: 'eleven', name: '일레븐', players: '2', playTime: 10),
    LobbyGameView(
      id: 'heavy_thirteen',
      name: '무거운 13',
      players: '4–7',
      playTime: 20,
    ),
    LobbyGameView(id: 'mafia', name: '마피아', players: '5–8', playTime: 20),
  ];

  LobbyGameView _game = _games.first;
  int _count = 4;
  bool _teams = false;
  int _revision = 0;

  void _change(VoidCallback change) => setState(() {
    change();
    _revision++;
  });

  /// 앱과 같은 화면 전환으로 넘어갑니다. 게임 대신 빈 판을 보여 줍니다.
  void _openGame() {
    final game = _game;
    Navigator.of(context).push(
      GameCoverEntryPageRoute<void>(
        cover: (_) => LobbyCoverArtwork(game: game),
        pageBuilder: (context, _, _) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('${game.name} 시작 · 자리 배치로'),
            ),
          ),
        ),
      ),
    );
    _change(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '자리 배치 · 새 로비 디자인',
          child: Wrap(
            spacing: 8,
            children: [
              for (final game in _games)
                ChoiceChip(
                  label: Text(game.name),
                  selected: _game == game,
                  onSelected: (_) => _change(() => _game = game),
                ),
              for (final count in _counts)
                ChoiceChip(
                  label: Text('$count명'),
                  selected: _count == count,
                  onSelected: (_) => _change(() => _count = count),
                ),
              FilterChip(
                label: const Text('팀 게임(4명)'),
                selected: _teams,
                onSelected: (value) => _change(() {
                  _teams = value;
                  if (value) _count = 4;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: PlayerLayoutEditor(
            key: ValueKey(_revision),
            skin: LobbySeatSkin(game: _game),
            initialLayout: PlayerLayoutModel(
              players: [
                for (var i = 0; i < _count; i++)
                  PlayerLayoutPlayer(
                    uid: 'p$i',
                    nickname: _people[i].$1,
                    characterId: _people[i].$2,
                    seatIndex: i,
                  ),
              ],
            ),
            seatTheme: _teams
                ? MosiSeatTheme.of('strategy_yut')
                : MosiSeatTheme.finalCall,
            onPrepare: (_) async => true,
            onComplete: (_) => _openGame(),
            onCancel: () async => false,
          ),
        ),
      ],
    ),
  );
}
