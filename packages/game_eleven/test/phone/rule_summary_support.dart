// [rule_summary_support.dart] 규칙 요약판 테스트·검수 캡처가 함께 쓰는 도우미다.
//
// 요약판 글자는 game_kit 본문 글꼴(MosiFonts.sans → packages/game_kit/IBMPlexSansKR)을
// 쓴다. 테스트 엔진은 패키지 글꼴을 자동으로 불러오지 않으므로 같은 이름으로 등록해
// 기기와 같은 폭으로 줄바꿈·잘림을 잰다.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

/// 패키지 루트(packages/game_eleven)에서 본 저장소 루트입니다.
const _repoRoot = '../..';

Future<void> loadRuleSummaryFont() async {
  final loader = FontLoader(MosiFonts.bodyFamily(null));
  for (final weight in ['Regular', 'SemiBold', 'Bold']) {
    loader.addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '$_repoRoot/packages/game_kit/assets/fonts/IBMPlexSansKR-$weight.ttf',
          ).readAsBytesSync(),
        ),
      ),
    );
  }
  await loader.load();
}
