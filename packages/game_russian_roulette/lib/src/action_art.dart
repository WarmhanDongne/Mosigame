// [action_art.dart] 는 러시안 룰렛의 세 행동 그림을 그리는 파일이다.
//
// - [Package] : 러시안 룰렛
// - [Widget] : 태블릿 바닥과 휴대폰 버튼이 같이 쓰는 돌리기·방패·안 하기 아이콘
import 'package:flutter/material.dart';
import 'package:game_russian_roulette/src/view.dart';

/// 가운데를 (0, 0)으로 하고 한 변이 [size]인 행동 아이콘을 그립니다.
void paintRouletteAction(
  Canvas canvas,
  RouletteAction action,
  double size,
  Color color,
) {
  const box = 36.0;
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final path = switch (action) {
    RouletteAction.spin =>
      Path()
        ..moveTo(27.5, 13)
        ..arcToPoint(
          const Offset(29, 20.5),
          radius: const Radius.circular(12.5),
          largeArc: true,
          clockwise: false,
        )
        ..moveTo(29, 6.5)
        ..lineTo(29, 13.5)
        ..lineTo(22, 13.5),
    RouletteAction.shield =>
      Path()
        ..moveTo(18, 4.5)
        ..lineTo(30, 8.5)
        ..lineTo(30, 17)
        ..cubicTo(30, 24.5, 25, 29.5, 18, 32)
        ..cubicTo(11, 29.5, 6, 24.5, 6, 17)
        ..lineTo(6, 8.5)
        ..close(),
    RouletteAction.none =>
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(18, 18), radius: 12.5))
        ..moveTo(11.5, 18)
        ..lineTo(24.5, 18),
  };
  canvas
    ..save()
    ..scale(size / box)
    ..translate(-box / 2, -box / 2)
    ..drawPath(path, paint)
    ..restore();
}

class RouletteActionIcon extends StatelessWidget {
  const RouletteActionIcon({
    super.key,
    required this.action,
    required this.size,
    required this.color,
  });

  final RouletteAction action;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ActionPainter(action, color),
  );
}

class _ActionPainter extends CustomPainter {
  const _ActionPainter(this.action, this.color);
  final RouletteAction action;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    paintRouletteAction(canvas, action, size.shortestSide, color);
  }

  @override
  bool shouldRepaint(_ActionPainter old) =>
      old.action != action || old.color != color;
}
