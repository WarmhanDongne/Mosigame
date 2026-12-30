import 'package:game_kit/mosi_ui/mosi_pressable.dart';
// [pressable_button.dart] 라이어스 포커 자산에
// 눌림 표현·입력 차단·접근성을 추가하는 공용 이미지 버튼 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_liars_poker/game_assets.dart';
import 'package:game_kit/core/theme/game_shadow_colors.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

/// Liar's Poker에서 사용하는 이미지 버튼의 공통 눌림 동작입니다.
///
/// 버튼 크기는 유지하고, 그림자가 짧아지면서 버튼 면만 아래로 움직입니다.
class LiarsPokerPressableAssetButton extends StatefulWidget {
  const LiarsPokerPressableAssetButton({
    super.key,
    required this.asset,
    required this.width,
    required this.onPressed,
    this.height,
    this.enabled = true,
    this.semanticsLabel,
  });

  final GameImage asset;
  final double width;
  final double? height;
  final bool enabled;
  final String? semanticsLabel;
  final VoidCallback onPressed;

  @override
  State<LiarsPokerPressableAssetButton> createState() =>
      _LiarsPokerPressableAssetButtonState();
}

/// 금속 아트와 버튼 윗면/글자 색상을 분리한 불변 팔레트입니다.
class LiarsArcadePalette {
  const LiarsArcadePalette({
    this.face = const [Color(0xFFFFFFFF), Color(0xFFF7F7F7), Color(0xFFD4D5D6)],
    this.pressedFace = const [
      Color(0xFFFFFFFF),
      Color(0xFFFDFDFD),
      Color(0xFFE7E7E7),
    ],
    this.side = const [Color(0xFFF9F9F9), Color(0xFFAEB1B4)],
    this.label = const Color(0xFF111111),
  });
  final List<Color> face, pressedFace, side;
  final Color label;
  factory LiarsArcadePalette.fromTheme(MosiColorTheme theme) {
    if (!theme.enabled) return const LiarsArcadePalette();
    return LiarsArcadePalette(
      face: [theme.surface, theme.surface, theme.surfaceMuted],
      pressedFace: [theme.surface, theme.surface, theme.surfaceMuted],
      side: [theme.surfaceMuted, theme.border],
      label: theme.text,
    );
  }
}

/// PNG 대신 Flutter 레이어로 표현한 입체 아케이드 버튼입니다.
///
/// 외곽 크기는 고정하고 윗면만 실제 스위치처럼 아래로 이동시켜 터치 중
/// 버튼이 축소되지 않고 베이스 안으로 눌리는 느낌을 만듭니다.
class LiarsPokerArcadeButtonSurface extends StatelessWidget {
  const LiarsPokerArcadeButtonSurface({
    super.key,
    required this.label,
    required this.width,
    required this.height,
    required this.pressed,
    this.enabled = true,
    this.labelLetterSpacing,
    this.palette,
  });

  final LiarsArcadePalette? palette;
  final String label;
  final double width;
  final double height;
  final bool pressed;
  final bool enabled;

  /// 글자 사이 간격입니다. 비우면 게임 화면과 같은 값(Liar -2)을 씁니다.
  /// 작게 그리는 룰북에서는 글자가 붙어 보여 넓혀 씁니다.
  final double? labelLetterSpacing;

