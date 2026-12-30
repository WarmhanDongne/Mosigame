import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// 태블릿 자리 배치의 치수·시간입니다(디자인 캔버스 1194×834 px).
abstract final class LobbySeatSpec {
  /// 위쪽 줄
  static const double barTop = 32;
  static const double barSide = 48;
  static const double barHeight = 54;
  static const double hintFont = 16;
  static const EdgeInsets hintPadding = EdgeInsets.symmetric(
    horizontal: 22,
    vertical: 12,
  );

  /// 안내 글이 양옆 버튼과 겹치지 않도록 비우는 폭입니다.
  static const double hintSideRoom = 330;

  /// 자리 하나(캐릭터와 이름표)입니다. 사람이 많으면 비율만 줄입니다.
  static const Size card = Size(160, 196);

  /// 캐릭터 그림 한 칸의 크기와, 자리 위끝에서 그 가운데까지의 거리입니다.
  static const double characterCell = 176;
  static const double characterCenter = 76;
  static const double bob = 4;
  static const double lift = 14;
  static const double shadowTop = 138;
  static const double nameTop = 156;
  static const double nameHeight = 38;
  static const double namePadding = 16;
  static const double nameFont = 18;
  static const double nameMinScale = .72;
  static const double selectedScale = 1.08;

  /// '내 자리 보기'로 부른 캐릭터의 크기와, 통통 뛰는 높이·빠르기입니다.
  static const double callScale = 1.3;
  static const double hop = 26;
  static const double hopSpeed = 8;
  static const double teamDot = 9;
  static const double teamFont = 20;

  static double cardScale(int playerCount) => switch (playerCount) {
    <= 4 => 1,
    5 => .86,
    6 => .78,
    <= 8 => .7,
    9 => .66,
    10 => .56,
    _ => .54,
  };

  /// 이름 카드 판의 시안 크기입니다(위쪽 줄 시작점부터 아래 끝까지).
  static const Size board = Size(1194, 834 - barTop);

  /// 공용 좌표를 가운데에서 얼마나 벌리거나 모을지입니다. 네 명은 시안 자리에
  /// 맞추고, 사람이 많은 면 자리는 설정 완료 버튼과 겹치지 않게 위아래를 모읍니다.
  static Offset spread(int playerCount, {required bool sides}) =>
      switch (playerCount) {
        4 => sides ? const Offset(1.053, .9) : const Offset(1.136, 1.068),
        > 6 => sides ? const Offset(1.12, .84) : const Offset(1.12, 1),
        > 4 => const Offset(1.12, 1),
        _ => const Offset(1, .92),
      };

  /// 여섯 명이 가운데 표지 둘레에 고르게 앉는 원의 반지름입니다. 위쪽 안내 글과
  /// 가운데 표지에 모두 닿지 않는 거리입니다.
  static const double ringSix = 268;

  /// 가운데 표지는 자리 판 가운데보다 이만큼 위에 있습니다.
  static const double ringUp = 12;

  static const double doneRight = 48;
  static const double doneBottom = 40;

  /// 로비에서 고른 게임이 가운데로 굴러 오는 동안 화면이 겹쳐 바뀌는 시간입니다.
  static const Duration enter = Duration(milliseconds: 760);
  static const Duration exit = Duration(milliseconds: 420);
  static const Curve enterCurve = Interval(.35, 1, curve: Curves.easeInOut);
  static const Duration state = Duration(milliseconds: 220);

  /// 이름표 둘레의 고른 표시입니다.
  static const double haloInner = 3;
  static const double haloOuter = 7;
}
