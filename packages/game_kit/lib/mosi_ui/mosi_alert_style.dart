// [mosi_alert_style.dart] 는 작은 알림 창의 색·치수·시간을 모은 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Design] : 시안 '작은 알림' 4번(가운데 작은 창). 로비와 모든 게임이 같은 모양을 씁니다
//
// 화면마다 색이나 자리를 바꾸지 않습니다. 모양을 바꿀 때는 이 파일만 고칩니다.
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';

/// 무엇을 알리는지입니다. 색과 그림이 함께 정해집니다.
enum MosiAlertKind {
  /// 누른 일이 됐습니다.
  done(MosiAlertStyle.green),

  /// 알아 두면 되는 소식입니다.
  news(MosiAlertStyle.violet),

  /// 누른 일이 되지 않았습니다.
  failed(MosiAlertStyle.red),

  /// 인터넷이 불안정하거나 잠시 멈췄습니다.
  unstable(MosiAlertStyle.amber),

  /// 인터넷이 끊겼습니다.
  offline(MosiAlertStyle.red),

  /// 다시 연결하거나 불러오는 중입니다.
  working(MosiAlertStyle.violet);

  const MosiAlertKind(this.color);

  final Color color;
}

/// 작은 알림의 디자인 값입니다(시안 태블릿 1194×834, 휴대폰 390×844).
abstract final class MosiAlertStyle {
  static const green = Color(0xFF15803D);
  static const violet = GameMenuStyle.primary;
  static const red = GameMenuStyle.danger;
  static const amber = Color(0xFFB45309);

  static const surface = GameMenuStyle.surface;
  static const radius = 32.0;
  static const padding = EdgeInsets.fromLTRB(24, 24, 24, 22);
  static const gap = 14.0;
  static const iconSize = 56.0;
  static const glyphSize = 38.0;
  static const buttonHeight = 48.0;
  static const buttonRadius = 16.0;
  static const buttonGap = 8.0;

  /// 화면 가장자리와 창 사이에 늘 남기는 여백입니다.
  static const margin = 24.0;

  static const phoneWidth = BoxConstraints(minWidth: 200, maxWidth: 300);
  static const tabletWidth = BoxConstraints(minWidth: 216, maxWidth: 400);
  static const phoneText = 17.0;
  static const tabletText = 19.0;

  /// 줄어든 알림(그림만 남은 동그라미)입니다.
  static const miniSize = 50.0;
  static const miniIconSize = 28.0;
  static const miniGlyphSize = 20.0;

  /// 줄어든 알림이 화면 위에서 떨어진 거리입니다. 휴대폰은 위쪽 버튼 줄을 비켜 갑니다.
  static const tabletMiniTop = 14.0;
  static const phoneMiniTop = 60.0;

  /// 됐어요·소식이 머무는 시간입니다.
  static const hold = Duration(milliseconds: 2400);

  /// 두 줄이 넘는 글과 안 됐어요가 머무는 시간입니다.
  static const longHold = Duration(milliseconds: 4000);

  /// 버튼이 있는 알림이 머무는 시간입니다.
  static const actionHold = Duration(milliseconds: 6000);

  /// 이보다 긴 글은 [longHold] 동안 보여 줍니다.
  static const longText = 24;

  /// 이어지는 알림이 게임을 가리지 않게 그림만 남기기까지의 시간입니다.
  static const foldAfter = Duration(seconds: 3);

  static const enter = Duration(milliseconds: 260);
  static const exit = Duration(milliseconds: 180);

  static const tabletShortestSide = 600.0;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= tabletShortestSide;

  static final List<BoxShadow> shadow = [
    BoxShadow(color: violet.withValues(alpha: .10), spreadRadius: 1),
    BoxShadow(
      color: const Color(0xFF1E145A).withValues(alpha: .36),
      blurRadius: 54,
      offset: const Offset(0, 20),
    ),
  ];

  static final List<BoxShadow> miniShadow = [
    BoxShadow(
      color: const Color(0xFF281C6E).withValues(alpha: .28),
      blurRadius: 28,
      offset: const Offset(0, 10),
    ),
  ];
}
