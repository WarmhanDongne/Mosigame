import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
// [mosi_design.dart] 는 모시겜 앱 전체가 함께 쓰는 디자인 토큰과 기본 부품을 모은 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Design] : 색·글꼴·굵은 테두리·오프셋 그림자 부품을 정의함
//
// 플랫폼 화면(로그인, 선반, 상점)과 게임 안 공용 모달(설정, 규칙, 나가기)이 같은
// 모양을 써야 해서 플랫폼이 아니라 game_kit에 둡니다. 게임 package가 플랫폼을
// import하지 않아도 같은 디자인을 쓸 수 있습니다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:flutter/material.dart';

export 'package:game_kit/mosi_ui/mosi_motion.dart';
export 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
export 'package:game_kit/mosi_ui/mosi_balanced_text.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/core/constants/room_character_skin.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

//=======================색 토큰==============================
/// 시안의 고정 색입니다. 화면마다 바뀌는 배경은 [MosiShelfTheme]이 정합니다.
abstract final class MosiColors {
  static const violet = Color(0xFF5A3FF0);
  static const violetDeep = Color(0xFF3A22C8);
  static const lilac = Color(0xFF8A78F8);
  static const court = Color(0xFF2F6FD0);
  static const navy = Color(0xFF0E0A3D);
  static const navyDeepest = Color(0xFF05031F);
  static const ink = Color(0xFF111111);
  static const ink2 = Color(0xFF26263A);
  static const white = Color(0xFFFFFFFF);
  static const lime = Color(0xFFA4D65E);
  static const sky = Color(0xFF3E8BE6);
  static const sun = Color(0xFFF2E14C);
  static const coral = Color(0xFFE8835A);
  static const red = Color(0xFFE0465A);
  static const green = Color(0xFF1F6E4A);
  static const cream = Color(0xFFF7F4EC);
  static const paper = Color(0xFFF1ECE0);

  /// 흰 바탕 위 보조 글자입니다(4.5:1 이상).
  static const muted = Color(0xFF55527A);
  static const mutedStrong = Color(0xFF4A4766);

  /// 흰 바탕 위 비활성 점선·빈 자리 글자입니다.
  static const navyFaint = Color(0x660E0A3D);
  static const navyDim = Color(0x9E0E0A3D);

  /// 모달 뒤를 덮는 남색 막입니다.
  static const scrim = Color(0x9E0E0A3D);

  /// 현재 ThemeData의 공용 색상 토큰으로 고정 색상을 해석합니다.
  ///
  /// 기존 호출부가 `MosiColors.lime` 같은 값을 넘겨도 공용 디자인 부품은
  /// 특별일 테마의 토큰을 사용할 수 있습니다. ThemeExtension이 없으면
  /// 기존 고정값을 그대로 반환하므로 Preview·게임 패키지도 안전합니다.
  static Color resolve(BuildContext context, Color color) =>
      Theme.of(context).extension<MosiColorTheme>()?.resolve(color) ?? color;
}

/// BuildContext에서 공용 색상 토큰을 읽는 짧은 진입점입니다.
///
/// 화면 코드가 고정 [MosiColors] 값을 직접 사용하지 않고 이 확장을 통하면
/// 기본 테마와 특별일 테마가 같은 호출 경계를 공유합니다.
extension MosiColorContext on BuildContext {
  Color mosiColor(Color color) => MosiColors.resolve(this, color);
}

/// 출시 보류된 윷놀이의 이전 호출부만 위한 호환 브리지입니다.
/// 신규/수정 UI는 MosiColorTheme.of(context)를 읽고 Painter에 전달합니다.
abstract final class MosiRuntimeColors {
  static MosiColorTheme _theme = MosiColorTheme.base;

  static void update(MosiColorTheme theme) => _theme = theme;

  static Color resolve(Color color) => _theme.resolve(color);
}

/// 원본 색상으로 역할을 추측하지 않는 신규 UI 색상 경계입니다.
enum MosiColorRole {
  primary,
  primaryStrong,
  surface,
  surfaceMuted,
  text,
  textMuted,
  border,
  accent,
  darkSurface,
  onPrimary,
  onSurface,
  onDanger,
  disabledSurface,
  disabledText,
  focus,
}

/// game_kit이 project00의 플랫폼 코드를 참조하지 않고도 특별일 색상을 받을
/// 수 있는 ThemeExtension입니다. 기본값은 기존 [MosiColors]와 동일합니다.
@immutable
class MosiColorTheme extends ThemeExtension<MosiColorTheme> {
  const MosiColorTheme({
    this.enabled = false,
    required this.primary,
    required this.primarySoft,
    required this.text,
    required this.textMuted,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceAlt,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
    required this.scrim,
    this.onPrimary = MosiColors.white,
    this.onSurface = MosiColors.navy,
    this.onDanger = MosiColors.white,
    this.disabledSurface = MosiColors.cream,
    this.disabledText = MosiColors.muted,
    this.focus = MosiColors.violet,
  });

  final bool enabled;
  final Color primary;
  final Color primarySoft;
  final Color text;
  final Color textMuted;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceAlt;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;
  final Color scrim;
  final Color onPrimary;
  final Color onSurface;
  final Color onDanger;
  final Color disabledSurface;
  final Color disabledText;
  final Color focus;

  static const base = MosiColorTheme(
    primary: MosiColors.violet,
    primarySoft: MosiColors.lilac,
    text: MosiColors.navy,
    textMuted: MosiColors.muted,
    surface: MosiColors.white,
    surfaceMuted: MosiColors.cream,
    surfaceAlt: MosiColors.paper,
    border: MosiColors.ink,
    success: MosiColors.green,
    warning: MosiColors.sun,
    danger: MosiColors.red,
    scrim: MosiColors.scrim,
    onPrimary: MosiColors.white,
    onSurface: MosiColors.navy,
    onDanger: MosiColors.white,
    disabledSurface: MosiColors.cream,
    disabledText: MosiColors.muted,
    focus: MosiColors.violet,
  );

  /// Widget 또는 Painter를 생성할 때 읽고 불변 값으로 전달합니다.
  static MosiColorTheme of(BuildContext context) =>
      Theme.of(context).extension<MosiColorTheme>() ?? base;

  /// 키 컬러가 어두워도 버튼 글자가 묻히지 않도록 대비를 확보합니다.
  Color readableOn(Color background, Color preferred) {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (math.max(x, y) + .05) / (math.min(x, y) + .05);
    }

