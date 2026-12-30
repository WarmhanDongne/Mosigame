import 'package:flutter/material.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';

/// 파이널콜 새 무대(게임쇼 바닥·전구 회전판)의 색입니다. 디자인 캔버스 시안 값입니다.
abstract final class FinalCallShowColors {
  static const floor = Color(0xFF4C3BAF);
  static const floorRay = Color(0xFF5644B4);
  static const floorRing = Color(0xFF7059E6);
  static const table = Color(0xFFDCCBFF);
  static const tableEdge = Color(0xFF3A3150);
  static const bulbOn = Color(0xFFFFE07A);
  static const bulbOff = Color(0xFF8A5B2A);
  static const bulbHot = Color(0xFFFF6B5A);
  static const buzzer = Color(0xFFF0323C);
  static const buzzerLight = Color(0xFFFF7D80);
  static const buzzerText = Color(0xFF8E0F1C);
  static const turn = Color(0xFFFFD24D);
  static const hole = Color(0xFF0E0920);
  static const veil = Color(0xFF09051C);
  static const string = FinalCallColors.lilac;
  static const heartRed = Color(0xFFF8434C);
  static const heartBlue = Color(0xFF4D86FF);
  static const heartGreen = Color(0xFF2FC98A);
  static const heartShine = Color(0x66FFFFFF);
  static const shade = Color(0x33100A2E);
  static const ray = Color(0xFFFFE58A);
  static const confetti = <Color>[
    FinalCallColors.yellow,
    FinalCallColors.red,
    FinalCallColors.blue,
    FinalCallColors.green,
    FinalCallColors.lilac,
  ];

  static Color team(FinalCallTeam team) => switch (team) {
    FinalCallTeam.red => FinalCallColors.red,
    FinalCallTeam.blue => FinalCallColors.blue,
    FinalCallTeam.green => FinalCallColors.green,
  };

  static Color heart(FinalCallTeam team) => switch (team) {
    FinalCallTeam.red => heartRed,
    FinalCallTeam.blue => heartBlue,
    FinalCallTeam.green => heartGreen,
  };

  static Color card(String color) => switch (color) {
    'blue' => FinalCallColors.blue,
    'green' => FinalCallColors.green,
    'yellow' => FinalCallColors.yellow,
    _ => FinalCallColors.red,
  };
}

/// 무대 치수입니다. 시안 태블릿 높이 834에서 판 좌표 1이 [unit]px입니다.
abstract final class FinalCallShowSpec {
  static const height = 834.0;
  static const width = 1194.0;
  static const unit = 63.4;
  static const ringX = 6.35;
  static const ringY = 4.1;
  static const cornerX = 4.94;
  static const cornerY = 3.19;
  static const tableOuter = 2.72;
  static const tableInner = 2.34;
  static const bulbRing = 2.53;
  static const bulbs = 28;
  static const pad = 1.24;
  static const padInner = 1.07;
  static const cardW = 1.0;
  static const cardH = 1.42;
  static const deckX = -1.6;
  static const publicX = 1.6;
  static const handScale = .5;
  static const openScale = .82;

  /// 이름표가 자리에서 가운데 쪽으로 들어온 거리입니다(발밑).
  static const nameIn = .56;

  /// CALL!과 점수가 자리 옆으로 나간 거리입니다.
  static const tagSide = 2.1;
}

/// 새 무대 연출의 길이입니다. 서버 진행과 무관한 화면 전용 값입니다.
abstract final class FinalCallShowTiming {
  /// 첫 라운드에서 조명이 켜지며 모두를 소개하는 시간입니다.
  static const introMs = 4600;
  static const introLightAt = 2300;
  static const introLightStep = 320;
  static const callMs = 1700;
  static const faceMs = 900;
  static const arrowMs = 520;
  static const cardMs = 460;
}
