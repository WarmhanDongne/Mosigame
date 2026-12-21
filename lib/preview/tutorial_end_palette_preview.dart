import 'package:flutter/material.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() =>
    PalettePreviewApp(title: '튜토리얼 종료', builder: (_) => const _End());

class _End extends StatefulWidget {
  const _End();
  @override
  State<_End> createState() => _EndState();
}

class _EndState extends State<_End> {
  int replay = 0;
  @override
  Widget build(BuildContext context) => TutorialAutoEnd(
    key: ValueKey(replay),
    slogan: const Text('끝까지 살아남으세요'),
    countdown: const Duration(seconds: 5),
    onReplay: () => setState(() => replay++),
  );
}
