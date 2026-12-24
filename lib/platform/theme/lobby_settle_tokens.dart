import 'package:flutter/material.dart';

/// 게임이 끝난 뒤 휴대폰에 나오는 정산 화면의 색·치수·시간입니다.
abstract final class LobbySettleSpec {
  static const Color back = Color(0xFFF4F2FB);
  static const Color track = Color(0xFFE9E7F2);
  static const Color winDisc = Color(0xFFFFE7A3);
  static const Color loseDisc = Color(0xFFE1DEEE);
  static const Color label = Color(0xFF6A6580);
  static const Color up = Color(0xFF127A50);
  static const Color upSoft = Color(0xFFDDF3E8);
  static const Color down = Color(0xFFD0342C);
  static const Color downSoft = Color(0xFFFCE3E1);
  static const Color cloud = Color(0xFFC9C4DD);
  static const Color rain = Color(0xFF6FB6F2);
  static const List<Color> confetti = <Color>[
    Color(0xFF5B47E0),
    Color(0xFFFFC93C),
    Color(0xFFFF6A50),
    Color(0xFF2FB67C),
    Color(0xFF4FA0FF),
  ];

  static const double character = 200;
  static const double disc = 156;
  static const double radius = 26;

  /// 움직임 그림 한 장의 칸 수와 한 바퀴 도는 시간입니다.
  static const int moveColumns = 10;
  static const int moveRows = 6;
  static const Duration move = Duration(milliseconds: 2600);

  /// 숫자가 하나씩 바뀌는 간격과, 바뀌는 순서의 수입니다.
  static const Duration first = Duration(milliseconds: 700);
  static const Duration step = Duration(milliseconds: 420);
  static const int steps = 5;
  static const Duration change = Duration(milliseconds: 600);
}
