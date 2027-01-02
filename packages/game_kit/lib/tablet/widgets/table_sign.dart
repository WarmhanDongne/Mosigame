import 'package:flutter/material.dart';

/// [at]을 가운데로 두고 [angle]만큼 돌려 놓습니다. [nudge]는 제 크기의 몇 배만큼
/// 비켜 놓을지입니다.
class TableSign extends StatelessWidget {
  const TableSign({
    super.key,
    required this.at,
    required this.angle,
    required this.scale,
    required this.child,
    this.nudge = Offset.zero,
  });

  final Offset at;
  final double angle;
  final double scale;
  final Offset nudge;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: at.dx,
    top: at.dy,
    child: FractionalTranslation(
      translation: const Offset(-.5, -.5),
      child: IgnorePointer(
        child: Transform.rotate(
          angle: angle,
          child: Transform.scale(
            scale: scale,
            child: FractionalTranslation(translation: nudge, child: child),
          ),
        ),
      ),
    ),
  );
}