    if (!enabled || contrast(background, preferred) >= 4.5) return preferred;
    return contrast(background, Colors.white) >=
            contrast(background, Colors.black)
        ? Colors.white
        : Colors.black;
  }

  Color pick(MosiColorRole role, Color original) {
    if (!enabled) return original;
    final selected = switch (role) {
      MosiColorRole.primary => primary,
      MosiColorRole.primaryStrong => Color.lerp(primary, text, .35)!,
      MosiColorRole.surface => surface,
      MosiColorRole.surfaceMuted => surfaceMuted,
      MosiColorRole.text => text,
      MosiColorRole.textMuted => textMuted,
      MosiColorRole.border => border,
      MosiColorRole.accent => warning,
      MosiColorRole.onPrimary => onPrimary,
      MosiColorRole.onSurface => onSurface,
      MosiColorRole.onDanger => onDanger,
      MosiColorRole.disabledSurface => disabledSurface,
      MosiColorRole.disabledText => disabledText,
      MosiColorRole.focus => focus,
      MosiColorRole.darkSurface => Color.lerp(
        text,
        primary,
        (.08 + original.computeLuminance() * .5).clamp(.08, .6),
      )!,
    };
    return selected.withValues(alpha: original.a);
  }

  Color resolve(Color color) {
    if (!enabled) return color;
    Color withSourceAlpha(Color themed) =>
        color.a == 1 ? themed : themed.withValues(alpha: color.a);
    bool sameRgb(Color left, Color right) =>
        (left.toARGB32() & 0x00FFFFFF) == (right.toARGB32() & 0x00FFFFFF);
    if (sameRgb(color, MosiColors.violet) ||
        sameRgb(color, MosiColors.violetDeep) ||
        sameRgb(color, MosiColors.court) ||
        sameRgb(color, MosiColors.sky) ||
        sameRgb(color, MosiColors.lime)) {
      return withSourceAlpha(primary);
    }
    if (sameRgb(color, MosiColors.lilac)) return withSourceAlpha(primarySoft);
    if (sameRgb(color, MosiColors.navy) ||
        sameRgb(color, MosiColors.navyDeepest)) {
      return withSourceAlpha(text);
    }
    if (sameRgb(color, MosiColors.ink) || sameRgb(color, MosiColors.ink2)) {
      return withSourceAlpha(border);
    }
    if (sameRgb(color, MosiColors.muted) ||
        sameRgb(color, MosiColors.mutedStrong)) {
      return withSourceAlpha(textMuted);
    }
    if (sameRgb(color, MosiColors.white)) return withSourceAlpha(surface);
    if (sameRgb(color, MosiColors.cream)) {
      return withSourceAlpha(surfaceMuted);
    }
    if (sameRgb(color, MosiColors.paper)) return withSourceAlpha(surfaceAlt);
    if (sameRgb(color, MosiColors.green)) return withSourceAlpha(success);
    if (sameRgb(color, MosiColors.sun)) return withSourceAlpha(warning);
    if (sameRgb(color, MosiColors.red) || sameRgb(color, MosiColors.coral)) {
      return withSourceAlpha(danger);
    }
    if (sameRgb(color, MosiColors.scrim)) return withSourceAlpha(scrim);
    if (sameRgb(color, MosiColors.navyFaint) ||
        sameRgb(color, MosiColors.navyDim)) {
      return text.withValues(alpha: color.a);
    }

    // 게임별 테마의 배경·강조색도 공용 특별일 팔레트에 연결합니다. 게임
    // 패키지는 project00을 참조하지 않으므로 원색을 여기서 역할로만
    // 해석하고, 카드·캐릭터 일러스트처럼 고유한 아트 색은 그대로 둡니다.
    if (sameRgb(color, const Color(0xFF2B1E6B)) ||
        sameRgb(color, const Color(0xFF6C4CF0)) ||
        sameRgb(color, const Color(0xFF4A3AA8)) ||
        sameRgb(color, const Color(0xFF6E2A82)) ||
        sameRgb(color, const Color(0xFF3F1A5C))) {
      return withSourceAlpha(primary);
    }
    if (sameRgb(color, const Color(0xFF1E6A45))) {
      return withSourceAlpha(success);
    }
    if (sameRgb(color, const Color(0xFFC9A25B)) ||
        sameRgb(color, const Color(0xFFE2C27E)) ||
        sameRgb(color, const Color(0xFFD8AF69))) {
      return withSourceAlpha(warning);
    }
    if (sameRgb(color, const Color(0xFFE0243A)) ||
        sameRgb(color, const Color(0xFFA3263B)) ||
        sameRgb(color, const Color(0xFFC9242A)) ||
        sameRgb(color, const Color(0xFFE23A3A)) ||
        sameRgb(color, const Color(0xFFD42A2F)) ||
        sameRgb(color, const Color(0xFF9A1426)) ||
        sameRgb(color, const Color(0xFF7D1D22)) ||
        sameRgb(color, const Color(0xFF9B262C))) {
      return withSourceAlpha(danger);
    }
    if (sameRgb(color, const Color(0xFFF4EFFF)) ||
        sameRgb(color, const Color(0xFFF3EEE6)) ||
        sameRgb(color, const Color(0xFFF4F8F4)) ||
        sameRgb(color, const Color(0xFFFBFCFA)) ||
        sameRgb(color, const Color(0xFFF7F0E4))) {
      return withSourceAlpha(surface);
    }
    if (sameRgb(color, const Color(0xFF6B6390)) ||
        sameRgb(color, const Color(0xFF5A4170)) ||
        sameRgb(color, const Color(0xFFA898BC)) ||
        sameRgb(color, const Color(0xFFD8C9EA)) ||
        sameRgb(color, const Color(0xFFB7CCBF)) ||
        sameRgb(color, const Color(0xFFB9AE9C))) {
      return withSourceAlpha(textMuted);
    }
    if (sameRgb(color, const Color(0xFF141414)) ||
        sameRgb(color, const Color(0xFF141A17)) ||
        sameRgb(color, const Color(0xFF0C1B13))) {
      return withSourceAlpha(text);
    }
    if (sameRgb(color, const Color(0xFF3A2350)) ||
        sameRgb(color, const Color(0xFFC8C0B4)) ||
        sameRgb(color, const Color(0xFFDFE5E0)) ||
        sameRgb(color, const Color(0xFFB3BEB7))) {
      return withSourceAlpha(border);
    }
    if (sameRgb(color, const Color(0xFF160C1F)) ||
        sameRgb(color, const Color(0xFF2B1F1B)) ||
        sameRgb(color, const Color(0xFF1B1022)) ||
        sameRgb(color, const Color(0xFF22122F)) ||
        sameRgb(color, const Color(0xFF2B1640)) ||
        sameRgb(color, const Color(0xFF1E1C1A)) ||
        sameRgb(color, const Color(0xFF0B1F16)) ||
        sameRgb(color, const Color(0xFF0D2419)) ||
        sameRgb(color, const Color(0xFF26443A)) ||
        sameRgb(color, const Color(0xFF162A21)) ||
        sameRgb(color, const Color(0xFF09140F)) ||
        sameRgb(color, const Color(0xFF1B1B1B))) {
      return withSourceAlpha(surfaceMuted);
    }
    if (sameRgb(color, const Color(0xFF351707)) ||
        sameRgb(color, const Color(0xFF5A3F14)) ||
        sameRgb(color, const Color(0xFF103C2A))) {
      return withSourceAlpha(surfaceMuted);
    }
    if (sameRgb(color, const Color(0xFF0D0912)) ||
        sameRgb(color, const Color(0xFF121110)) ||
        sameRgb(color, const Color(0xFF1B1530)) ||
        sameRgb(color, const Color(0xFF17110F))) {
      return withSourceAlpha(text);
    }
    if (sameRgb(color, const Color(0xFFB3201F)) ||
        sameRgb(color, const Color(0xFFB8262B)) ||
        sameRgb(color, const Color(0xFFFF6B7A)) ||
        sameRgb(color, const Color(0xFFFF8A96))) {
      return withSourceAlpha(danger);
    }
    if (sameRgb(color, const Color(0xFFD6B36A)) ||
        sameRgb(color, const Color(0xFFC9A25B)) ||
        sameRgb(color, const Color(0xFFD7B56D)) ||
        sameRgb(color, const Color(0xFFFFC93C))) {
      return withSourceAlpha(warning);
    }
    if (sameRgb(color, const Color(0xFFF3EEE6)) ||
        sameRgb(color, const Color(0xFFF8F1E5)) ||
        sameRgb(color, const Color(0xFFF4EFFF)) ||
        sameRgb(color, const Color(0xFFE6D8BC)) ||
        sameRgb(color, const Color(0xFFF2EADB))) {
      return withSourceAlpha(surface);
    }

    // 윷놀이 공통 팔레트: 한지 화면 색은 특별일 키 컬러에
    // 연결하고, 말·카드 일러스트 안의 픽셀 색상은 변경하지 않습니다.
    if (sameRgb(color, const Color(0xFF2B4C8C)) ||
        sameRgb(color, const Color(0xFF18305E)) ||
        sameRgb(color, const Color(0xFF2F4DB0)) ||
        sameRgb(color, const Color(0xFF3C5FD0))) {
      return withSourceAlpha(primary);
    }
    if (sameRgb(color, const Color(0xFFC21F2E)) ||
        sameRgb(color, const Color(0xFF7A1019)) ||
        sameRgb(color, const Color(0xFFB4453A))) {
      return withSourceAlpha(danger);
    }
    if (sameRgb(color, const Color(0xFF3E7D5E)) ||
        sameRgb(color, const Color(0xFF3F7A5A)) ||
        sameRgb(color, const Color(0xFF24503A))) {
      return withSourceAlpha(success);
    }
    if (sameRgb(color, const Color(0xFFC9B8FF))) {
      return withSourceAlpha(primarySoft);
    }
    if (sameRgb(color, const Color(0xFFE8B65A)) ||
        sameRgb(color, const Color(0xFFE0A93C)) ||
        sameRgb(color, const Color(0xFF9A6F1C)) ||
        sameRgb(color, const Color(0xFFE9E2FF))) {
      return withSourceAlpha(warning);
    }
    if (sameRgb(color, const Color(0xFFF3EBDC)) ||
        sameRgb(color, const Color(0xFFFBF6EA)) ||
        sameRgb(color, const Color(0xFFEFE4CE)) ||
        sameRgb(color, const Color(0xFFEEF1F6)) ||
        sameRgb(color, const Color(0xFFC9B8FF))) {
      return withSourceAlpha(surface);
    }

    // Final Call 결과 화면 팔레트.
    if (sameRgb(color, const Color(0xFFA70008))) {
      return withSourceAlpha(danger);
    }
    if (sameRgb(color, const Color(0xFF071B2C)) ||
        sameRgb(color, const Color(0xFF102D44)) ||
        sameRgb(color, const Color(0xFF061525))) {
      return withSourceAlpha(text);
    }
    return color;
  }

  @override
  MosiColorTheme copyWith({
    bool? enabled,
    Color? primary,
    Color? primarySoft,
    Color? text,
    Color? textMuted,
    Color? surface,
    Color? surfaceMuted,
    Color? surfaceAlt,
    Color? border,
    Color? success,
    Color? warning,
    Color? danger,
    Color? scrim,
    Color? onPrimary,
    Color? onSurface,
    Color? onDanger,
    Color? disabledSurface,
    Color? disabledText,
    Color? focus,
  }) => MosiColorTheme(
    enabled: enabled ?? this.enabled,
    primary: primary ?? this.primary,
    primarySoft: primarySoft ?? this.primarySoft,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    border: border ?? this.border,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    scrim: scrim ?? this.scrim,
    onPrimary: onPrimary ?? this.onPrimary,
    onSurface: onSurface ?? this.onSurface,
    onDanger: onDanger ?? this.onDanger,
    disabledSurface: disabledSurface ?? this.disabledSurface,
    disabledText: disabledText ?? this.disabledText,
    focus: focus ?? this.focus,
  );

  @override
  MosiColorTheme lerp(covariant MosiColorTheme? other, double t) {
    if (other == null) return this;
    return MosiColorTheme(
      enabled: t < .5 ? enabled : other.enabled,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      disabledSurface: Color.lerp(disabledSurface, other.disabledSurface, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
    );
  }
}

