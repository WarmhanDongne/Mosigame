import 'package:flutter/material.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/tutorial_preview_shell.dart';

void main() => runApp(buildLiarsQuickTutorialPreview());

Widget buildLiarsQuickTutorialPreview() => const MosigamePreviewApp(
  title: '라이어스 튜토리얼 Preview',
  home: TutorialPreviewShell(
    title: 'liars_quick_tutorial.dart',
    tutorial: LiarsPokerQuickTutorial(),
  ),
);
