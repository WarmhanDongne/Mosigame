import 'package:flutter/material.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildGameCinematicPreview());

Widget buildGameCinematicPreview() => const MosigamePreviewApp(
  title: '게임 상세 연출 Preview',
  home: _GameCinematicPreview(),
);

enum _PreviewGame { liarsPoker, russianRoulette, eleven }

class _GameCinematicPreview extends StatefulWidget {
  const _GameCinematicPreview();

  @override
  State<_GameCinematicPreview> createState() => _GameCinematicPreviewState();
}

class _GameCinematicPreviewState extends State<_GameCinematicPreview> {
  _PreviewGame _game = _PreviewGame.liarsPoker;
  int _revision = 0;

  String get _gameId => switch (_game) {
    _PreviewGame.liarsPoker => 'liars_poker',
    _PreviewGame.russianRoulette => 'russian_roulette',
    _PreviewGame.eleven => 'eleven',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '로비 게임 상세 · 휴대폰 전체 프레임',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<_PreviewGame>(
                segments: const [
                  ButtonSegment(
                    value: _PreviewGame.liarsPoker,
                    label: Text('라이어스'),
                  ),
                  ButtonSegment(
                    value: _PreviewGame.russianRoulette,
                    label: Text('러시안 룰렛'),
                  ),
                  ButtonSegment(value: _PreviewGame.eleven, label: Text('일레븐')),
                ],
                selected: {_game},
                onSelectionChanged: (value) => setState(() {
                  _game = value.single;
                  _revision++;
                }),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                key: const ValueKey('preview-replay-game-cinematic'),
                onPressed: () => setState(() => _revision++),
                icon: const Icon(Icons.replay_rounded),
                tooltip: '연출 처음부터 보기',
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: AspectRatio(
                aspectRatio: 726 / 480,
                child: KeyedSubtree(
                  key: ValueKey('$_gameId-$_revision'),
                  child: buildGameCinematic(_gameId)!,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
