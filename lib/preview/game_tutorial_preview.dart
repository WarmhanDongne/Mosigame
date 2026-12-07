import 'package:flutter/material.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildGameTutorialPreview());

Widget buildGameTutorialPreview() => const MosigamePreviewApp(
  title: '공용 튜토리얼 Preview',
  home: _GameTutorialPreview(),
);

class _GameTutorialPreview extends StatefulWidget {
  const _GameTutorialPreview();

  @override
  State<_GameTutorialPreview> createState() => _GameTutorialPreviewState();
}

class _GameTutorialPreviewState extends State<_GameTutorialPreview> {
  bool _narrowPhone = true;
  int _revision = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '휴대폰 튜토리얼 끝 화면',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('좁은 휴대폰')),
                  ButtonSegment(value: false, label: Text('기준 화면')),
                ],
                selected: {_narrowPhone},
                onSelectionChanged: (value) => setState(() {
                  _narrowPhone = value.single;
                  _revision++;
                }),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: () => setState(() => _revision++),
                icon: const Icon(Icons.replay_rounded),
                tooltip: '끝 화면 애니메이션 다시 보기',
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final phoneSize = _narrowPhone
                    ? const Size(320, 690)
                    : const Size(390, 844);
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox.fromSize(
                        size: phoneSize,
                        child: ColoredBox(
                          color: const Color(0xFF0E0A3D),
                          child: TutorialLookAtTablet(
                            key: ValueKey('$_narrowPhone-$_revision'),
                            title: '설명 보기가 끝났어요',
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    ),
  );
}
