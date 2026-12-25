import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/preview/support/preview_chrome.dart';

/// 새 로비 디자인의 자리 배치를 서버 없이 확인합니다.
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

  int _count = 4;
  bool _teams = false;
  int _revision = 0;

  void _change(VoidCallback change) => setState(() {
    change();
    _revision++;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '자리 배치 · 새 로비 디자인',
          child: Wrap(
            spacing: 8,
            children: [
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
            skin: const LobbySeatSkin(
              game: LobbyGameView(
                id: 'final_call',
                name: '파이널 콜',
                players: '2–6',
                playTime: 20,
              ),
            ),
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
            tableColor: MosiSeatTheme.finalCall.table,
            seatTheme: _teams
                ? MosiSeatTheme.of('strategy_yut')
                : MosiSeatTheme.finalCall,
            zoomHandoff: false,
            onPrepare: (_) async => true,
            onComplete: (_) => _change(() {}),
            onCancel: () async => false,
          ),
        ),
      ],
    ),
  );
}
