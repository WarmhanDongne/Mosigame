import 'package:flutter/material.dart';

/// [at]을 가운데로 두고 [angle]만큼 돌려 놓습니다.
class TableSign extends StatelessWidget {
  const TableSign({
    super.key,
    required this.at,
    required this.angle,
    required this.scale,
    required this.child,
  });

  final Offset at;
  final double angle;
  final double scale;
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
          child: Transform.scale(scale: scale, child: child),
        ),
      ),
    ),
  );
}
