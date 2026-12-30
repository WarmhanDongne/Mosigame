import 'package:flutter/animation.dart';

/// 게임 표지와 움직이는 미리보기의 시간입니다.
abstract final class LobbyCoverSpec {
  /// 미리보기가 멈춘 뒤 표지 그림으로 돌아가는 시간입니다.
  static const Duration settle = Duration(milliseconds: 500);

  /// 자리 설정을 마치면 가운데 표지가 화면 전체로 커지는 시간과 움직임입니다.
  static const Duration grow = Duration(milliseconds: 900);
  static const Curve growCurve = Cubic(.65, 0, .2, 1);

  /// 커지기 시작할 때 표지의 이름이 사라지는 구간입니다([grow] 가운데 0.1~0.5초).
  static const Curve headingOut = Interval(1 / 9, 5 / 9, curve: Curves.ease);

  /// 다 커질 무렵 기다리는 모습이 나타나는 구간입니다.
  static const Curve waitingIn = Interval(.78, 1, curve: Curves.easeOut);

  /// 커지기 전 가운데 표지의 모서리와 흰 테두리입니다.
  static const double radius = 28;
  static const double ring = 4;
}
