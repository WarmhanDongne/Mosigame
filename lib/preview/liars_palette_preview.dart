import 'package:flutter/material.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';
import 'support/tutorial_preview_shell.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() => PalettePreviewApp(
  title: '라이어스 카드·튜토리얼 팔레트',
  builder: (_) => const TutorialPreviewShell(
    title: '라이어스',
    tutorial: LiarsPokerQuickTutorial(),
  ),
);
