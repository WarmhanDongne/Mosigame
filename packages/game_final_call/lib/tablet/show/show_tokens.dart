import 'package:flutter/material.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';

/// 파이널콜 새 무대(게임쇼 바닥·전구 회전판)의 색입니다. 디자인 캔버스 시안 값입니다.
abstract final class FinalCallShowColors {
  static const floor = Color(0xFF4C3BAF);
  static const floorRay = Color(0xFF5644B4);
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

  /// 이보다 좁은 화면(4:3보다 정사각형에 가까운 기기)은 무대를 통째로 줄여, 어느
  /// 기기에서나 자리 사이 간격이 같게 합니다.
  static const minWidth = 1112.0;
  static const unit = 63.4;
  static const ringX = 6.35;
  static const ringY = 4.95;

  /// 다섯 명부터 가운데 원 둘레에 고르게 앉는 거리입니다.
  static const ringEven = 4.8;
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
  static const openTight = .92;

  /// 자리에서 가운데 쪽으로 들어온 거리입니다. 바깥부터 캐릭터(발), 이름표, 카드
  /// 순서로 놓아 서로 가리지 않게 합니다. 하나를 옮기면 나머지도 함께 봅니다.
  static const footIn = .6;
  static const nameIn = 1.35;
  static const handIn = 2.03;

  /// 카드를 크게 펼쳤을 때의 거리입니다.
  static const openIn = 2.36;

  /// 하트 풍선을 바깥 방향에서 옆으로 기울인 각도(라디안)입니다. 위아래 자리는 화면
  /// 끝이 가까워 옆에 두고, 모서리 자리는 위쪽 버튼에 가리지 않게 옆으로 내립니다.
  static const balloonSide = 1.3;
  static const balloonCorner = .55;

  /// 가운데 CALL 버튼과 양옆 카드가 다음 차례로 돌아가는 시간입니다.
  static const centerTurnMs = 420;

  /// 왼쪽 위에 모은 안내 문구의 가장 넓은 폭입니다. 4:3 화면에서도 자리에 닿지 않습니다.
  static const bannerSide = 250.0;

  /// CALL!과 점수가 자리 옆으로 나간 거리입니다.
  static const tagSide = 2.1;
}

/// 새 무대 연출의 길이입니다. 서버 진행과 무관한 화면 전용 값입니다.
abstract final class FinalCallShowTiming {
  /// 첫 라운드 시작 장면 전체입니다. 조명이 켜지며 모두를 소개하고([blazeAt]),
  /// 바닥의 바람 빠진 풍선이 세 번에 나눠 부풀어([inflateAt]) 떠오릅니다([liftAt]).
  static const introMs = 7550;
  static const blazeAt = 4600;
  static const inflateAt = 4800;
  static const inflateMs = 2100;
  static const liftAt = inflateAt + inflateMs;
  static const introLightAt = 2300;
  static const introLightStep = 320;
  static const callMs = 1700;

  /// 탈락한 캐릭터가 옆으로 쓰러지는 시간입니다.
  static const fallMs = 900;
  static const faceMs = 900;
  static const arrowMs = 520;
  static const cardMs = 460;
}
