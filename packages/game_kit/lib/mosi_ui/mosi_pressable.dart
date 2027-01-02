import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_ui_style.dart';
import 'package:flutter/services.dart';

/// 공용 입력·접근성·눌림 상태. 게임 아트는 builder로 그대로 재사용합니다.
class MosiPressable extends StatefulWidget {
  const MosiPressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.semanticLabel,
    this.haptic = false,
    this.autofocus = false,
    this.focusNode,
  });
  static const pressDuration = MosiMotion.press;
  static const releaseDuration = MosiMotion.release;
  static const curve = MosiMotion.curve;
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, bool pressed) builder;
  final String? semanticLabel;
  final bool haptic;

  /// 리모컨으로 이 화면에 오면 처음에 골라 둘지입니다.
  final bool autofocus;

  /// 이 버튼으로 리모컨을 직접 옮길 때만 넘깁니다.
  final FocusNode? focusNode;
  @override
  State<MosiPressable> createState() => _MosiPressableState();
}

class _MosiPressableState extends State<MosiPressable> {
  bool _pressed = false;
  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  void _activate() {
    if (widget.onPressed == null) return;
    if (widget.haptic) HapticFeedback.selectionClick();
    final sound = MosiTapSound.of(context);
    if (sound != null) SoundEffects.play(context, sound);
    widget.onPressed!();
  }

  @override
  void didUpdateWidget(MosiPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: enabled ? _activate : null,
      child: MosiFocusable(
        onPressed: enabled ? _activate : null,
        autofocus: widget.autofocus,
        focusNode: widget.focusNode,
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _activate : null,
            onTapDown: enabled ? (_) => _set(true) : null,
            onTapUp: enabled ? (_) => _set(false) : null,
            onTapCancel: enabled ? () => _set(false) : null,
            child: widget.builder(context, enabled && _pressed),
          ),
        ),
      ),
    );
  }
}

/// 고정 크기/색상/모서리/그림자와 내용만 전달하는 공용 게임 버튼입니다.
class MosiSurfaceButton extends StatelessWidget {
  const MosiSurfaceButton({
    super.key,
    required this.child,
    required this.onPressed,
    required this.background,
    required this.borderColor,
    required this.shadowColor,
    this.width,
    this.height,
    this.radius,
    this.borderWidth,
    this.shadowDepth,
    this.shadowStraightDown = false,
    this.held = false,
    this.semanticLabel,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final Color background, borderColor, shadowColor;

  /// true면 그림자가 오른쪽 아래 대각선이 아니라 바로 아래로만 떨어집니다.
  final bool shadowStraightDown;

  /// true면 눌러 들어간 모양으로 머뭅니다. 메뉴를 펼쳐 둔 버튼에 씁니다.
  final bool held;
  final double? width;
  final double? height, radius, borderWidth, shadowDepth;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) {
    final ui = MosiUiStyle.of(context);
    final resolvedHeight = height ?? ui.buttonHeight;
    final resolvedRadius = radius ?? ui.buttonRadius;
    final resolvedBorderWidth = borderWidth ?? ui.buttonBorderWidth;
    final resolvedShadowDepth = shadowDepth ?? ui.buttonShadowDepth;
    return MosiPressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      builder: (context, pressed) {
        final enabled = onPressed != null;
        final depth = enabled
            ? (pressed || held ? 1.0 : resolvedShadowDepth)
            : 0.0;
        final side = shadowStraightDown ? 0.0 : 1.0;
        return AnimatedOpacity(
          opacity: enabled ? 1 : .45,
          duration: MosiPressable.releaseDuration,
          child: SizedBox(
            width: width,
            height: resolvedHeight + resolvedShadowDepth,
            child: AnimatedPadding(
              duration: pressed
                  ? MosiPressable.pressDuration
                  : MosiPressable.releaseDuration,
              curve: MosiPressable.curve,
              padding: EdgeInsets.only(
                left: (resolvedShadowDepth - depth) * side,
                top: resolvedShadowDepth - depth,
                right: depth * side,
                bottom: depth,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(resolvedRadius),
                  border: Border.all(
                    color: borderColor,
                    width: resolvedBorderWidth,
                  ),
                  boxShadow: [
                    if (depth > 0)
                      BoxShadow(
                        color: shadowColor,
                        offset: Offset(depth * side, depth),
                      ),
                  ],
                ),
                child: Center(child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}
