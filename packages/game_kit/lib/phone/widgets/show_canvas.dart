import 'dart:math' as math;

import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:flutter/material.dart';

/// 휴대폰 시안(390 폭)을 화면 크기에 맞춰 그대로 키우거나 줄여 보여 줍니다.
///
/// 폭은 늘 390으로 놓고 그리며, 화면이 낮아 [minHeight]가 들어가지 않으면 전체를 줄입니다.
/// 남는 높이는 [builder]가 받는 크기에 담겨 가운데를 넓히는 데 씁니다.
class ShowPhoneCanvas extends StatelessWidget {
  const ShowPhoneCanvas({
    super.key,
    required this.builder,
    this.minHeight = 760,
  });

  static const width = 390.0;

  final double minHeight;
  final Widget Function(BuildContext context, Size size) builder;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, box) {
        final scale = math.min(box.maxWidth / width, box.maxHeight / minHeight);
        final size = Size(width, box.maxHeight / scale);
        return Center(
          child: SizedBox(
            width: width * scale,
            height: box.maxHeight,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox.fromSize(
                size: size,
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: MosiTypography.maxTextScale,
                  child: Builder(builder: (context) => builder(context, size)),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// 아래에서 올라오며 나타납니다. [slam]이면 크게 떨어집니다.
class ShowPhoneAppear extends StatelessWidget {
  const ShowPhoneAppear({super.key, required this.child, this.slam = false});
  final bool slam;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 380),
    curve: Curves.easeOut,
    builder: (_, t, child) => Opacity(
      opacity: t,
      child: slam
          ? Transform.scale(
              scale: 1.9 - .9 * Curves.easeOutBack.transform(t),
              child: child,
            )
          : Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
    ),
    child: child,
  );
}
