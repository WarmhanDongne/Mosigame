import 'package:flutter/material.dart';

/// 플랫폼에서 주입하는 공용 버튼/패널 치수. 게임은 주입하지 않아 기본값을 유지합니다.
@immutable
class MosiUiStyle extends ThemeExtension<MosiUiStyle> {
  static const defaultButtonHeight = 52.0;
  const MosiUiStyle({
    this.buttonHeight = defaultButtonHeight,
    this.buttonFontSize = 16,
    this.buttonRadius = 8,
    this.buttonShadowDepth = 4,
    this.buttonBorderWidth = 3,
    this.buttonHorizontalPadding = 22,
    this.buttonScale = 1,
    this.panelShadowDepth = 6,
  });

  /// 리모컨으로 고른 자리의 테두리입니다. 자리보다 [focusGap]만큼 바깥에 그립니다.
  static const focusGap = 5.0;
  static const focusWidth = 4.0;
  static const focusRadius = 20.0;

  static const standard = MosiUiStyle();
  static MosiUiStyle of(BuildContext context) =>
      Theme.of(context).extension<MosiUiStyle>() ?? standard;
  final double buttonHeight, buttonFontSize, buttonRadius, buttonShadowDepth;
  final double buttonBorderWidth, buttonHorizontalPadding, buttonScale;
  final double panelShadowDepth;
  @override
  MosiUiStyle copyWith({
    double? buttonHeight,
    double? buttonFontSize,
    double? buttonRadius,
    double? buttonShadowDepth,
    double? buttonBorderWidth,
    double? buttonHorizontalPadding,
    double? buttonScale,
    double? panelShadowDepth,
  }) => MosiUiStyle(
    buttonHeight: buttonHeight ?? this.buttonHeight,
    buttonFontSize: buttonFontSize ?? this.buttonFontSize,
    buttonRadius: buttonRadius ?? this.buttonRadius,
    buttonShadowDepth: buttonShadowDepth ?? this.buttonShadowDepth,
    buttonBorderWidth: buttonBorderWidth ?? this.buttonBorderWidth,
    buttonHorizontalPadding:
        buttonHorizontalPadding ?? this.buttonHorizontalPadding,
    buttonScale: buttonScale ?? this.buttonScale,
    panelShadowDepth: panelShadowDepth ?? this.panelShadowDepth,
  );
  @override
  MosiUiStyle lerp(covariant MosiUiStyle? other, double t) {
    if (other == null) return this;
    double mix(double a, double b) => a + (b - a) * t;
    return MosiUiStyle(
      buttonHeight: mix(buttonHeight, other.buttonHeight),
      buttonFontSize: mix(buttonFontSize, other.buttonFontSize),
      buttonRadius: mix(buttonRadius, other.buttonRadius),
      buttonShadowDepth: mix(buttonShadowDepth, other.buttonShadowDepth),
      buttonBorderWidth: mix(buttonBorderWidth, other.buttonBorderWidth),
      buttonHorizontalPadding: mix(
        buttonHorizontalPadding,
        other.buttonHorizontalPadding,
      ),
      buttonScale: mix(buttonScale, other.buttonScale),
      panelShadowDepth: mix(panelShadowDepth, other.panelShadowDepth),
    );
  }
}

/// 공용 모달의 구조 토큰입니다.
///
/// 게임별 모달은 각자의 아트와 배치를 유지하지만, 기본 판의 둥글기·테두리·
/// 그림자·스크림은 이 토큰을 통해 같은 역할을 공유합니다.
@immutable
class MosiModalStyle extends ThemeExtension<MosiModalStyle> {
  const MosiModalStyle({
    this.radius = 12,
    this.borderWidth = 3,
    this.shadowOffset = 12,
    this.scrim = const Color(0x9E0E0A3D),
    this.contentPadding = const EdgeInsets.all(28),
  });

  final double radius;
  final double borderWidth;
  final double shadowOffset;
  final Color scrim;
  final EdgeInsetsGeometry contentPadding;

  static const standard = MosiModalStyle();

  static MosiModalStyle of(BuildContext context) =>
      Theme.of(context).extension<MosiModalStyle>() ?? standard;

  @override
  MosiModalStyle copyWith({
    double? radius,
    double? borderWidth,
    double? shadowOffset,
    Color? scrim,
    EdgeInsetsGeometry? contentPadding,
  }) => MosiModalStyle(
    radius: radius ?? this.radius,
    borderWidth: borderWidth ?? this.borderWidth,
    shadowOffset: shadowOffset ?? this.shadowOffset,
    scrim: scrim ?? this.scrim,
    contentPadding: contentPadding ?? this.contentPadding,
  );

  @override
  MosiModalStyle lerp(covariant MosiModalStyle? other, double t) {
    if (other == null) return this;
    return MosiModalStyle(
      radius: radius + (other.radius - radius) * t,
      borderWidth: borderWidth + (other.borderWidth - borderWidth) * t,
      shadowOffset: shadowOffset + (other.shadowOffset - shadowOffset) * t,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      contentPadding: EdgeInsetsGeometry.lerp(
        contentPadding,
        other.contentPadding,
        t,
      )!,
    );
  }
}
