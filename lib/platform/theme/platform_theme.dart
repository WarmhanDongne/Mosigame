import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

//=======================플랫폼 색상 토큰==============================
@immutable
class PlatformColors extends ThemeExtension<PlatformColors> {
  const PlatformColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.primary,
    required this.primarySoft,
    required this.text,
    required this.textMuted,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color primary;
  final Color primarySoft;
  final Color text;
  final Color textMuted;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;

  /// 역할별 전경색은 배경의 명도에서 계산해, 버튼·상태 UI가 같은 대비 규칙을
  /// 공유하도록 합니다. Firestore 팔레트가 바뀌어도 화면 코드가 추측하지 않습니다.
  Color get onPrimary => _readableOn(primary);
  Color get onSurface => _readableOn(surface);
  Color get onDanger => _readableOn(danger);
  Color get disabledText => textMuted.withValues(alpha: .7);
  Color get focus => primary;

  /// 로비의 고정 내비게이션 판입니다. 배경과 같은 계열을 유지하면서
  /// 본문 위에서 한 단계 더 짙게 보이도록 검정 방향으로만 살짝 깊게 합니다.
  Color get navigationSurface => Color.lerp(canvas, Colors.black, .16)!;
  Color get onNavigationSurface => _readableOn(navigationSurface);

  static Color _readableOn(Color background) =>
      background.computeLuminance() > .45 ? Colors.black : Colors.white;

  // 시안(모시겜 선반) 색입니다. 흰 면 + 남색 글자 + 바이올렛 강조.
  static const light = PlatformColors(
    canvas: Color(0xFFF7F4EC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1ECE0),
    border: Color(0x400E0A3D),
    primary: Color(0xFF5A3FF0),
    primarySoft: Color(0xFFEEEAFE),
    text: Color(0xFF0E0A3D),
    textMuted: Color(0xFF55527A),
    success: Color(0xFF2F6B1E),
    successSoft: Color(0xFFE6F3D3),
    warning: Color(0xFF7A6200),
    warningSoft: Color(0xFFFBF5C9),
    danger: Color(0xFFA82E40),
    dangerSoft: Color(0xFFFCE4E7),
  );

  static const dark = PlatformColors(
    canvas: Color(0xFF151514),
    surface: Color(0xFF211F1D),
    surfaceMuted: Color(0xFF2B2926),
    border: Color(0xFF403D38),
    primary: Color(0xFF8C7FFF),
    primarySoft: Color(0xFF302B52),
    text: Color(0xFFF4F1EB),
    textMuted: Color(0xFFB6B0A7),
    success: Color(0xFF70D2A5),
    successSoft: Color(0xFF183C2D),
    warning: Color(0xFFF0C45A),
    warningSoft: Color(0xFF493B19),
    danger: Color(0xFFFF8178),
    dangerSoft: Color(0xFF4B2523),
  );

  @override
  PlatformColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? primary,
    Color? primarySoft,
    Color? text,
    Color? textMuted,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
  }) => PlatformColors(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    border: border ?? this.border,
    primary: primary ?? this.primary,
    primarySoft: primarySoft ?? this.primarySoft,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    success: success ?? this.success,
    successSoft: successSoft ?? this.successSoft,
    warning: warning ?? this.warning,
    warningSoft: warningSoft ?? this.warningSoft,
    danger: danger ?? this.danger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
  );

  @override
  PlatformColors lerp(covariant PlatformColors? other, double t) {
    if (other == null) return this;
    return PlatformColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
    );
  }
}

extension PlatformThemeContext on BuildContext {
  PlatformColors get platformColors =>
      Theme.of(this).extension<PlatformColors>() ?? PlatformColors.light;
}

//=======================플랫폼 ThemeData==============================
class PlatformTheme {
  const PlatformTheme._();

  static ThemeData light({
    Locale? locale,
    SpecialDayThemeData specialDayTheme = SpecialDayThemeData.none,
    MosiUiStyle? uiStyle = MosiUiStyle.standard,
  }) {
    final colors = _applySpecialDayTheme(PlatformColors.light, specialDayTheme);
    return _build(
      Brightness.light,
      colors,
      locale,
      _mosiColorTheme(specialDayTheme, colors),
      uiStyle,
    );
  }

  static ThemeData dark({
    Locale? locale,
    SpecialDayThemeData specialDayTheme = SpecialDayThemeData.none,
    MosiUiStyle? uiStyle = MosiUiStyle.standard,
  }) {
    final colors = _applySpecialDayTheme(PlatformColors.dark, specialDayTheme);
    return _build(
      Brightness.dark,
      colors,
      locale,
      _mosiColorTheme(specialDayTheme, colors),
      uiStyle,
    );
  }

  static PlatformColors _applySpecialDayTheme(
    PlatformColors base,
    SpecialDayThemeData specialDayTheme,
  ) {
    if (!specialDayTheme.enabled) return base;
    if (specialDayTheme.primary != null) {
      final seed = Color(specialDayTheme.primary!);
      final scheme = ColorScheme.fromSeed(
        seedColor: seed,
        brightness: base.canvas.computeLuminance() < .5
            ? Brightness.dark
            : Brightness.light,
      );
      base = base.copyWith(
        primary: seed,
        primarySoft: scheme.primaryContainer,
        canvas: scheme.surface,
        surface: scheme.surfaceContainerLowest,
        surfaceMuted: scheme.surfaceContainerHigh,
        border: scheme.outline,
        text: scheme.onSurface,
        textMuted: scheme.onSurfaceVariant,
      );
    }
    Color? color(int? value) => value == null ? null : Color(value);
    return base.copyWith(
      canvas: color(specialDayTheme.canvas),
      surface: color(specialDayTheme.surface),
      surfaceMuted: color(specialDayTheme.surfaceMuted),
      border: color(specialDayTheme.border),
      primary: color(specialDayTheme.primary),
      primarySoft: color(specialDayTheme.primarySoft),
      text: color(specialDayTheme.text),
      textMuted: color(specialDayTheme.textMuted),
      success: color(specialDayTheme.success),
      successSoft: color(specialDayTheme.successSoft),
      warning: color(specialDayTheme.warning),
      warningSoft: color(specialDayTheme.warningSoft),
      danger: color(specialDayTheme.danger),
      dangerSoft: color(specialDayTheme.dangerSoft),
    );
  }