//=======================글꼴==============================
/// 번들 글꼴은 package 경로로, 중국어 대체 글꼴은 기기 글꼴 이름으로 지정합니다.
abstract final class MosiFonts {
  static const package = 'game_kit';
  static const body = 'IBMPlexSansKR';
  static const display = 'SpaceGrotesk';
  static const serif = 'PlayfairDisplay';

  /// 로고 워드마크 전용 글꼴입니다. 본문에는 쓰지 않습니다.
  static const logo = 'DoHyeon';

  // Fully-qualified bundled families keep native fallbacks out of the package
  // namespace. Flutter can then choose a system CJK font for the active script.
  static List<String> fallbacks(Locale? locale) {
    if (locale?.languageCode == 'zh') {
      final traditional =
          locale?.scriptCode == 'Hant' ||
          const ['TW', 'HK', 'MO'].contains(locale?.countryCode);
      return [
        if (traditional) ...[
          'PingFang TC',
          'Microsoft JhengHei',
          'Noto Sans CJK TC',
          'Noto Sans TC',
        ] else ...[
          'PingFang SC',
          'Microsoft YaHei',
          'Noto Sans CJK SC',
          'Noto Sans SC',
        ],
        'sans-serif',
        'packages/$package/$body',
      ];
    }
    return ['packages/$package/$body', 'sans-serif'];
  }

