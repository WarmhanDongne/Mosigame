import 'package:flutter/painting.dart';

/// 휴대폰 로비 QR 네모의 치수·시간입니다(디자인 캔버스 390×844 px).
abstract final class LobbyScannerSpec {
  static const double size = 272;
  static const double radius = 30;

  /// 네 모서리 표시입니다.
  static const double cornerInset = 40;
  static const double cornerSize = 40;
  static const double cornerStroke = 4;
  static const double cornerRadius = 14;

  /// 위아래로 오가는 스캔선입니다.
  static const double lineInset = 52;
  static const double lineTop = 56;
  static const double lineTravel = 184;
  static const double lineHeight = 2;
  static const double lineGlow = 12;
  static const Duration sweep = Duration(milliseconds: 2600);

  /// 카메라를 켜기 전 바탕의 빛 번짐입니다.
  static const Alignment glowCenter = Alignment(0, -.1);
  static const double glowRadius = .9;
  static const List<double> glowStops = <double>[0, .75];

  /// 네모 안 안내(카메라를 못 켬·방을 찾는 중)입니다.
  static const double noticePadding = 28;
  static const double noticeIcon = 34;
  static const double noticeTitle = 17;
  static const double noticeText = 14;
  static const double noticeGap = 8;
  static const double noticeButtonGap = 16;
  static const double noticeButtonHeight = 44;
  static const double noticeButtonBottom = 24;
  static const double foundBadge = 84;
  static const double foundIcon = 46;
  static const double dot = 9;

  /// 같은 QR이 이만큼 안 보이면 화면에서 치운 것으로 보고 다시 읽습니다.
  static const Duration rescanGap = Duration(seconds: 2);
}
