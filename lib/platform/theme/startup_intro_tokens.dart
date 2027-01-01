import 'package:flutter/painting.dart';

/// 앱 시작 모션의 시간·치수입니다(디자인 캔버스 '앱 시작 모션').
///
/// 시간은 초, 길이는 로고 원본(심벌 153×153) 좌표입니다. 화면에는 [scaleFor]와
/// 장면별 배율을 곱해 그립니다.
abstract final class StartupIntroSpec {
  /// 전체 길이와, 두 번째 실행부터 시작하는 지점입니다.
  static const double end = 6.6;
  static const double shortStart = 3.3;
  static const Duration duration = Duration(milliseconds: 6600);

  /// 눌러서 건너뛰거나 실패를 알릴 때 끝까지 빨리 감는 시간입니다.
  static const Duration skip = Duration(milliseconds: 260);

  /// 준비가 늦을 때 심벌이 90도 도는 주기, 걷어내는 시간입니다.
  static const Duration spin = Duration(milliseconds: 950);
  static const Duration exit = Duration(milliseconds: 350);

  /// 모션이 끝난 뒤 안내와 다시 시도 버튼이 붙는 시각입니다.
  static const Duration waitingAfter = Duration(milliseconds: 600);
  static const Duration retryAfter = Duration(milliseconds: 4000);

  /// 시즌 색을 읽었을 때 바탕이 옮겨 가는 시간입니다.
  static const Duration recolor = Duration(milliseconds: 600);

  /// 시즌 테마별 바탕색입니다. 기본은 앱의 보라입니다.
  static const Color christmasBackdrop = Color(0xFF0F4D36);
  static const Color newYearBackdrop = Color(0xFF0E0A3D);

  // 장면 시각
  static const double diceDrop = .1;
  static const double diceLand = .52;
  static const double tabletOpen = .62;
  static const double screenOn = .98;
  static const double tilesIn = 1.1;
  static const double phonesIn = 1.28;
  static const double phoneGap = .12;
  static const double throwAt = 2.12;
  static const double throwGap = .22;
  static const double throwTime = .5;
  static const double diceRoll = 3.3;
  static const double hopAt = 3.38;
  static const double joyAt = 3.34;
  static const double pullAt = 3.6;
  static const double swirlAt = 3.86;
  static const double swirlTime = .78;
  static const double floodAt = 4;
  static const double floodTime = .66;
  static const double lockAt = 4.62;
  static const double moveAt = 4.94;
  static const double moveTime = .52;
  static const double wordAt = 5.32;
  static const double wordGap = .08;
  static const double wordTime = .46;
  static const double tagAt = 5.8;
  static const double tagTime = .45;

  // 로고 원본 치수
  static const double mark = 153;
  static const double wordLeft = 189;
  static const double wordTop = 6;
  static const double wordScale = 411 / 290.489;
  static const double lockupWidth = 600;
  static const Size bar = Size(109, 36.4);
  static const double barRadius = 8;

  // 장면 치수
  static const Size tablet = Size(178, 122);
  static const double tabletRadius = 15;
  static const double tabletDepth = 9;
  static const double tabletBezel = 14;
  static const double screenRadius = 10;
  static const double tile = 25;
  static const double tileRadius = 6;
  static const Size phone = Size(104, 54);
  static const Size phoneScreen = Size(94, 44);
  static const double phoneDepth = 7;
  static const double dice = 24;
  static const double cameraDistance = 900;

  // 화면 배치(휴대폰 시안 390, 태블릿 시안 1194×834)
  static const double compactSide = 600;
  static const Size compactDesign = Size(390, 560);
  static const Size wideDesign = Size(1194, 834);
  static const double maxScale = 1.5;

  static bool isCompact(Size size) => size.shortestSide < compactSide;

  /// 시안 px을 지금 화면에 맞추는 비율입니다.
  static double scaleFor(Size size) {
    final design = isCompact(size) ? compactDesign : wideDesign;
    final x = size.width / design.width;
    final y = size.height / design.height;
    return (x < y ? x : y).clamp(.5, maxScale);
  }

  static double sceneZoom(Size size) =>
      (isCompact(size) ? .98 : 2.25) * scaleFor(size);
  static double markZoom(Size size) =>
      (isCompact(size) ? .92 : 1.42) * scaleFor(size);
  static double lockupZoom(Size size) =>
      (isCompact(size) ? .455 : .78) * scaleFor(size);
  static double sceneDrop(Size size) =>
      (isCompact(size) ? 10 : 22) * scaleFor(size);

  /// 완성된 로고가 화면 가운데보다 올라가는 거리입니다.
  static double lockupRise(Size size) =>
      (isCompact(size) ? 18 : 26) * scaleFor(size);

  /// 완성된 로고 아래 글이 시작하는 높이입니다.
  static double belowTop(Size size) =>
      size.height / 2 -
      lockupRise(size) +
      mark / 2 * lockupZoom(size) +
      (isCompact(size) ? 22 : 34) * scaleFor(size);

  static double tagFont(Size size) => isCompact(size) ? 16 : 24;
  static const double tagRise = 10;

  // 명암. 키컬러의 농도만 바꿉니다.
  static const double tileTint = .8;
  static const double sideTint = .3;
  static const double pieceSideTint = .34;
  static const double diceSideTint = .12;
  static const double shadowTint = .5;
}