  static String bodyFamily(Locale? locale) => locale?.languageCode == 'zh'
      ? fallbacks(locale).first
      : 'packages/$package/$body';

  /// 본문 한글 글꼴입니다.
  static TextStyle sans({
    Locale? locale,
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: bodyFamily(locale),
    fontFamilyFallback: fallbacks(locale),
    locale: locale,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  /// 영문 라벨(`MOSIGAME`, `JOIN ROOM`)과 숫자 강조에 씁니다.
  static TextStyle grotesk({
    Locale? locale,
    double size = 12,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
    double? height,
  }) => TextStyle(
    fontFamily: 'packages/$package/$display',
    fontFamilyFallback: fallbacks(locale),
    locale: locale,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );

  /// 게임 상자 제목(`LIAR'S POKER`)에 씁니다.
  static TextStyle playfair({
    Locale? locale,
    double size = 18,
    Color? color,
    double? letterSpacing,
    double? height,
  }) => TextStyle(
    fontFamily: 'packages/$package/$serif',
    fontFamilyFallback: fallbacks(locale),
    locale: locale,
    fontSize: size,
    fontWeight: FontWeight.w900,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

/// 의미 기반 공용 글자 스타일입니다.
///
/// 화면에서 숫자 글자 크기를 직접 조합하지 않고 역할을 전달합니다. 앱 테마가
/// 주입되면 플랫폼 전체가 같은 기준으로 바뀌고, game_kit만 실행하는 Preview는
/// 현재 번들 글꼴과 기본값을 사용합니다.
@immutable
class MosiTypography extends ThemeExtension<MosiTypography> {
  const MosiTypography({
    required this.display,
    required this.screenTitle,
    required this.sectionTitle,
    required this.body,
    required this.bodySmall,
    required this.button,
    required this.label,
    required this.caption,
    required this.numeric,
  });

  factory MosiTypography.fromLocale(Locale? locale) => MosiTypography(
    display: MosiFonts.grotesk(
      locale: locale,
      size: 28,
      weight: FontWeight.w800,
    ),
    screenTitle: MosiFonts.sans(
      locale: locale,
      size: 24,
      weight: FontWeight.w800,
    ),
    sectionTitle: MosiFonts.sans(
      locale: locale,
      size: 18,
      weight: FontWeight.w700,
    ),
    body: MosiFonts.sans(locale: locale, size: 15, height: 1.45),
    bodySmall: MosiFonts.sans(locale: locale, size: 13, height: 1.4),
    button: MosiFonts.sans(locale: locale, size: 16, weight: FontWeight.w700),
    label: MosiFonts.sans(locale: locale, size: 14, weight: FontWeight.w600),
    caption: MosiFonts.sans(locale: locale, size: 12, height: 1.35),
    numeric: MosiFonts.grotesk(
      locale: locale,
      size: 18,
      weight: FontWeight.w800,
    ),
  );

  final TextStyle display;
  final TextStyle screenTitle;
  final TextStyle sectionTitle;
  final TextStyle body;
  final TextStyle bodySmall;
  final TextStyle button;
  final TextStyle label;
  final TextStyle caption;
  final TextStyle numeric;

  static MosiTypography of(BuildContext context) =>
      Theme.of(context).extension<MosiTypography>() ??
      MosiTypography.fromLocale(Localizations.maybeLocaleOf(context));

  @override
  MosiTypography copyWith({
    TextStyle? display,
    TextStyle? screenTitle,
    TextStyle? sectionTitle,
    TextStyle? body,
    TextStyle? bodySmall,
    TextStyle? button,
    TextStyle? label,
    TextStyle? caption,
    TextStyle? numeric,
  }) => MosiTypography(
    display: display ?? this.display,
    screenTitle: screenTitle ?? this.screenTitle,
    sectionTitle: sectionTitle ?? this.sectionTitle,
    body: body ?? this.body,
    bodySmall: bodySmall ?? this.bodySmall,
    button: button ?? this.button,
    label: label ?? this.label,
    caption: caption ?? this.caption,
    numeric: numeric ?? this.numeric,
  );

  @override
  MosiTypography lerp(covariant MosiTypography? other, double t) {
    if (other == null) return this;
    return MosiTypography(
      display: TextStyle.lerp(display, other.display, t)!,
      screenTitle: TextStyle.lerp(screenTitle, other.screenTitle, t)!,
      sectionTitle: TextStyle.lerp(sectionTitle, other.sectionTitle, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodySmall: TextStyle.lerp(bodySmall, other.bodySmall, t)!,
      button: TextStyle.lerp(button, other.button, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
      numeric: TextStyle.lerp(numeric, other.numeric, t)!,
    );
  }
}

//=======================선반 배경 테마==============================
/// 선반·상세 화면 배경색 묶음입니다. 고른 게임마다 배경이 바뀝니다.
@immutable
class MosiShelfTheme {
  const MosiShelfTheme({
    required this.ground,
    required this.fg,
    required this.fgDim,
    required this.deep,
    required this.btnBg,
    required this.btnFg,
    required this.accA,
    required this.accB,
    this.btnShadow,
    this.panel,
  });

  final Color ground;
  final Color fg;
  final Color fgDim;
  final Color deep;
  final Color btnBg;
  final Color btnFg;
  final Color accA;
  final Color accB;

  /// 선반·방 패널 버튼 아래 그림자 색입니다. null이면 각 버튼의 기존 그림자 색
  /// (선반 버튼은 먹색, 방 패널 버튼은 [deep])을 그대로 씁니다.
  final Color? btnShadow;

  /// 로비 방 패널 카드의 바탕색입니다. null이면 기존 흰 카드입니다.
  final Color? panel;

  /// 게임별 선반 팔레트에 현재 공용 특별일 색상 테마를 적용합니다.
  MosiShelfTheme resolve(BuildContext context) {
    final palette = Theme.of(context).extension<MosiColorTheme>();
    if (palette?.enabled == true) {
      // 특별일에는 게임별 세부 팔레트도 공용 키 컬러 조합으로 수렴시켜
      // 선반·상세·휴대폰 대기 화면이 서로 다른 색으로 남지 않게 합니다.
      return MosiShelfTheme(
        ground: palette!.primary,
        fg: palette.surface,
        fgDim: palette.surface.withValues(alpha: fg.a),
        deep: palette.text,
        btnBg: palette.primarySoft,
        btnFg: palette.text,
        accA: palette.warning,
        accB: palette.danger,
      );
    }
    return this;
  }

  static const violet = MosiShelfTheme(
    ground: MosiColors.violet,
    fg: MosiColors.white,
    fgDim: Color(0x99FFFFFF),
    deep: MosiColors.navy,
    btnBg: MosiColors.lime,
    btnFg: MosiColors.navy,
    accA: MosiColors.lime,
    accB: MosiColors.sun,
  );

  static const court = MosiShelfTheme(
    ground: MosiColors.court,
    fg: MosiColors.white,
    fgDim: Color(0x99FFFFFF),
    deep: MosiColors.navy,
    btnBg: MosiColors.sun,
    btnFg: MosiColors.navy,
    accA: MosiColors.sun,
    accB: MosiColors.sun,
  );

  static const midnight = MosiShelfTheme(
    ground: MosiColors.navy,
    fg: MosiColors.white,
    fgDim: Color(0x80FFFFFF),
    deep: MosiColors.navyDeepest,
    btnBg: MosiColors.coral,
    btnFg: MosiColors.navy,
    accA: MosiColors.coral,
    accB: MosiColors.coral,
  );

  static const paper = MosiShelfTheme(
    ground: MosiColors.paper,
    fg: MosiColors.navy,
    fgDim: Color(0x800E0A3D),
    deep: MosiColors.navy,
    btnBg: MosiColors.violet,
    btnFg: MosiColors.white,
    accA: MosiColors.violet,
    accB: MosiColors.court,
  );

  static const lime = MosiShelfTheme(
    ground: MosiColors.lime,
    fg: MosiColors.navy,
    fgDim: Color(0x8C0E0A3D),
    deep: MosiColors.navy,
    btnBg: MosiColors.navy,
    btnFg: MosiColors.lime,
    accA: MosiColors.violetDeep,
    accB: MosiColors.navy,
  );

  static MosiShelfTheme lerp(MosiShelfTheme a, MosiShelfTheme b, double t) =>
      MosiShelfTheme(
        ground: Color.lerp(a.ground, b.ground, t)!,
        fg: Color.lerp(a.fg, b.fg, t)!,
        fgDim: Color.lerp(a.fgDim, b.fgDim, t)!,
        deep: Color.lerp(a.deep, b.deep, t)!,
        btnBg: Color.lerp(a.btnBg, b.btnBg, t)!,
        btnFg: Color.lerp(a.btnFg, b.btnFg, t)!,
        accA: Color.lerp(a.accA, b.accA, t)!,
        accB: Color.lerp(a.accB, b.accB, t)!,
        btnShadow: _lerpOptional(a.btnShadow, b.btnShadow, t),
        panel: _lerpOptional(a.panel, b.panel, t),
      );

  // 한쪽만 값이 있으면 투명으로 번지지 않게 가까운 쪽 값을 그대로 씁니다.
  static Color? _lerpOptional(Color? a, Color? b, double t) =>
      a == null || b == null ? (t < .5 ? a : b) : Color.lerp(a, b, t);
}

//=======================굵은 테두리 + 오프셋 그림자 상자==============================
/// 시안의 기본 면입니다: 굵은 검은 테두리와 번지지 않는 오프셋 그림자.
class MosiBox extends StatelessWidget {
  const MosiBox({
    super.key,
    required this.child,
    this.color = MosiColors.white,
    this.borderColor = MosiColors.ink,
    this.borderWidth = 3,
    this.radius = 10,
    this.shadowOffset = 10,
    this.shadowColor = MosiColors.navy,
    this.padding,
    this.width,
    this.height,
    this.clip = false,
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double radius;
  final double shadowOffset;
  final Color shadowColor;
  final EdgeInsetsGeometry? padding;
  final double? width;
  final double? height;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = MosiColors.resolve(context, color);
    final resolvedBorderColor = MosiColors.resolve(context, borderColor);
    final resolvedShadowColor = MosiColors.resolve(context, shadowColor);
    return Container(
      width: width,
      height: height,
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: resolvedColor,
        borderRadius: BorderRadius.circular(radius),
        border: borderWidth > 0
            ? Border.all(color: resolvedBorderColor, width: borderWidth)
            : null,
        boxShadow: shadowOffset > 0
            ? [
                BoxShadow(
                  color: resolvedShadowColor,
                  offset: Offset(shadowOffset, shadowOffset),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

//=======================버튼==============================
enum MosiButtonVariant { filled, outline, ghost }

/// 누르면 그림자 쪽으로 눌려 들어가는 시안 버튼입니다.
class MosiButton extends StatefulWidget {
  const MosiButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = MosiButtonVariant.filled,
    this.background = MosiColors.lime,
    this.foreground = MosiColors.navy,
    this.borderColor = MosiColors.ink,
    this.shadowColor = MosiColors.ink,
    this.height,
    this.fontSize,
    this.radius,
    this.shadowOffset,
    this.borderWidth,
    this.expand = false,
    this.loading = false,
    this.leading,
    this.trailing,
    this.padding,
    this.semanticLabel,
    this.loadingDots = false,
    this.success = false,
    this.successLabel,
    this.busyLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final MosiButtonVariant variant;
  final Color background;
  final Color foreground;
  final Color borderColor;

  /// 그림자 색입니다. 테마가 켜져 있으면 현재 테마의 역할 색으로 해석합니다.
  final Color shadowColor;
  final double? height;
  final double? fontSize;
  final double? radius;
  final double? shadowOffset;
  final double? borderWidth;
  final bool expand;
  final bool loading;
  final Widget? leading;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  /// 로딩 중 원형 표시 대신 버튼 색을 유지한 채 점 세 개를 튀깁니다.
  ///
  /// 로비 시안: 누른 버튼만 진행 중으로 바뀌고 회색으로 꺼지지 않습니다.
  final bool loadingDots;

  /// 방금 끝난 일을 체크 표시로 알립니다(입장 성공·저장 완료). 누를 수 없습니다.
  final bool success;

  /// [success]일 때 체크 옆에 붙는 문구입니다. 없으면 체크만 그립니다.
  final String? successLabel;

  /// [loading] 중에 보여 줄 진행 문구입니다(예: "게임 준비 중").
  ///
  /// 주면 로딩 동안 버튼이 눌린 자리에 머물고 흰 빛이 버튼 위를 지나갑니다.
  /// 버튼 크기와 위치는 그대로입니다.
  final String? busyLabel;

  @override
  State<MosiButton> createState() => _MosiButtonState();
}

class _MosiButtonState extends State<MosiButton> {
  bool get _enabled =>
      widget.onPressed != null && !widget.loading && !widget.success;

  /// 점 로딩·성공 상태는 버튼 색을 그대로 둡니다(꺼진 것처럼 보이지 않게).
  bool get _busy => widget.loading && widget.busyLabel != null;

  bool get _keepsColor =>
      (widget.loading && widget.loadingDots) || widget.success || _busy;

  @override
  Widget build(BuildContext context) => MosiPressable(
    onPressed: _enabled ? widget.onPressed : null,
    semanticLabel: (widget.semanticLabel ?? widget.label).localized,
    haptic: true,
    builder: _buildButton,
  );

  Widget _buildButton(BuildContext context, bool pressed) {
    final ui = MosiUiStyle.of(context);
    final height = (widget.height ?? ui.buttonHeight) * ui.buttonScale;
    final fontSize = (widget.fontSize ?? ui.buttonFontSize) * ui.buttonScale;
    final radius = widget.radius ?? ui.buttonRadius;
    final shadowOffset = widget.shadowOffset ?? ui.buttonShadowDepth;
    final padding =
        widget.padding ??
        EdgeInsets.symmetric(horizontal: ui.buttonHorizontalPadding);
    final resolvedBackground = MosiColors.resolve(context, widget.background);
    final theme = MosiColorTheme.of(context);
    final requestedForeground = MosiColors.resolve(context, widget.foreground);
    final resolvedForeground = widget.variant == MosiButtonVariant.filled
        ? theme.readableOn(resolvedBackground, requestedForeground)
        : requestedForeground;
    final resolvedBorder = MosiColors.resolve(context, widget.borderColor);
    final resolvedShadow = MosiColors.resolve(context, widget.shadowColor);
    final filled = widget.variant == MosiButtonVariant.filled;
    final ghost = widget.variant == MosiButtonVariant.ghost;
    final lit = _enabled || _keepsColor;
    // 2026-11 규칙: 누르는 버튼은 모양과 상관없이 오른쪽 아래 먹색 그림자가 있습니다.
    final shadow = lit ? shadowOffset : 0.0;
    // 진행 문구가 있는 로딩은 손을 뗀 뒤에도 눌린 자리에 머뭅니다.
    final held = pressed || _busy;
    final shift = held ? shadow : 0.0;
    final background = !lit && filled
        ? theme.disabledSurface
        : filled
        ? resolvedBackground
        : Colors.transparent;
    final foreground = lit ? resolvedForeground : theme.disabledText;
    final buttonTextStyle = MosiTypography.of(
      context,
    ).button.copyWith(fontSize: fontSize, color: foreground);
    final borderWidth =
        widget.borderWidth ??
        (filled ? ui.buttonBorderWidth : ui.buttonBorderWidth - 1);

    final content = widget.success
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiDrawnCheck(color: foreground, size: 24),
              if (widget.successLabel != null) ...[
                const SizedBox(width: 6),
                MosiText(
                  widget.successLabel!.localized,
                  maxLines: 1,
                  style: buttonTextStyle,
                ),
              ],
            ],
          )
        : _busy
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              widget.busyLabel!.localized,
              maxLines: 1,
              style: buttonTextStyle,
            ),
          )
        : widget.loading && widget.loadingDots
        ? MosiLoadingDots(color: foreground)
        : widget.loading
        ? MosiLoadingDots(color: foreground)
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.leading != null) ...[
                IconTheme(
                  data: IconThemeData(color: foreground, size: 20),
                  child: widget.leading!,
                ),
                const SizedBox(width: 8),
              ],
              // 버튼 폭이 좁아도(작은 휴대폰·긴 번역) 글자를 자르지 않고 줄입니다.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiText(
                    widget.label.localized,
                    maxLines: 1,
                    style: buttonTextStyle,
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 8),
                IconTheme(
                  data: IconThemeData(color: foreground, size: 20),
                  child: widget.trailing!,
                ),
              ],
            ],
          );

    return Padding(
      // 로딩/비활성 상태에서도 버튼의 전체 크기와 위치는 유지합니다.
      padding: EdgeInsets.only(right: shadowOffset, bottom: shadowOffset),
      child: MosiPressShadow(
        shadowColor: resolvedShadow,
        offset: shadow,
        visible: shadow > 0 && !held,
        borderRadius: BorderRadius.circular(radius),
        child: AnimatedContainer(
          duration: pressed
              ? MosiPressable.pressDuration
              : MosiPressable.releaseDuration,
          curve: MosiPressable.curve,
          transform: Matrix4.translationValues(shift, shift, 0),
          height: height,
          width: widget.expand ? double.infinity : null,
          padding: padding,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(radius),
            border: ghost
                ? null
                : Border.all(
                    color: filled ? resolvedBorder : foreground,
                    width: borderWidth,
                  ),
          ),
          // Container에 alignment를 주면 가로로 가득 늘어나므로 Center의
          // widthFactor로 내용 폭만 차지하게 합니다.
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 진행 중에는 흰 빛이 왼쪽에서 오른쪽으로 계속 지나갑니다.
              if (_busy)
                Positioned.fill(
                  left: -padding.horizontal / 2,
                  right: -padding.horizontal / 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      math.max(0, radius - borderWidth),
                    ),
                    child: const _MosiBusySweep(),
                  ),
                ),
              Center(
                widthFactor: widget.expand ? null : 1,
                child: AnimatedSwitcher(
                  duration: MosiMotion.fade,
                  child: KeyedSubtree(
                    key: ValueKey((widget.loading, widget.success)),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 진행 중인 버튼 위를 지나가는 흰 빛입니다.
class _MosiBusySweep extends StatefulWidget {
  const _MosiBusySweep();

  @override
  State<_MosiBusySweep> createState() => _MosiBusySweepState();
}

class _MosiBusySweepState extends State<_MosiBusySweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final x = -1.6 + 3.2 * t;
        return DecoratedBox(
          key: const Key('mosi-button-busy-sweep'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(x - 0.7, -0.4),
              end: Alignment(x + 0.7, 0.4),
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: 0.5),
                Colors.white.withValues(alpha: 0),
              ],
            ),
          ),
        );
      },
    ),
  );
}

//=======================누름 그림자==============================
/// 누르는 버튼 밑에 깔리는 오른쪽 아래 먹색 그림자입니다(2026-11 규칙).
///
/// 모든 누르는 버튼은 이 그림자를 씁니다. 바탕이 투명한 버튼(테두리형·알약)도
/// 버튼 밖으로 삐져나온 부분만 칠하므로, 그림자가 버튼 안으로 비치지 않습니다.
/// 누르는 동안은 [visible]을 끄고 버튼을 [offset]만큼 그림자 쪽으로 옮깁니다.
class MosiPressShadow extends StatelessWidget {
  const MosiPressShadow({
    super.key,
    required this.child,
    this.offset = 4,
    this.borderRadius = BorderRadius.zero,
    this.circle = false,
    this.visible = true,
    this.shadowColor,
  });

