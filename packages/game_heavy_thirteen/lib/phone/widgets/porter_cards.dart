import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 짐꾼 셋의 지금 합과, 내가 놓으면 늘어날 만큼입니다.
class PorterCards extends StatelessWidget {
  const PorterCards({
    super.key,
    required this.view,
    required this.spot,
    required this.adding,
    this.onPick,
  });

  final HeavyView view;

  /// 돌을 놓을 짐꾼입니다.
  final Porter? spot;

  /// 놓으려는 돌의 무게입니다.
  final int? adding;

  /// 무지개 칩으로 짐꾼을 고를 때만 있습니다.
  final ValueChanged<Porter>? onPick;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 126,
    child: Row(
      children: [
        for (final porter in Porter.values) ...[
          if (porter.index > 0) const SizedBox(width: 9),
          Expanded(child: _card(porter)),
        ],
      ],
    ),
  );

  Widget _card(Porter porter) {
    final sum = view.sumOf(porter), count = view.loads[porter.index].length;
    final on = spot == porter, add = on ? adding : null;
    return MosiPressable(
      onPressed: onPick == null ? null : () => onPick!(porter),
      semanticLabel:
          '${HeavyCopy.porter(porter)}, ${HeavyCopy.sum(sum)}, '
          '${HeavyCopy.stones(count)}',
      builder: (_, pressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
        transform: Matrix4.diagonal3Values(
          pressed ? .97 : 1,
          pressed ? .97 : 1,
          1,
        ),
        transformAlignment: Alignment.center,
        decoration: BoxDecoration(
          color: HeavyColors.portersDeep[porter.index],
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: on ? HeavyColors.gold : Colors.transparent,
            width: 3,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CustomPaint(
                  size: const Size(40, 34),
                  painter: PorterIconPainter(porter),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: MosiText(
                      HeavyCopy.porter(porter),
                      maxLines: 1,
                      style: _style(15),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MosiText(
                  '$sum',
                  style: MosiFonts.sans(
                    size: 34,
                    weight: FontWeight.w900,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomRight,
                    child: MosiText(HeavyCopy.stones(count), style: _style(14)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _Gauge(sum: sum, add: add),
          ],
        ),
      ),
    );
  }

  TextStyle _style(double size) =>
      MosiFonts.sans(size: size, weight: FontWeight.w700, color: Colors.white);
}

class _Gauge extends StatelessWidget {
  const _Gauge({required this.sum, required this.add});
  final int sum;
  final int? add;

  @override
  Widget build(BuildContext context) {
    final now = math.min(1.0, sum / HeavyRules.limit);
    final more = math.min(1 - now, (add ?? 0) / HeavyRules.limit);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: ColoredBox(
          color: HeavyColors.shadeDeep,
          child: LayoutBuilder(
            builder: (_, box) => Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: box.maxWidth * now,
                  color: HeavyColors.gauge(sum),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: box.maxWidth * more,
                  color: sum + (add ?? 0) >= HeavyRules.limit
                      ? HeavyColors.hot
                      : Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 게·거북·고래의 흰 그림입니다(40×34 좌표).
class PorterIconPainter extends CustomPainter {
  const PorterIconPainter(this.porter);
  final Porter porter;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 34);
    final fill = Paint()..color = Colors.white;
    Paint line(double width) => Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    void stroke(double width, List<double> points) {
      for (var i = 0; i < points.length; i += 4) {
        canvas.drawLine(
          Offset(points[i], points[i + 1]),
          Offset(points[i + 2], points[i + 3]),
          line(width),
        );
      }
    }

    switch (porter) {
      case Porter.crab:
        canvas
          ..drawOval(const Rect.fromLTRB(8.5, 12.5, 31.5, 29.5), fill)
          ..drawPath(
            Path()
              ..moveTo(5, 11)
              ..cubicTo(1, 9, 1, 3, 5, 2)
              ..lineTo(5, 6)
              ..lineTo(9, 4)
              ..cubicTo(11, 8, 9, 11, 5, 11)
              ..moveTo(35, 11)
              ..cubicTo(39, 9, 39, 3, 35, 2)
              ..lineTo(35, 6)
              ..lineTo(31, 4)
              ..cubicTo(29, 8, 31, 11, 35, 11),
            fill,
          );
        stroke(2.6, const [
          9, 15, 5, 10, 31, 15, 35, 10, //
          9.5, 25, 4, 28, 30.5, 25, 36, 28,
          12, 28.5, 8, 32.5, 28, 28.5, 32, 32.5,
          16, 13.5, 16, 9, 24, 13.5, 24, 9,
        ]);
      case Porter.turtle:
        canvas
          ..drawArc(
            const Rect.fromLTRB(7, 11, 31, 35),
            math.pi,
            math.pi,
            true,
            fill,
          )
          ..drawPath(
            Path()
              ..moveTo(31, 21)
              ..cubicTo(32, 17, 38, 17, 38, 21.5)
              ..cubicTo(38, 24.5, 35, 26, 31, 25)
              ..close(),
            fill,
          );
        stroke(4, const [11, 25, 11, 29, 27, 25, 27, 29, 7, 23, 3, 25]);
      case Porter.whale:
        canvas
          ..drawPath(
            Path()
              ..moveTo(4, 19)
              ..cubicTo(4, 12, 11, 9, 17, 9)
              ..cubicTo(25, 9, 29, 15, 31, 19)
              ..cubicTo(33, 18, 34, 15, 33, 11)
              ..cubicTo(35, 12, 36, 13, 36.5, 15)
              ..cubicTo(37.5, 14, 38.5, 13.5, 39.5, 13.5)
              ..cubicTo(39.5, 21.5, 35.5, 28.5, 24.5, 29.5)
              ..cubicTo(13, 30, 4, 27, 4, 19)
              ..close(),
            fill,
          )
          ..drawPath(
            Path()
              ..moveTo(14, 6)
              ..cubicTo(14, 3, 12, 2, 10, 3)
              ..moveTo(14, 6)
              ..cubicTo(14, 3, 16, 2, 18, 3),
            line(2.2),
          );
    }
  }

  @override
  bool shouldRepaint(PorterIconPainter old) => old.porter != porter;
}
