import 'package:flutter/material.dart';

/// 러시안 룰렛 새 무대(캐릭터·위에서 본 총)의 색입니다. 디자인 캔버스 시안 값입니다.
abstract final class RouletteShowColors {
  static const ink = Color(0xFF171513);
  static const cream = Color(0xFFECE3D0);
  static const discFace = Color(0xFFFBF8EF);
  static const zoneOut = Color(0xFF4A4140);
  static const pill = Color(0xC70E0D0D);
  static const hud = Color(0xB80E0D0D);
  static const hudEdge = Color(0x80ECE3D0);
  static const red = Color(0xFFB3201F);
  static const hurt = Color(0xFFFF8A7A);
  static const gold = Color(0xFFFFD66B);
  static const targetRing = Color(0xFFFFD24D);
  static const shieldGold = Color(0xFFE7B64A);

  /// 고르기를 마친 자리는 바닥이 이만큼 어두워집니다(1이면 그대로).
  static const chosenShade = .4;

  /// 선택을 공개할 때 자리 바닥 색과 그 위에 크게 뜨는 아이콘 색입니다.
  static const spinFloor = Color(0xFFC4221F);
  static const spinMark = Color(0xFFFF9C8E);
  static const shieldFloor = Color(0xFFE9DDC2);
  static const shieldMark = Color(0xFFB7A376);
  static const noneFloor = Color(0xFF2F2B27);
  static const noneMark = Color(0xFFA79E90);

  /// 휴대폰 행동 타일의 바탕·테두리입니다.
  static const spinEdge = Color(0xFFFF7A6B);
  static const noneTile = Color(0xFF3A3631);
  static const noneEdge = Color(0xFF8C857B);
  static const beam = Color(0xFFFFE9B8);
  static const flash = Color(0xFFFFF3D6);
  static const flame = Color(0xFFFFBE46);
  static const veil = Color(0xFF070304);
  static const rope = Color(0xFFD9B275);
  static const ropeDark = Color(0xFFB98C4C);
  static const puff = Color(0xFFF0EAE0);
  static const winFade = Color(0xE60E0B0B);
  static const phoneBase = Color(0xFF171513);
  static const phoneAim = Color(0xFF8E1717);
  static const phoneSaved = Color(0xFF1F5F43);
  static const phoneOut = Color(0xFF2B2727);

  /// 휴대폰 아래쪽에 보이는 둥근 판입니다.
  static const phoneRim = Color(0xFF2B2826);
  static const phoneTable = Color(0xFFF6EFDD);
  static const phoneSeat = Color(0xFF1B1918);
  static const phonePick = Color(0xFFFFC93C);
  static const buttonOff = Color(0x1F171513);
  static const buttonOffText = Color(0xA8171513);
  static const confetti = <Color>[
    Color(0xFFFFD24D),
    cream,
    Color(0xFFE5484D),
    Color(0xFF4C9BE8),
    Color(0xFF3DBE7B),
    Color(0xFFFF9ECF),
  ];
}

/// 무대 치수입니다. 시안 태블릿(1194×834)에서 판 좌표 1이 [unit]px입니다.
abstract final class RouletteShowSpec {
  static const width = 1194.0;
  static const height = 834.0;
  static const unit = 63.4;
  static const ringX = 6.0;
  static const ringY = 4.05;
  static const pad = 1.16;
  static const padRingIn = .98;
  static const padRingOut = 1.05;
  static const divider = 5.6;
  static const discOuter = 2.92;
  static const discInner = 2.75;
  static const discLine = 2.38;
  static const tick = 2.55;
  static const gunScale = 1.08;
  static const gunImageUnits = 5.0;
  static const baseImageUnits = 2.5;
  static const baseScale = .92;
  static const beamStart = 2.2;

  /// 화면 모서리보다 멀어 빛이 항상 화면 끝까지 닿습니다.
  static const beamEnd = 13.6;
  static const beamStartHalf = .12;
  static const beamEndHalf = 1.78;
  static const muzzle = 2.55;
  static const footInset = .7;
  static const shieldInset = 1.45;

  /// 이름표를 자리 가운데에서 총 쪽으로 옮긴 거리입니다. 캐릭터 발 아래에 놓입니다.
  static const tagIn = 1.06;

  /// 공개한 선택 아이콘의 크기입니다. 사람이 많으면 자리가 좁아 줄입니다.
  static const markSize = 6.4;
  static const markSizeCrowded = 5.2;
  static const chosenFade = .35;
  static const winDelay = Duration(milliseconds: 150);
  static const winMove = Duration(milliseconds: 1150);
  static const winTitleAt = Duration(milliseconds: 750);
  static const winButtonsAt = Duration(milliseconds: 1250);
}
