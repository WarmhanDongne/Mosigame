import 'package:flutter/material.dart';

/// 러시안 룰렛 새 무대(캐릭터·위에서 본 총)의 색입니다. 디자인 캔버스 시안 값입니다.
abstract final class RouletteShowColors {
  static const ink = Color(0xFF171513);
  static const cream = Color(0xFFECE3D0);
  static const discFace = Color(0xFFFBF8EF);
  static const zoneOut = Color(0xFF4A4140);
  static const pill = Color(0xC70E0D0D);
  static const hud = Color(0xB80E0D0D);
  static const red = Color(0xFFB3201F);
  static const hurt = Color(0xFFFF8A7A);
  static const gold = Color(0xFFFFD66B);
  static const targetRing = Color(0xFFFFD24D);
  static const shieldGold = Color(0xFFE7B64A);
  static const choiceNone = Color(0xFF3A3631);
  static const beam = Color(0xFFFFE9B8);
  static const flash = Color(0xFFFFF3D6);
  static const flame = Color(0xFFFFBE46);
  static const veil = Color(0xFF070304);
  static const rope = Color(0xFFD9B275);
  static const ropeDark = Color(0xFFB98C4C);
  static const puff = Color(0xFFF0EAE0);
  static const winFade = Color(0xE60E0B0B);
  static const phoneBase = Color(0xFF171513);
  static const phoneIntro = Color(0xFF3A0D0E);
  static const phoneAim = Color(0xFF7E1414);
  static const phoneSaved = Color(0xFF1F5F43);
  static const phoneOut = Color(0xFF0B0A0A);
  static const tile = Color(0x14ECE3D0);
  static const tileIcon = Color(0x1FECE3D0);
  static const tileOff = Color(0x80ECE3D0);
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
  static const beamEnd = 8.6;
  static const beamStartHalf = .12;
  static const beamEndHalf = 1.05;
  static const muzzle = 2.55;
  static const footInset = .7;
  static const shieldInset = 1.45;
  static const tagInset = 72.0;
  static const chipGap = 57.0;
  static const winDelay = Duration(milliseconds: 150);
  static const winMove = Duration(milliseconds: 1150);
  static const winTitleAt = Duration(milliseconds: 750);
  static const winButtonsAt = Duration(milliseconds: 1250);
}
