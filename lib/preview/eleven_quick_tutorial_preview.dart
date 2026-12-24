// [eleven_quick_tutorial_preview.dart] ELEVEN 1분 요약 튜토리얼 Preview입니다.
//
// 로비 '게임 설명 전체 보기'와 게임 안 태블릿 룰북 '게임 설명 다시 보기'가 여는
// 실제 [ElevenQuickTutorial]을 Firebase 없이 재생합니다. 5/10(선공 뽑기 강조 테두리),
// 8/10(결과 → 동점 전환), 끝 화면('게임 설명 끝')을 단계 이동으로 확인합니다.
import 'package:flutter/material.dart';
import 'package:game_eleven/tutorial/tutorial.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/tutorial_preview_shell.dart';

void main() => runApp(buildElevenQuickTutorialPreview());

Widget buildElevenQuickTutorialPreview() => const MosigamePreviewApp(
  title: '일레븐 게임 설명 Preview',
  home: TutorialPreviewShell(
    title: 'eleven quick_tutorial.dart',
    tutorial: ElevenQuickTutorial(),
  ),
);
