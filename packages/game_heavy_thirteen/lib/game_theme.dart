import 'package:flutter/material.dart';
import 'package:game_kit/phone/widgets/show_header.dart';

/// 무거운 13의 색입니다. 바다와 뗏목, 짐꾼 셋의 색에서 가져왔습니다.
abstract final class HeavyColors {
  static const sea = Color(0xFF12697A);
  static const phone = Color(0xFF0E4552);
  static const phoneSunk = Color(0xFF8E241D);
  static const phoneWin = Color(0xFF1F6B4B);

  static const cream = Color(0xFFF6EFDD);
  static const ink = Color(0xFF13262C);
  static const panel = Color(0xDB08262E);
  static const gold = Color(0xFFFFD24D);
  static const red = Color(0xFFE2473A);
  static const hot = Color(0xFFFF5B45);
  static const warm = Color(0xFFFFB02E);
  static const calm = Color(0xFF8FE3C0);
  static const danger = Color(0xFFFFB3A8);
  static const foam = Color(0xFFE9FBF7);
  static const bubble = Color(0xFFD9F6F2);

  /// 합 눈금: 꺼진 칸과 마지막 칸입니다.
  static const gaugeOff = Color(0xFF3A4C55);
  static const gaugeLast = Color(0xFF7A2B26);

  /// 게·거북·고래(빨강·초록·파랑)입니다.
  static const porters = [
    Color(0xFFE2473A),
    Color(0xFF3FA64B),
    Color(0xFF3C7FE0),
  ];
  static const portersDeep = [
    Color(0xFFA92F26),
    Color(0xFF27713A),
    Color(0xFF2A5BAF),
  ];
  static const rainbow = [
    Color(0xFFE2473A),
    Color(0xFFFF9F2E),
    Color(0xFFFFD94A),
    Color(0xFF3FA64B),
    Color(0xFF3C7FE0),
    Color(0xFF8A5BE0),
    Color(0xFFE2473A),
  ];
  static const confetti = [
    Color(0xFFFFD24D),
    Colors.white,
    Color(0xFFE2473A),
    Color(0xFF3C7FE0),
    Color(0xFF3FA64B),
    Color(0xFFFF9ECF),
  ];

  /// 합에 따른 눈금 색입니다.
  static Color gauge(int sum) => sum >= 10
      ? hot
      : sum >= 7
      ? warm
      : calm;
}

abstract final class HeavyStyle {
  static const header = ShowPhoneHeaderStyle(
    foreground: HeavyColors.cream,
    ring: HeavyColors.gold,
    urgent: HeavyColors.hot,
  );
}
