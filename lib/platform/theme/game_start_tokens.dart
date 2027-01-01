import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 게임이 열리기 전 시작 화면의 치수·색·시간입니다(시안 '게임 시작 로딩').
abstract final class GameStartSpec {
  /// 휴대폰을 가로로 쓰는 게임의 시안 크기입니다.
  static const Size phoneWide = Size(844, 390);

  /// 준비가 끝난 모습을 보여 주고 게임으로 넘어가기까지의 시간입니다.
  static const Duration ready = Duration(milliseconds: 350);
  static const Duration lift = Duration(milliseconds: 450);
  static const Duration state = Duration(milliseconds: 500);
  static const Duration pulse = Duration(milliseconds: 1200);
  static const Duration bob = Duration(milliseconds: 1500);

  /// 다음 단계를 기다리는 동안 막대가 조금씩 차는 시간입니다.
  static const Duration creep = Duration(milliseconds: 2600);

  /// 준비 신호가 오지 않아도 이 시간이 지나면 게임 화면을 보여 줍니다. 게임 화면에
  /// 나가기와 다시 시도가 있어 갇히지 않습니다.
  static const Duration phoneLimit = Duration(seconds: 12);
  static const Duration tabletLimit = Duration(seconds: 40);

  /// 태블릿 자리 하나입니다.
  static const double seat = 152;
  static const double seatRing = 8;
  static const double seatFill = 120;
  static const double seatCharacter = 132;
  static const double seatName = 34;
  static const double seatNameTop = 116;
  static const double barHeight = 10;

  static const Color readyRing = Color(0xFF7CF0B2);
  static Color get text => LobbyProtoStyle.surface;
  static Color get textSoft => LobbyProtoStyle.surfaceA(.86);
  static Color get track => LobbyProtoStyle.surfaceA(.26);
  static Color get ring => LobbyProtoStyle.surfaceA(.3);

  static Color _shade(double alpha) =>
      LobbyProtoStyle.ink.withValues(alpha: alpha);

  /// 그림 위에서 글자가 읽히도록 까는 어둠입니다.
  static LinearGradient get tabletShade => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, .34, .58, 1],
    colors: [_shade(.6), _shade(.16), _shade(.16), _shade(.86)],
  );
  static LinearGradient get phoneShade => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, .34, .78],
    colors: [_shade(.55), _shade(.24), _shade(.9)],
  );
  static LinearGradient get wideShade => LinearGradient(
    stops: const [0, .52, 1],
    colors: [_shade(.45), _shade(.88), _shade(.93)],
  );
}