  static MosiColorTheme _mosiColorTheme(
    SpecialDayThemeData config,
    PlatformColors colors,
  ) {
    if (!config.enabled) return MosiColorTheme.base;
    Color selected(int? override, Color generated, Color original) =>
        override != null
        ? Color(override)
        : config.primary != null
        ? generated
        : original;
    return MosiColorTheme.base.copyWith(
      enabled: true,
      primary: selected(config.primary, colors.primary, MosiColors.violet),
      primarySoft: selected(
        config.primarySoft,
        colors.primarySoft,
        MosiColors.lilac,
      ),
      text: selected(config.text, colors.text, MosiColors.navy),
      textMuted: selected(config.textMuted, colors.textMuted, MosiColors.muted),
      surface: selected(config.surface, colors.surface, MosiColors.white),
      surfaceMuted: selected(
        config.surfaceMuted,
        colors.surfaceMuted,
        MosiColors.cream,
      ),
      surfaceAlt: selected(
        config.surfaceMuted,
        colors.surfaceMuted,
        MosiColors.paper,
      ),
      border: selected(config.border, colors.border, MosiColors.ink),
      success: config.success == null ? null : Color(config.success!),
      warning: config.warning == null ? null : Color(config.warning!),
      danger: config.danger == null ? null : Color(config.danger!),
      scrim: colors.text.withValues(alpha: .62),
      onPrimary: colors.onPrimary,
      onSurface: colors.onSurface,
      onDanger: colors.onDanger,
      disabledSurface: colors.surfaceMuted,
      disabledText: colors.disabledText,
      focus: colors.focus,
    );
  }

  static ThemeData _build(
    Brightness brightness,
    PlatformColors colors,
    Locale? locale,
    MosiColorTheme mosiColorTheme,
    MosiUiStyle? uiStyle,
  ) {
    final scheme = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      primary: colors.primary,
      surface: colors.surface,
      error: colors.danger,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      // 통일안 누름 규칙: 머티리얼 물결 대신 MosiPressSink로 가라앉습니다.
      splashFactory: NoSplash.splashFactory,
      // 시안 본문 글꼴입니다. game_kit에 번들되어 package 경로로 지정합니다.
      fontFamily: MosiFonts.bodyFamily(locale),
      fontFamilyFallback: MosiFonts.fallbacks(locale),
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.canvas,
      extensions: <ThemeExtension<dynamic>>[
        colors,
        mosiColorTheme,
        MosiTypography.fromLocale(locale),
        MosiModalStyle(scrim: colors.text.withValues(alpha: .62)),
        ?uiStyle,
      ],
      textTheme: _scaledTextTheme(brightness, colors, locale),
      dividerColor: colors.border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.text, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.text, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.primary, width: 3),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.danger, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.danger, width: 3),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.text,
        contentTextStyle: MosiFonts.sans(
          size: 14,
          weight: FontWeight.w600,
          color: colors.surface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: colors.border, width: 2),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.border, width: 3),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: colors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: MosiFonts.sans(
          color: colors.text,
          size: 18,
          weight: FontWeight.w700,
        ),
      ),
    );
  }

  // Flutter 기본 TextTheme에는 fontSize가 null인 스타일이 포함될 수 있습니다.
  // TextTheme.apply(fontSizeFactor: ...)는 해당 스타일에서 assertion을 일으키므로,
  // 실제 크기가 있는 스타일만 개별적으로 확대합니다.
  static TextTheme _scaledTextTheme(
    Brightness brightness,
    PlatformColors colors,
    Locale? locale,
  ) {
    final base = ThemeData(
      brightness: brightness,
      fontFamily: MosiFonts.bodyFamily(locale),
      fontFamilyFallback: MosiFonts.fallbacks(locale),
    ).textTheme.apply(bodyColor: colors.text, displayColor: colors.text);

    TextStyle? scale(TextStyle? style) {
      final fontSize = style?.fontSize;
      return fontSize == null
          ? style
          : style!.copyWith(fontSize: fontSize * 1.08);
    }

    return base.copyWith(
      displayLarge: scale(base.displayLarge),
      displayMedium: scale(base.displayMedium),
      displaySmall: scale(base.displaySmall),
      headlineLarge: scale(base.headlineLarge),
      headlineMedium: scale(base.headlineMedium),
      headlineSmall: scale(base.headlineSmall),
      titleLarge: scale(base.titleLarge),
      titleMedium: scale(base.titleMedium),
      titleSmall: scale(base.titleSmall),
      bodyLarge: scale(base.bodyLarge),
      bodyMedium: scale(base.bodyMedium),
      bodySmall: scale(base.bodySmall),
      labelLarge: scale(base.labelLarge),
      labelMedium: scale(base.labelMedium),
      labelSmall: scale(base.labelSmall),
    );
  }
}
