import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_motion.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// 게임 표지와, 설명 보기에서 움직이는 미리보기를 한곳에서 확인합니다.
///
/// ```bash
/// flutter run -t lib/preview/lobby_game_cover_preview.dart
/// ```
void main() => runApp(buildLobbyGameCoverPreview());

Widget buildLobbyGameCoverPreview() => const LobbyGameCoverPreview();

class LobbyGameCoverPreview extends StatefulWidget {
  const LobbyGameCoverPreview({super.key});

  @override
  State<LobbyGameCoverPreview> createState() => _LobbyGameCoverPreviewState();
}

class _LobbyGameCoverPreviewState extends State<LobbyGameCoverPreview> {
  /// 마지막 게임은 새 표지가 없을 때의 기존 표지를 보여 줍니다.
  static const _games = <LobbyGameView>[
    LobbyGameView(id: 'final_call', name: '파이널콜', players: '2–6', playTime: 15),
    LobbyGameView(
      id: 'russian_roulette',
      name: '러시안 룰렛',
      coverTitle: '러시안\n룰렛',
      players: '2–6',
      playTime: 10,
    ),
    LobbyGameView(id: 'yut', name: '윷놀이', players: '2–4', playTime: 20),
    LobbyGameView(
      id: 'strategy_yut',
      name: '전략 윷놀이',
      coverTitle: '전략\n윷놀이',
      players: '4',
      playTime: 20,
    ),
    LobbyGameView(
      id: 'heavy_thirteen',
      name: '무거운 13',
      players: '4–7',
      playTime: 20,
    ),
    LobbyGameView(id: 'mafia', name: '마피아', players: '5–8', playTime: 20),
    LobbyGameView(
      id: 'liars_poker',
      name: '라이어스',
      players: '2–6',
      playTime: 15,
    ),
  ];

  int _selected = 0;
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    GameLocale.current = const Locale('ko');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(),
      home: Scaffold(
        body: LobbyCanvas(
          design: LobbyProtoStyle.tabletCanvas,
          builder: (context, metrics) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                LobbyGameCover(
                  game: _games[_selected],
                  size: 520,
                  titleSize: 76,
                  radius: 52,
                  selected: true,
                  motion: _playing
                      ? LobbyCoverMotionPhase.playing
                      : LobbyCoverMotionPhase.still,
                ),
                SizedBox(height: metrics.px(28)),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: metrics.px(12),
                  children: <Widget>[
                    for (final (index, game) in _games.indexed)
                      ChoiceChip(
                        label: Text(game.name),
                        selected: index == _selected,
                        onSelected: (_) => setState(() => _selected = index),
                      ),
                    FilterChip(
                      label: const Text('설명 보기(움직임)'),
                      selected: _playing,
                      onSelected: (value) => setState(() => _playing = value),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
