import 'package:flutter/material.dart';
import 'package:game_final_call/tutorial/final_call_tutorial.dart';
import 'support/tutorial_preview_shell.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() => PalettePreviewApp(
  title: '파이널콜 카드·튜토리얼 팔레트',
  builder: (_) =>
      const TutorialPreviewShell(title: '파이널콜', tutorial: FinalCallTutorial()),
);
