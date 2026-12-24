import 'package:flutter/material.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/view.dart';

/// 한옥 마당 디자인(윷놀이·전략 윷놀이)의 색입니다.
abstract final class HanokColors {
  static const ink = Color(0xFF2A2A31);
  static const paper = Color(0xFFFFFBF0);
  static const cream = Color(0xFFFFF6E2);
  static const pale = Color(0xFFF1E3C2);
  static const hanji = Color(0xFFF2E4C4);
  static const hanjiLine = Color(0xFFE4D0A2);
  static const muted = Color(0xFF6B5F4C);

  static const button = Color(0xFFB9301F);
  static const buttonShade = Color(0xFF85200F);
  static const warning = Color(0xFFB9301F);

  // 마당
  static const sand = Color(0xFFE0C28C);
  static const sandLight = Color(0xFFEDD4A3);
  static const broomLight = Color(0x57FFF0CE);
  static const broomDark = Color(0x2B966C34);
  static const grainLight = Color(0x47FFF0CE);
  static const grainDark = Color(0x479C7238);
  static const brickShade = Color(0x595A3C18);
  static const bricks = [
    Color(0xFFA59C8B),
    Color(0xFF958C7C),
    Color(0xFFB0A795),
  ];
  static const stoneShade = Color(0x6B503210);
  static const stone = Color(0xFFFBF1DA);
  static const stoneLine = Color(0xFFCDBB95);
  static const tile = Color(0xFF363B45);
  static const tileLine = Color(0xFF59606C);
  static const tileDot = Color(0xFFC9BFA6);
  static const gold = Color(0xFFE8B23A);
  static const start = Color(0xFFB9301F);
  static const shade = Color(0xFF503210);
  static const dust = Color(0xFFF0D8A8);
  static const latticeShade = Color(0x12000000);

  // 윷
  static const stickRound = Color(0xFF2A2A31);
  static const stickFlat = Color(0xFFFFF3D8);
  static const stickStitch = Color(0x613C2814);
  static const stickRed = Color(0xFFB9301F);
  static const stickGreen = Color(0xFF1F7A5F);
  static const backDo = Color(0xFFCB382C);

  static const red = Color(0xFFCB382C);
  static const blue = Color(0xFF1F5FAE);
  static const green = Color(0xFF2C7D4E);
  static const purple = Color(0xFF7C4A9C);

  // 차례 표시
  static const turn = Color(0xFFFFD24D);
  static const turnShade = Color(0xFFB9851B);
  static const bandShade = Color(0xFF0E0907);

  // 시작·결과 장면
  static const night = Color(0xFF0E0907);
  static const lamp = Color(0xFFFF8C28);
  static const phoneNight = Color(0xFF1B110A);
  static const winShade = Color(0xFF5A2A10);
  static const winFade = Color(0xFF261408);
  static const winRay = Color(0xFFFFF3C4);
  static const confetti = [
    red,
    blue,
    gold,
    cream,
    Color(0xFF3E8E5A),
    Color(0xFF7C4A8E),
  ];

  // 휴대폰 윷판
  static const boardLine = Color(0xFFE6DBC2);
  static const boardDot = Color(0xFFD8C9A2);
  static const cardShade = Color(0xFFDCC898);
  static const paperShade = Color(0xFFC9B78F);
  static const redMate = Color(0xFFEE9384);
  static const blueMate = Color(0xFF86B4E6);
}

/// 화면마다 같은 모서리·그림자를 쓰기 위한 값입니다.
abstract final class HanokShape {
  static const button = BorderRadius.all(Radius.circular(20));
  static const option = BorderRadius.all(Radius.circular(18));
  static const card = BorderRadius.all(Radius.circular(30));
  static const sheet = BorderRadius.vertical(top: Radius.circular(30));
  static const pill = BorderRadius.all(Radius.circular(999));
  static const buttonDepth = 6.0;
  static const cardShadow = [
    BoxShadow(color: Color(0x66503210), offset: Offset(0, 10), blurRadius: 22),
  ];
  static const chipShadow = [
    BoxShadow(color: Color(0x66000000), offset: Offset(0, 4), blurRadius: 8),
  ];
}