  /// 기존 게임 화면이 참조하는 기본 그림자 색입니다.
  static const Color color = MosiColors.ink;

  final Widget child;
  final double offset;
  final BorderRadius borderRadius;
  final bool circle;
  final bool visible;
  final Color? shadowColor;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: visible && offset > 0
        ? _PressShadowPainter(
            offset: offset,
            borderRadius: borderRadius,
            circle: circle,
            color: MosiColors.resolve(
              context,
              shadowColor ?? MosiPressShadow.color,
            ),
          )
        : null,
    child: child,
  );
}

class _PressShadowPainter extends CustomPainter {
  const _PressShadowPainter({
    required this.offset,
    required this.borderRadius,
    required this.circle,
    required this.color,
  });

  final double offset;
  final BorderRadius borderRadius;
  final bool circle;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = circle
        ? (Path()..addOval(rect))
        : (Path()..addRRect(borderRadius.toRRect(rect)));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        shape.shift(Offset(offset, offset)),
        shape,
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _PressShadowPainter oldDelegate) =>
      oldDelegate.offset != offset ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.circle != circle ||
      oldDelegate.color != color;
}

/// 테두리만 있는 둥근 아이콘 버튼입니다(닫기, 뒤로).
class MosiIconButton extends StatelessWidget {
  const MosiIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color = MosiColors.navy,
    this.background = Colors.transparent,
    this.size = 44,
    this.iconSize = 20,
    this.borderWidth = 2,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = MosiColors.resolve(context, color);
    final resolvedBackground = MosiColors.resolve(context, background);
    return Tooltip(
      message: tooltip,
      child: MosiPressShadow(
        offset: onPressed == null ? 0 : 3,
        circle: true,
        child: Material(
          color: resolvedBackground,
          shape: CircleBorder(
            side: BorderSide(color: resolvedColor, width: borderWidth),
          ),
          clipBehavior: Clip.antiAlias,
          child: MosiPressSink(
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: iconSize, color: resolvedColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//=======================알약(칩)==============================
/// 폭은 부모에 맞춰 줄바꿈하고, 높이가 모자라면 스크롤하거나 자르지 않고
/// 내용 전체를 조금 줄여 한눈에 보이게 합니다.
///
/// 기기 글자 크기를 키웠거나 문구가 긴 언어에서도 고정 높이 칸(상점 계산대,
/// 로비 선반 아래 소개)의 글자와 버튼이 잘리지 않게 할 때 씁니다.
class MosiFitHeight extends StatelessWidget {
  const MosiFitHeight({
    super.key,
    required this.child,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: SizedBox(width: constraints.maxWidth, child: child),
    ),
  );
}

class MosiPill extends StatelessWidget {
  const MosiPill({
    super.key,
    required this.label,
    this.color = MosiColors.navy,
    this.background,
    this.borderColor,
    this.fontSize = 12,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    this.leading,
  });

  final String label;
  final Color color;
  final Color? background;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final resolvedColor = MosiColors.resolve(context, color);
    final resolvedBackground = background == null
        ? null
        : MosiColors.resolve(context, background!);
    final resolvedBorderColor = borderColor == null
        ? null
        : MosiColors.resolve(context, borderColor!);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: resolvedBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: resolvedBorderColor ?? resolvedColor,
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 6)],
          MosiText(
            label.localized,
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              size: fontSize,
              weight: FontWeight.w700,
              color: resolvedColor,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

//=======================캐릭터 얼굴==============================
/// 포커페이스 캐릭터 얼굴입니다. 그림 자체에 원형 배경이 들어 있습니다.
class MosiFace extends StatelessWidget {
  const MosiFace({
    super.key,
    required this.characterId,
    this.size = 40,
    this.ring = false,
  });

  final String? characterId;
  final double size;

  /// 검은 테두리를 한 번 더 두릅니다(목록·카드 안).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final character = roomCharacterById(characterId);
    final image = Image.asset(
      character.assetPathFor(RoomCharacterSkinScope.of(context)),
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticLabel: character.localizedLabel,
      gaplessPlayback: true,
    );
    if (!ring) return image;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: MosiColors.ink, width: 2.5),
      ),
      child: ClipOval(child: image),
    );
  }
}

//=======================로고==============================
/// 네 막대가 모여 ㅁ을 이루는 마크와 도현체 `모시겜` 글자입니다.
///
/// 마크와 글자 모두 [color]를 따르므로 보라 띠 위에서는 흰색, 밝은 면 위에서는
/// 남색처럼 배경에 맞는 한 가지 색만 넘기면 됩니다. 글자 크기는 마크 크기에서
/// 정해집니다(글자 높이 = 마크의 약 93%).
class MosiLogo extends StatelessWidget {
  const MosiLogo({
    super.key,
    this.color = MosiColors.white,
    this.markSize = 34,
    this.showText = true,
  });

