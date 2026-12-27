import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/lobby_season.dart';
import 'package:project00/platform/theme/platform_paints.dart';

/// 디자인 캔버스(태블릿 1194×834, 휴대폰 390×844) 시안의 공용 시각 토큰입니다.
///
/// 화면 위젯은 색상 코드·그림자 수치·반지름을 직접 쓰지 않고 이 파일의 값을
/// 사용합니다. 시안이 바뀌면 이 한 곳만 고치면 모든 새 로비 화면에 반영됩니다.
/// 색 원본은 [PlatformPaints]의 `lobby*` 토큰입니다.
abstract final class LobbyProtoStyle {
  /// 음표 단추로 배경음악을 다시 켤 때의 크기(0~100)입니다.
  static const double musicVolume = 30;

  /// 로고 뒤 흰 빛이 번지는 정도입니다.
  static const double logoGlow = 18;

  /// 시안 캔버스 크기입니다. 실제 기기 크기와의 비율로 모든 치수를 줄입니다.
  static const Size tabletCanvas = Size(1194, 834);
  static const Size phoneCanvas = Size(390, 844);

  static const Color ink = PlatformPaints.lobbyText;

  /// 키 컬러입니다. 행사 기간에는 그 행사의 색으로 바뀝니다([LobbySeason]).
  static Color get primary => LobbySeason.current.primary;
  static Color get primarySoft => LobbySeason.current.soft;
  static const Color surface = PlatformPaints.lobbySurface;
  static const Color darkSurface = PlatformPaints.lobbyDarkSurface;
  static const Color cameraSurface = PlatformPaints.lobbyCameraSurface;

  /// 시안이 화면 바탕에 까는 위→아래 그라데이션입니다.
  static LinearGradient get canvas => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [PlatformPaints.lobbySurface, canvasTint],
  );

  /// 결제 화면이 로비 위에 까는 반투명 막입니다.
  static LinearGradient get veil => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      PlatformPaints.lobbySurface.withValues(alpha: .78),
      canvasTint.withValues(alpha: .86),
    ],
  );

  /// 글자·테두리·바탕의 투명도 단계입니다. 시안의 rgba 값과 같습니다.
  static Color inkA(double opacity) => ink.withValues(alpha: opacity);
  static Color primaryA(double opacity) => primary.withValues(alpha: opacity);
  static Color surfaceA(double opacity) => surface.withValues(alpha: opacity);

  static Color get border => primaryA(.12);
  static Color get borderStrong => primaryA(.22);
  static Color get textMuted => inkA(.66);
  static Color get textSubtle => inkA(.6);
  static Color get textBody => inkA(.72);
  static Color get scrim => ink.withValues(alpha: .28);
  static Color get deepScrim => ink.withValues(alpha: .35);

  /// 새 로비 팝업 뒤에 까는 막과 카드 테두리입니다(시안 '모달 새 디자인').
  static Color get modalScrim => ink.withValues(alpha: .32);
  static Color get modalBorder => primaryA(.14);

  /// 팝업 안 연보라 판의 바탕입니다.
  static Color get canvasTint => LobbySeason.current.canvas;

  /// 강조 글자(통계 항목 이름·방침 링크)의 짙은 키 컬러입니다.
  static Color get primaryDeep => LobbySeason.current.deep;

  static const Color success = PlatformPaints.lobbySuccess;
  static const Color successText = PlatformPaints.lobbySuccessText;
  static const Color successSoft = PlatformPaints.lobbySuccessSoft;
  static const Color google = PlatformPaints.lobbyGoogle;

  /// 팝업 카드 그림자입니다.
  static List<BoxShadow> modalShadow(double scale) => [
    BoxShadow(
      color: ink.withValues(alpha: .22),
      blurRadius: 60 * scale,
      offset: Offset(0, 24 * scale),
    ),
  ];

  static const Color away = PlatformPaints.lobbyAway;
  static const Color awayText = PlatformPaints.lobbyAwayText;
  static const Color fresh = PlatformPaints.lobbyFresh;

  /// 요약 바에서 인원·시간을 적는 글자색입니다.
  static const Color metaText = PlatformPaints.lobbyMetaText;

  /// 시안이 쓰는 글자 모음입니다. 게임 이름만 제목용 글꼴을 씁니다.
  static const String titleFamily = 'BlackHanSans';

  /// 게임 이름처럼 굵은 제목입니다. 한글·영문은 시안 글꼴을 쓰고, 중국어는
  /// 글자가 없으므로 [MosiFonts]의 지역 글꼴로 넘어갑니다.
  static TextStyle title(
    double size, {
    Color color = ink,
    double height = 1.1,
    Locale? locale,
    double letterSpacing = -.5,
  }) => TextStyle(
    fontFamily: locale?.languageCode == 'zh'
        ? MosiFonts.bodyFamily(locale)
        : titleFamily,
    fontFamilyFallback: MosiFonts.fallbacks(locale),
    fontWeight: locale?.languageCode == 'zh' ? FontWeight.w900 : null,
    fontSize: size,
    height: height,
    color: color,
    letterSpacing: letterSpacing,
    locale: locale,
  );

  /// 본문 글자입니다. 언어별 글꼴 대체는 [MosiFonts]가 맡습니다.
  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
    double? letterSpacing,
    Locale? locale,
  }) => MosiFonts.sans(
    locale: locale,
    size: size,
    weight: weight,
    color: color ?? ink,
    height: height,
    letterSpacing: letterSpacing,
  );

  /// 유리판(상단 메뉴·요약 바·모달)의 그림자입니다.
  static List<BoxShadow> glassShadow(double scale, {double strength = 1}) => [
    BoxShadow(
      color: primary.withValues(alpha: .12 * strength),
      blurRadius: 30 * scale,
      offset: Offset(0, 12 * scale),
    ),
  ];

  static List<BoxShadow> floatShadow(double scale) => [
    BoxShadow(
      color: primary.withValues(alpha: .14),
      blurRadius: 40 * scale,
      offset: Offset(0, 16 * scale),
    ),
  ];

  static List<BoxShadow> primaryShadow(double scale, {double alpha = .28}) => [
    BoxShadow(
      color: primary.withValues(alpha: alpha),
      blurRadius: 24 * scale,
      offset: Offset(0, 10 * scale),
    ),
  ];

  /// [color] 빛이 도는 버튼 그림자입니다(보라 시작·빨강 탈퇴).
  static List<BoxShadow> tintShadow(
    Color color,
    double scale, {
    double alpha = .28,
  }) => [
    BoxShadow(
      color: color.withValues(alpha: alpha),
      blurRadius: 24 * scale,
      offset: Offset(0, 10 * scale),
    ),
  ];

  static List<BoxShadow> cardShadow(double scale) => [
    BoxShadow(
      color: ink.withValues(alpha: .22),
      blurRadius: 36 * scale,
      offset: Offset(0, 16 * scale),
    ),
  ];

  /// 유리판 공통 모양입니다. 반지름만 화면마다 다릅니다.
  static BoxDecoration glass(
    double scale, {
    required double radius,
    double opacity = .9,
    Color? fill,
    bool bordered = true,
    List<BoxShadow>? shadow,
  }) => BoxDecoration(
    color: fill ?? surfaceA(opacity),
    borderRadius: BorderRadius.circular(radius * scale),
    border: bordered ? Border.all(color: border, width: 1) : null,
    boxShadow: shadow ?? glassShadow(scale),
  );
}
