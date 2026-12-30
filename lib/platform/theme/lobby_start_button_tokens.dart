import 'package:flutter/painting.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_season.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 태블릿 시작 버튼의 치수·시간·색입니다(디자인 캔버스 '시작 버튼 · 인원 상태').
///
/// 치수는 시안 px이며 화면 비율에 맞춰 줄이거나 늘립니다. 버튼 크기와 모양은
/// 상태가 바뀌어도 그대로이고, 색과 글자만 바뀝니다.
abstract final class LobbyStartButtonSpec {
  static const double width = 280;
  static const double height = 80;
  static const double radius = 26;

  /// 아래 '설명 보기' 버튼입니다.
  static const double infoHeight = 60;
  static const double infoRadius = 22;
  static const double infoFont = 18;
  static const double infoIcon = 20;
  static const double gap = 8;

  static const double labelFont = 23;
  static const double readyFont = 34;
  static const double readyIcon = 34;
  static const double readyLetterSpacing = 2;
  static const double startingFont = 26;
  static const double subFont = 14;
  static const double icon = 24;
  static const double iconGap = 8;
  static const double readyIconGap = 14;
  static const double lineGap = 6;
  static const double pipsGap = 9;
  static const double pip = 12;
  static const double pipGap = 6;
  static const double pipEmptyScale = .8;
  static const double dotSize = 6;
  static const double spinner = 24;
  static const double spinnerStroke = 3;
  static const double spinnerTrackAlpha = .35;
  static const double labelHeight = 1.15;
  static const double labelPadding = 12;
  static const double subOpacity = .75;

  /// 이유 말풍선입니다(버튼 줄 위에 뜹니다).
  static const double hintGap = 12;
  static const double hintMaxWidth = 460;
  static const double hintFont = 16;
  static const double hintRadius = 16;
  static const EdgeInsets hintPadding = EdgeInsets.symmetric(
    horizontal: 18,
    vertical: 12,
  );
  static const double hintRise = 8;

  /// 말풍선 한 줄 높이(시안 px)입니다. 떠오르는 거리를 비율로 바꿀 때 씁니다.
  static const double hintMaxHeight = 48;

  /// 흔들림·튐의 크기입니다.
  static const List<double> shakeOffsets = <double>[0, -9, 8, -5, 3, 0];
  static const List<double> popScales = <double>[1, 1.08, .97, 1];
  static const double labelRise = 12;

  static const Duration colorDuration = Duration(milliseconds: 350);
  static const Duration labelDuration = Duration(milliseconds: 300);
  static const Duration pipDuration = Duration(milliseconds: 300);
  static const Duration popDuration = Duration(milliseconds: 500);
  static const Duration shakeDuration = Duration(milliseconds: 450);
  static const Duration sweepDuration = Duration(milliseconds: 700);
  static const Duration hintDuration = Duration(milliseconds: 300);
  static const Duration hintHold = Duration(milliseconds: 2200);
}

/// 시작 버튼의 상태별 색입니다.
final class LobbyStartButtonLook {
  const LobbyStartButtonLook._({
    required this.background,
    required this.foreground,
    required this.border,
    this.shadow,
    this.shadowAlpha = 0,
    this.shadowBlur = 0,
    this.shadowY = 0,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final Color? shadow;
  final double shadowAlpha;
  final double shadowBlur;
  final double shadowY;

  static LobbyStartButtonLook get waiting => LobbyStartButtonLook._(
    background: LobbyProtoStyle.primaryA(0.059),
    foreground: LobbyProtoStyle.primaryDeep,
    border: LobbyProtoStyle.primaryA(0.22),
  );

  static LobbyStartButtonLook get short => LobbyStartButtonLook._(
    background: LobbyProtoStyle.primarySoft,
    foreground: LobbyProtoStyle.primaryDeep,
    border: LobbyProtoStyle.primaryA(0),
  );

  static LobbyStartButtonLook get ready => LobbyStartButtonLook._(
    background: LobbyProtoStyle.primary,
    foreground: PlatformPaints.lobbySurface,
    border: LobbyProtoStyle.primaryA(0),
    shadow: LobbyProtoStyle.primary,
    shadowAlpha: .38,
    shadowBlur: 30,
    shadowY: 14,
  );

  static LobbyStartButtonLook get over =>
      LobbySeason.current.warmKey ? _overNeutral : _over;

  static const _over = LobbyStartButtonLook._(
    background: PlatformPaints.lobbyFresh,
    foreground: PlatformPaints.lobbySurface,
    border: Color(0x00C81E33),
    shadow: PlatformPaints.lobbyFresh,
    shadowAlpha: .32,
    shadowBlur: 30,
    shadowY: 14,
  );

  /// 키 컬러가 빨강인 행사에서는 못 여는 상태가 시작 버튼처럼 보이지 않게 회색을 씁니다.
  static const _overNeutral = LobbyStartButtonLook._(
    background: PlatformPaints.lobbyBlocked,
    foreground: PlatformPaints.lobbySurface,
    border: Color(0x004B4550),
    shadow: PlatformPaints.lobbyBlocked,
    shadowAlpha: .32,
    shadowBlur: 30,
    shadowY: 14,
  );

  static LobbyStartButtonLook get starting => LobbyStartButtonLook._(
    background: LobbyProtoStyle.primaryDeep,
    foreground: PlatformPaints.lobbySurface,
    border: LobbyProtoStyle.primaryA(0),
    shadow: LobbyProtoStyle.primary,
    shadowAlpha: .3,
    shadowBlur: 24,
    shadowY: 10,
  );

  /// 빈 점(아직 안 들어온 자리)의 색입니다.
  static Color get pipEmpty => LobbyProtoStyle.primaryA(0.22);
  static Color get pipFilled => LobbyProtoStyle.primary;

  /// 지나가는 빛입니다.
  static const Color sweep = Color(0x73FFFFFF);
  static const Color sweepEdge = Color(0x00FFFFFF);
}
