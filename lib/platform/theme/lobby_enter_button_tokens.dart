import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 휴대폰 방 코드 '입장하기' 버튼의 치수·시간입니다(시안 px, 390×844).
///
/// 상태가 바뀌어도 버튼 크기와 모양은 그대로이고 색과 내용만 바뀝니다.
abstract final class LobbyEnterButtonSpec {
  static const double height = 62;
  static const double radius = 31;
  static const double font = 18;
  static const double countFont = 16;
  static const double messageFont = 16;
  static const double icon = 20;
  static const double iconGap = 8;
  static const double pip = 9;
  static const double pipGap = 5;
  static const double pipsGap = 6;
  static const double pipEmptyScale = .8;
  static const double spinner = 20;
  static const double spinnerStroke = 3;
  static const double spinnerTrackAlpha = .35;
  static const double spinnerGap = 10;
  static const double labelRise = 10;
  static const double labelPadding = 12;
  static const double pressedScale = .98;
  static const List<double> shakeOffsets = <double>[0, -9, 8, -5, 3, 0];

  static const Duration colorDuration = Duration(milliseconds: 350);
  static const Duration labelDuration = Duration(milliseconds: 300);
  static const Duration shakeDuration = Duration(milliseconds: 450);

  /// 실패 모습을 보여 준 뒤 다시 누를 수 있게 돌아가는 시간입니다.
  static const Duration errorHold = Duration(milliseconds: 2200);

  /// '입장했어요'를 보여 준 뒤 다음 화면으로 넘어가는 시간입니다.
  static const Duration successHold = Duration(milliseconds: 700);
}

/// 입장하기 버튼의 상태별 색입니다.
final class LobbyEnterButtonLook {
  const LobbyEnterButtonLook._({
    required this.background,
    required this.foreground,
    this.border = const Color(0x00000000),
    this.shadow,
    this.shadowAlpha = .28,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final Color? shadow;
  final double shadowAlpha;

  static LobbyEnterButtonLook get typing => LobbyEnterButtonLook._(
    // 뒤의 무늬가 비치지 않게 흰색 위에 섞어 둡니다.
    background: Color.alphaBlend(
      LobbyProtoStyle.primaryA(0.059),
      LobbyProtoStyle.surface,
    ),
    foreground: LobbyProtoStyle.primaryDeep,
    border: LobbyProtoStyle.primaryA(0.22),
  );

  static LobbyEnterButtonLook get ready => LobbyEnterButtonLook._(
    background: LobbyProtoStyle.primary,
    foreground: PlatformPaints.lobbySurface,
    shadow: LobbyProtoStyle.primary,
  );

  static LobbyEnterButtonLook get progress => LobbyEnterButtonLook._(
    background: LobbyProtoStyle.primaryDeep,
    foreground: PlatformPaints.lobbySurface,
    shadow: LobbyProtoStyle.primary,
    shadowAlpha: .24,
  );

  static const error = LobbyEnterButtonLook._(
    background: PlatformPaints.lobbyFresh,
    foreground: PlatformPaints.lobbySurface,
    border: Color(0x00C81E33),
    shadow: PlatformPaints.lobbyFresh,
  );

  static const success = LobbyEnterButtonLook._(
    background: PlatformPaints.lobbySuccess,
    foreground: PlatformPaints.lobbySurface,
    border: Color(0x001F9D61),
    shadow: PlatformPaints.lobbySuccess,
  );

  /// 아직 넣지 않은 글자의 점입니다.
  static Color get pipEmpty => LobbyProtoStyle.primaryA(0.22);
  static Color get pipFilled => LobbyProtoStyle.primary;
}