/// 이 게임에서만 쓰는 장면 길이입니다.
abstract final class HanokMotion {
  static const turnFace = Duration(milliseconds: 1300);
  static const turnBob = Duration(milliseconds: 900);
  static const versusIn = Duration(milliseconds: 420);
  static const versusClash = Duration(milliseconds: 620);
  static const versusOut = Duration(milliseconds: 460);
  static const result = Duration(milliseconds: 1500);

  /// 고를 말이 갈 길을 따라 달리는 한 바퀴입니다.
  static const run = Duration(milliseconds: 1700);

  /// 휴대폰에서 던진 결과를 크게 보여 주는 시간입니다.
  static const phoneResult = Duration(milliseconds: 1400);

  /// 휴대폰에서 '나는 누구예요'를 보여 주는 시간입니다.
  static const phoneIntro = Duration(milliseconds: 2600);
}

/// 고를 수 있는 말의 색입니다. 번호·길·도착 칸·버튼이 모두 같은 색입니다.
@immutable
class HanokChoice {
  const HanokChoice._(this.fill, this.ink, this.shade);
  final Color fill;
  final Color ink;
  final Color shade;

  static const _values = [
    HanokChoice._(Color(0xFFC92F1D), Colors.white, Color(0xFF8A1D10)),
    HanokChoice._(Color(0xFFF7A800), HanokColors.ink, Color(0xFFB97A00)),
    HanokChoice._(Color(0xFF2C8A57), Colors.white, Color(0xFF1C6340)),
    HanokChoice._(Color(0xFF7C4A9C), Colors.white, Color(0xFF57316F)),
  ];
  static HanokChoice of(int index) => _values[index % _values.length];
}

/// 자리·팀 색입니다. 서버 팀 `blue`(0·2번)는 파랑, `white`(1·3번)는 빨강입니다.
abstract final class HanokTeam {
  static Color color(YutTeam? team) => switch (team) {
    YutTeam.blue || YutTeam.south => HanokColors.blue,
    YutTeam.white || YutTeam.east => HanokColors.red,
    YutTeam.west => HanokColors.green,
    YutTeam.north => HanokColors.purple,
    null => HanokColors.ink,
  };

  /// 전략판에서 짝꿍의 윷을 구분하는 옅은 색입니다.
  static Color stick(YutPlayerView player) => player.seatIndex < 2
      ? color(player.team)
      : player.team == YutTeam.blue
      ? HanokColors.blueMate
      : HanokColors.redMate;
}

abstract final class HanokText {
  static TextStyle body(
    double size, {
    Color color = HanokColors.ink,
    FontWeight weight = FontWeight.w700,
    double height = 1.3,
  }) => YutFonts.text(size, color: color, weight: weight, height: height);

  static TextStyle brush(
    double size, {
    Color color = HanokColors.ink,
    double height = 1.1,
    List<Shadow>? shadows,
  }) => YutFonts.stamp(size, color: color, height: height, shadows: shadows);

  /// 마당 위 큰 글자를 읽히게 하는 크림색 테두리입니다.
  static List<Shadow> outline(double width) => [
    for (final (x, y) in const [
      (1.0, 0.0),
      (-1.0, 0.0),
      (0.0, 1.0),
      (0.0, -1.0),
      (.75, .75),
      (-.75, .75),
      (.75, -.75),
      (-.75, -.75),
    ])
      Shadow(color: HanokColors.cream, offset: Offset(x * width, y * width)),
    Shadow(
      color: const Color(0x665A380A),
      offset: Offset(0, width * 2.2),
      blurRadius: width * 2.6,
    ),
  ];
}
