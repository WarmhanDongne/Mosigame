import 'package:flutter/material.dart';

/// Language-card geometry stays stable when the displayed language changes.
abstract final class LocaleModalStyle {
  /// 언어 선택 말풍선의 최대 폭입니다.
  static const cardWidth = 300.0;
  static const headerHeight = 52.0;
  static const titleHeight = 28.0;
  static const hintHeight = 20.0;
  static const textGap = 2.0;
  static const rowTextGap = 8.0;
  static const flagSize = Size(36, 24);
  static const flagRadius = 3.0;
  static const flagBorderWidth = 1.0;
}

/// National symbols retain their identifying colors independently of app themes.
abstract final class LanguageFlagColors {
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF111111);
  static const koreaRed = Color(0xFFCD2E3A);
  static const koreaBlue = Color(0xFF0047A0);
  static const ukRed = Color(0xFFC8102E);
  static const ukBlue = Color(0xFF012169);
  static const chinaRed = Color(0xFFDE2910);
  static const chinaYellow = Color(0xFFFFDE00);
}
