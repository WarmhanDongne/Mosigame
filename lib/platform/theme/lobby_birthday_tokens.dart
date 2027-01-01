import 'package:flutter/material.dart';

/// 생일 화면(고깔모자·선물 상자·색종이)에서만 쓰는 색과 크기입니다.
abstract final class LobbyBirthdaySpec {
  static const Color hat = Color(0xFFFF5A7A);
  static const Color hatStripe = Color(0xFFFFD23F);
  static const Color hatPom = Color(0xFFFFFFFF);
  static const Color hatPomLine = Color(0xFFE6E0FF);

  static const Color box = Color(0xFFFFD23F);
  static const Color boxLid = Color(0xFFFFDF70);
  static const Color boxShade = Color(0xFFEDB91F);
  static const Color ribbon = Color(0xFFFF5A7A);
  static const Color ribbonLight = Color(0xFFFF7590);
  static const Color ribbonShade = Color(0xFFD93659);

  /// '선물' 딱지와 그 위의 글자색입니다.
  static const Color giftTag = Color(0xFFFFD23F);

  static const List<Color> confetti = <Color>[
    Color(0xFFFFD23F),
    Color(0xFFFF5A7A),
    Color(0xFFFFFFFF),
    Color(0xFF7CE3C8),
    Color(0xFFB9ADFF),
  ];

  /// 색종이 하나가 화면을 다 내려오는 데 걸리는 시간입니다.
  static const Duration fall = Duration(milliseconds: 3600);

  /// 고르는 칸의 높이와 모서리입니다.
  static const double fieldHeight = 52;
  static const double fieldRadius = 16;
}