  @override
  Widget build(BuildContext context) {
    final colors =
        palette ?? LiarsArcadePalette.fromTheme(MosiColorTheme.of(context));
    final diameter = width < height ? width : height;
    final baseSize = diameter * 0.82;
    final capSize = diameter * 0.72;
    final travel = diameter * 0.045;
    final capTop = pressed ? diameter * 0.125 + travel : diameter * 0.08;

    final surface = SizedBox(
      width: width,
      height: height,
      child: Center(
        child: SizedBox.square(
          dimension: diameter,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // ---------------------------------------------------------------------------
              // 바닥 그림자
              // ---------------------------------------------------------------------------
              // 누르는 버튼 규칙: 베이스 오른쪽 아래에 먹색 원 그림자를 깝니다.
              if (enabled)
                Positioned(
                  top: diameter * 0.13 + diameter * 0.04,
                  left: (diameter - baseSize) / 2 + diameter * 0.04,
                  child: Container(
                    width: baseSize,
                    height: baseSize,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: MosiPressShadow.color,
                    ),
                  ),
                ),
              // ---------------------------------------------------------------------------
              // 금속 베이스
              // ---------------------------------------------------------------------------
              Positioned(
                top: diameter * 0.13,
                child: Container(
                  width: baseSize,
                  height: baseSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFBFC3C6),
                        Color(0xFFF8F8F8),
                        Color(0xFF8E9397),
                      ],
                      stops: [0, 0.32, 0.64, 1],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: GameShadowColors.strong,
                        blurRadius: 5,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(diameter * 0.035),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFD6D8DA),
                      ),
                    ),
                  ),
                ),
              ),
              // ---------------------------------------------------------------------------
              // 버튼 측면
              // ---------------------------------------------------------------------------
              AnimatedPositioned(
                duration: pressed
                    ? MosiPressable.pressDuration
                    : MosiPressable.releaseDuration,
                curve: MosiPressable.curve,
                top: capTop + diameter * 0.045,
                child: Container(
                  width: capSize,
                  height: capSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: colors.side,
                    ),
                  ),
                ),
              ),
              // ---------------------------------------------------------------------------
              // 버튼 윗면
              // ---------------------------------------------------------------------------
              AnimatedPositioned(
                duration: pressed
                    ? MosiPressable.pressDuration
                    : MosiPressable.releaseDuration,
                curve: MosiPressable.curve,
                top: capTop,
                child: AnimatedContainer(
                  duration: pressed
                      ? MosiPressable.pressDuration
                      : MosiPressable.releaseDuration,
                  width: capSize,
                  height: capSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.22, -0.32),
                      radius: pressed ? 0.94 : 0.86,
                      colors: pressed ? colors.pressedFace : colors.face,
                      stops: const [0, 0.72, 1],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: pressed
                            ? const Color(0xBFFFFFFF)
                            : const Color(0x44000000),
                        blurRadius: pressed ? 14 : 6,
                        spreadRadius: pressed ? 2 : 0,
                        offset: Offset(0, pressed ? 0 : 4),
                      ),
                      const BoxShadow(
                        color: Color(0x99FFFFFF),
                        blurRadius: 5,
                        offset: Offset(-3, -4),
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: diameter * 0.1),
                      child: MosiText(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          color: colors.label,
                          fontFamily: label == 'Liar' ? 'Georgia' : null,
                          fontFamilyFallback: const [
                            'Times New Roman',
                            'serif',
                          ],
                          fontSize: diameter * (label == 'Liar' ? 0.25 : 0.2),
                          fontWeight: FontWeight.w900,
                          letterSpacing:
                              labelLetterSpacing ?? (label == 'Liar' ? -2 : -1),
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // ---------------------------------------------------------------------------
              // 유광 반사
              // ---------------------------------------------------------------------------
              AnimatedPositioned(
                duration: pressed
                    ? MosiPressable.pressDuration
                    : MosiPressable.releaseDuration,
                top: capTop + diameter * 0.055,
                left: diameter * 0.28,
                child: IgnorePointer(
                  child: Container(
                    width: diameter * 0.31,
                    height: diameter * 0.095,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(diameter),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: pressed ? 0.35 : 0.7),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (enabled) return surface;
    return ColorFiltered(
      key: const ValueKey('liars-poker-action-disabled'),
      colorFilter: const ColorFilter.matrix(<double>[
        0.16,
        0.16,
        0.16,
        0,
        0,
        0.16,
        0.16,
        0.16,
        0,
        0,
        0.16,
        0.16,
        0.16,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: surface,
    );
  }
}

class _LiarsPokerPressableAssetButtonState
    extends State<LiarsPokerPressableAssetButton> {
  @override
  Widget build(BuildContext context) => MosiPressable(
    onPressed: widget.enabled ? widget.onPressed : null,
    semanticLabel: widget.semanticsLabel,
    builder: (context, pressed) => AnimatedOpacity(
      opacity: widget.enabled ? 1 : .5,
      duration: MosiPressable.releaseDuration,
      child: LiarsPokerButtonSurface(
        asset: widget.asset,
        width: widget.width,
        height: widget.height,
        pressed: pressed,
      ),
    ),
  );
}

/// 결과·FOLD처럼 기존 이미지 버튼에 사용하는 공통 눌림 표면입니다.
class LiarsPokerButtonSurface extends StatelessWidget {
  const LiarsPokerButtonSurface({
    super.key,
    required this.asset,
    required this.width,
    required this.pressed,
    this.height,
  });

  final GameImage asset;
  final double width;
  final double? height;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final resolvedHeight = height ?? width;

    return SizedBox(
      width: width,
      height: resolvedHeight,
      child: _buildButtonSurface(resolvedHeight),
    );
  }

  Widget _assetImage(GameImage image) {
    return image.image(
      width: width,
      height: height ?? width,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }

  Widget _buildButtonSurface(double resolvedHeight) {
    Widget image() => _assetImage(asset);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // ---------------------------------------------------------------------------
        // 버튼 그림자
        // ---------------------------------------------------------------------------
        // 누르는 버튼 규칙: 그림 모양 그대로 먹색 그림자를 오른쪽 아래에 깝니다.
        if (!pressed)
          Transform.translate(
            offset: Offset(width * 0.022, width * 0.022),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(
                MosiPressShadow.color,
                BlendMode.srcIn,
              ),
              child: image(),
            ),
          ),
        AnimatedSlide(
          offset: pressed ? const Offset(0, 0.045) : Offset.zero,
          duration: pressed
              ? MosiPressable.pressDuration
              : MosiPressable.releaseDuration,
          curve: MosiPressable.curve,
          child: image(),
        ),
      ],
    );
  }
}
