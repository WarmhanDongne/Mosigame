// [sea_labels.dart] 는 바다 무대 위에 얹는 이름표·합·안내를 그리는 파일이다.
import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 짐꾼 등에 진 돌의 합입니다.
class SeaSum extends StatelessWidget {
  const SeaSum({super.key, required this.sum});
  final int sum;

  @override
  Widget build(BuildContext context) {
    final full = sum >= HeavyRules.limit, near = sum >= 10;
    final color = near && !full ? HeavyColors.ink : Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: full
            ? HeavyColors.hot
            : near
            ? HeavyColors.gold
            : HeavyColors.panel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosiText(
            '$sum',
            style: MosiFonts.sans(
              size: 28,
              weight: FontWeight.w900,
              color: color,
              height: 1,
            ),
          ),
          const SizedBox(width: 5),
          MosiText(
            '/ ${HeavyRules.limit}',
            style: MosiFonts.sans(
              size: 15,
              weight: FontWeight.w700,
              color: color,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// 이름과 벌점, 놓는 순서입니다. 차례면 금색이 됩니다.
class SeaNameTag extends StatelessWidget {
  const SeaNameTag({
    super.key,
    required this.name,
    required this.penalty,
    required this.order,
    required this.on,
    required this.placed,
    required this.passed,
    required this.left,
    required this.sinking,
  });

  final String name;
  final int penalty;

  /// 놓는 순서(1부터)입니다. 아직이면 0입니다.
  final int order;
  final bool on;
  final bool placed;
  final bool passed;

  /// 게임에서 나갔는지입니다.
  final bool left;
  final bool sinking;

  @override
  Widget build(BuildContext context) {
    final pebble = penalty > 0 ? Colors.white : HeavyColors.ink;
    return AnimatedScale(
      scale: sinking ? 1.12 : 1,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      child: AnimatedOpacity(
        opacity: left
            ? .45
            : placed && !on
            ? .72
            : 1,
        duration: const Duration(milliseconds: 250),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 38,
          constraints: const BoxConstraints(maxWidth: 230),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: on ? HeavyColors.gold : HeavyColors.cream,
            borderRadius: BorderRadius.circular(19),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (order > 0 && !placed)
                _Pill(
                  color: HeavyColors.ink,
                  child: MosiText(
                    passed ? HeavyCopy.pass : '$order',
                    style: MosiFonts.sans(
                      size: 15,
                      weight: FontWeight.w900,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    order > 0 && !placed ? 8 : 9,
                    0,
                    8,
                    0,
                  ),
                  child: MosiText(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MosiFonts.sans(
                      size: 18,
                      weight: FontWeight.w900,
                      color: HeavyColors.ink,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
              _Pill(
                color: penalty > 0
                    ? HeavyColors.red
                    : HeavyColors.ink.withValues(alpha: .14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomPaint(
                      size: const Size.square(15),
                      painter: _PebblePainter(pebble),
                    ),
                    const SizedBox(width: 4),
                    MosiText(
                      '$penalty',
                      style: MosiFonts.sans(
                        size: 16,
                        weight: FontWeight.w900,
                        color: pebble,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    constraints: const BoxConstraints(minWidth: 28),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Center(widthFactor: 1, child: child),
  );
}

/// 벌점 돌입니다(60×60 좌표).
class _PebblePainter extends CustomPainter {
  const _PebblePainter(this.color);
  final Color color;

  static final _shape = Path()
    ..addPolygon(const [
      Offset(8, 40),
      Offset(4, 26),
      Offset(14, 10),
      Offset(32, 5),
      Offset(50, 13),
      Offset(57, 30),
      Offset(50, 48),
      Offset(32, 56),
      Offset(15, 52),
    ], true);

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.width / 60)
    ..drawPath(_shape, Paint()..color = color);

  @override
  bool shouldRepaint(_PebblePainter old) => old.color != color;
}

/// 라운드·차례·침몰을 알리는 큰 글자입니다.
class SeaBanner extends StatelessWidget {
  const SeaBanner({
    super.key,
    required this.text,
    required this.alarm,
    required this.unit,
  });

  final String text;
  final bool alarm;
  final double unit;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      constraints: BoxConstraints(maxWidth: 420 * unit),
      padding: EdgeInsets.symmetric(horizontal: 26 * unit, vertical: 9 * unit),
      decoration: BoxDecoration(
        color: alarm ? HeavyColors.red : HeavyColors.panel,
        borderRadius: BorderRadius.circular(18 * unit),
        boxShadow: [
          BoxShadow(
            color: const Color(0x4D000000),
            offset: Offset(0, 10 * unit),
            blurRadius: 26 * unit,
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: MosiText(
          text,
          maxLines: 1,
          style: MosiFonts.sans(
            size: 28 * unit,
            weight: FontWeight.w900,
            color: alarm ? Colors.white : HeavyColors.cream,
            height: 1.2,
          ),
        ),
      ),
    ),
  );
}

class SeaSkip extends StatelessWidget {
  const SeaSkip({super.key, required this.unit, required this.onPressed});
  final double unit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MosiPressable(
    onPressed: onPressed,
    semanticLabel: HeavyCopy.skip,
    builder: (_, pressed) => Opacity(
      opacity: pressed ? .7 : 1,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: HeavyColors.panel.withValues(alpha: .6),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(
          widthFactor: 1,
          child: MosiText(
            HeavyCopy.skip,
            style: MosiFonts.sans(
              size: 16,
              weight: FontWeight.w700,
              color: HeavyColors.cream,
            ),
          ),
        ),
      ),
    ),
  );
}