  final Color color;
  final double markSize;
  final bool showText;

  // 도현체 '모시겜' 글자 높이(0.757em)와 줄 상자 안 위치(위로 0.0555em 치우침).
  static const _glyphHeightEm = 0.757;
  static const _glyphCenterShiftEm = 0.0555;
  static const _sideBearingEm = 0.04;

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: markSize,
      height: markSize,
      child: CustomPaint(painter: _MosiLogoPainter(color)),
    );
    if (!showText) return mark;
    final fontSize = markSize / 1.08 / _glyphHeightEm;
    return Semantics(
      label: '모시겜',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          SizedBox(width: markSize * 0.24 - fontSize * _sideBearingEm),
          Transform.translate(
            offset: Offset(0, fontSize * _glyphCenterShiftEm),
            child: MosiText(
              '모시겜',
              style: TextStyle(
                fontFamily: 'packages/${MosiFonts.package}/${MosiFonts.logo}',
                fontSize: fontSize,
                color: color,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 84×84 격자 위 네 막대(위·오른쪽·아래·왼쪽)를 바람개비 모양으로 그립니다.
class _MosiLogoPainter extends CustomPainter {
  const _MosiLogoPainter(this.color);

  final Color color;

  static const _bars = <Rect>[
    Rect.fromLTWH(0, 0, 60, 20),
    Rect.fromLTWH(64, 0, 20, 60),
    Rect.fromLTWH(24, 64, 60, 20),
    Rect.fromLTWH(0, 24, 20, 60),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 84;
    final paint = Paint()..color = color;
    for (final bar in _bars) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          (bar.topLeft * s) & (bar.size * s),
          Radius.circular(6 * s),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MosiLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}

//=======================모달 프레임==============================
/// 시안 모달의 흰 판입니다: 3px 검은 테두리 + 12px 남색 오프셋 그림자.
class MosiDialogFrame extends StatelessWidget {
  const MosiDialogFrame({
    super.key,
    required this.child,
    this.width = 460,
    this.padding,
    this.color,
    this.radius,
    this.shadowOffset,
    this.semanticLabel,
  });

  final Widget child;
  final double? width;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final double? radius;
  final double? shadowOffset;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final modal = MosiModalStyle.of(context);
    final palette = MosiColorTheme.of(context);
    final resolvedColor = MosiColors.resolve(context, color ?? palette.surface);
    final resolvedRadius = radius ?? modal.radius;
    final resolvedShadowOffset = shadowOffset ?? modal.shadowOffset;
    return Semantics(
      scopesRoute: true,
      namesRoute: semanticLabel != null,
      label: semanticLabel,
      explicitChildNodes: true,
      child: Padding(
        padding: EdgeInsets.only(
          right: resolvedShadowOffset,
          bottom: resolvedShadowOffset,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: MosiFonts.sans(
              locale: Localizations.maybeLocaleOf(context),
              color: palette.onSurface,
            ),
            child: MosiBox(
              width: width,
              padding: padding ?? modal.contentPadding,
              color: resolvedColor,
              borderColor: palette.border,
              borderWidth: modal.borderWidth,
              radius: resolvedRadius,
              shadowOffset: resolvedShadowOffset,
              shadowColor: palette.border,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// 시안 모달 머리줄: 제목 + 원형 닫기 버튼.
class MosiDialogHeader extends StatelessWidget {
  const MosiDialogHeader({
    super.key,
    required this.title,
    this.onClose,
    this.trailing,
    this.titleSize = 22,
  });

  final String title;
  final VoidCallback? onClose;
  final Widget? trailing;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final typography = MosiTypography.of(context);
    return Row(
      children: [
        Expanded(
          child: MosiText(
            title,
            style: typography.sectionTitle.copyWith(
              fontSize: titleSize,
              color: MosiColorTheme.of(context).onSurface,
              letterSpacing: -0.5,
            ),
          ),
        ),
        if (trailing != null) ...[trailing!, const SizedBox(width: 12)],
        if (onClose != null)
          MosiIconButton(
            icon: Icons.close_rounded,
            tooltip: '닫기'.localized,
            onPressed: onClose,
          ),
      ],
    );
  }
}

/// 시안 모달을 띄웁니다. 뒤는 남색 막으로 덮습니다.
///
/// 누른 버튼 자리([origin])에서 원으로 퍼지고 같은 곳으로 접힙니다. 없으면
/// 화면 가운데에서 퍼집니다(통일안 팝업 규칙).
Future<T?> showMosiDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  Rect? origin,
}) {
  return showMosiRippleDialog<T>(
    context: context,
    origin: origin?.center,
    barrierDismissible: barrierDismissible,
    useRootNavigator: useRootNavigator,
    builder: (context) => SafeArea(
      child: Center(child: Builder(builder: builder)),
    ),
  );
}

//=======================입력칸==============================
/// 시안 입력칸 모양입니다: 2px 남색 테두리, 흰 바탕, 높이 48.
InputDecoration mosiInputDecoration({
  String? hintText,
  Widget? suffix,
  String? errorText,
  bool dense = false,
}) {
  OutlineInputBorder border(Color color, [double width = 2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hintText,
    hintStyle: MosiFonts.sans(size: 16, color: MosiColors.navyDim),
    filled: true,
    fillColor: MosiColors.white,
    isDense: dense,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    suffixIcon: suffix,
    errorText: errorText,
    errorStyle: MosiFonts.sans(
      size: 12,
      weight: FontWeight.w600,
      color: MosiColors.red,
    ),
    border: border(MosiColors.navy),
    enabledBorder: border(MosiColors.navy),
    focusedBorder: border(MosiColors.violet, 3),
    errorBorder: border(MosiColors.red),
    focusedErrorBorder: border(MosiColors.red, 3),
    disabledBorder: border(MosiColors.navyFaint),
  );
}

//=======================점선 테두리==============================
/// 빈 자리·들어오는 중 표시에 쓰는 점선 둥근 테두리입니다.
class MosiDashedBorder extends StatelessWidget {
  const MosiDashedBorder({
    super.key,
    required this.child,
    this.color = MosiColors.navy,
    this.radius = 23,
    this.strokeWidth = 2,
    this.dash = 6,
    this.gap = 4,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(
        color: color,
        radius: radius,
        strokeWidth: strokeWidth,
        dash: dash,
        gap: gap,
      ),
      child: child,
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dash,
    required this.gap,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dash;
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dash != dash ||
      oldDelegate.gap != gap;
}

/// 가로 점선 구분선입니다.
class MosiDashedDivider extends StatelessWidget {
  const MosiDashedDivider({
    super.key,
    this.color = MosiColors.navy,
    this.thickness = 2,
  });

  final Color color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: thickness,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(color: color, thickness: thickness),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({required this.color, required this.thickness});

  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + 6).clamp(0, size.width), y),
        paint,
      );
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.thickness != thickness;
}
