import 'package:flutter/material.dart';
import 'package:game_final_call/tutorial/final_call_tutorial.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/tutorial_preview_shell.dart';

void main() => runApp(buildFinalCallTutorialPreview());

Widget buildFinalCallTutorialPreview() => const MosigamePreviewApp(
  title: '파이널콜 튜토리얼 Preview',
  home: TutorialPreviewShell(
    title: 'final_call_tutorial.dart',
    tutorial: FinalCallTutorial(),
  ),
);
