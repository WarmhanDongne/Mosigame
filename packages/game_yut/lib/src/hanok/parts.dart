import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/timing.dart';
import 'package:game_yut/src/view.dart';

/// 눌리면 아래로 가라앉는 주 버튼입니다.
class HanokButton extends StatelessWidget {
  const HanokButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = true,
    this.raised = false,
    this.height = 60,
    this.fontSize = 22,
    this.busy = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  /// 보조 버튼도 종이색으로 도드라지게 합니다.
  final bool raised;
  final double height;
  final double fontSize;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return MosiPressable(
      onPressed: enabled ? onPressed : null,
      semanticLabel: label,
      haptic: true,
      builder: (context, pressed) => AnimatedContainer(
        duration: pressed
            ? MosiPressable.pressDuration
            : MosiPressable.releaseDuration,
        curve: MosiPressable.curve,
        height: height,
        alignment: Alignment.center,
        transform: Matrix4.translationValues(
          0,
          pressed && (primary || raised) ? HanokShape.buttonDepth : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: primary && (enabled || busy)
              ? HanokColors.button
              : raised
              ? HanokColors.paper
              : HanokColors.pale,
          borderRadius: HanokShape.button,
          boxShadow: [
            if ((primary || raised) && enabled && !pressed)
              BoxShadow(
                color: primary
                    ? HanokColors.buttonShade
                    : YutLookScope.of(context).paperShade,
                offset: const Offset(0, HanokShape.buttonDepth),
              ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: MosiText(
              label,
              maxLines: 1,
              softWrap: false,
              style: HanokText.body(
                fontSize,
                height: 1,
                color: primary && (enabled || busy)
                    ? Colors.white
                    : enabled
                    ? HanokColors.ink
                    : HanokColors.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 알약 모양 짧은 안내입니다.
class HanokPill extends StatelessWidget {
  const HanokPill(
    this.text, {
    super.key,
    this.color = HanokColors.ink,
    this.background = HanokColors.cream,
    this.fontSize = 17,
    this.brush = false,
  });
  final String text;
  final Color color;
  final Color background;
  final double fontSize;
  final bool brush;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MosiMotion.state,
    height: fontSize * 2,
    padding: EdgeInsets.symmetric(horizontal: fontSize * .8),
    decoration: BoxDecoration(color: background, borderRadius: HanokShape.pill),
    child: Center(
      widthFactor: 1,
      child: MosiText(
        text,
        maxLines: 1,
        softWrap: false,
        style: brush
            ? HanokText.brush(fontSize * 1.2, color: color, height: 1)
            : HanokText.body(fontSize, color: color, height: 1),
      ),
    ),
  );
}

/// 크림색 테를 두른 프로필입니다. 제한 시간이 있으면 테가 줄어듭니다.
class HanokFace extends StatefulWidget {
  const HanokFace({
    super.key,
    required this.characterId,
    required this.size,
    this.ring = HanokColors.cream,
    this.deadlineAt = 0,
    this.dim = false,
  });
  final String? characterId;
  final double size;
  final Color ring;
  final int deadlineAt;
  final bool dim;

  @override
  State<HanokFace> createState() => _HanokFaceState();
}

class _HanokFaceState extends State<HanokFace> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(HanokFace old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.deadlineAt <= 0) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => setState(() {}),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.deadlineAt - ServerClock.nowMillis();
    final share = (left / YutTiming.turn.inMilliseconds).clamp(0.0, 1.0);
    return AnimatedContainer(
      duration: MosiMotion.state,
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.ring,
        boxShadow: HanokShape.chipShadow,
      ),
      foregroundDecoration: widget.dim
          ? BoxDecoration(
              shape: BoxShape.circle,
              color: HanokColors.ink.withValues(alpha: .5),
            )
          : null,
      child: CustomPaint(
        foregroundPainter: widget.deadlineAt > 0
            ? _RingPainter(
                share,
                left < 10000 ? HanokColors.warning : HanokColors.gold,
              )
            : null,
        child: Padding(
          padding: EdgeInsets.all(widget.size * .075),
          child: ClipOval(
            child: MosiFace(
              characterId: widget.characterId,
              size: widget.size * .85,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.share, this.color);
  final double share;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * .075;
    canvas.drawArc(
      (Offset.zero & size).deflate(width / 2),
      -math.pi / 2,
      math.pi * 2 * share,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.share != share || old.color != color;
}

/// 흔들기 시작한 때부터 5·4·3·2·1을 세고, 5초가 지나면 낙을 조심하라고 알립니다.
class HanokShakeCount extends StatefulWidget {
  const HanokShakeCount({
    super.key,
    required this.startedAt,
    required this.builder,
  });

  /// 흔들기 시작한 서버 시각입니다.
  final int startedAt;

  /// 남은 초입니다. 0이면 `낙 주의!` 구간입니다.
  final Widget Function(BuildContext context, int seconds) builder;

  @override
  State<HanokShakeCount> createState() => _HanokShakeCountState();
}

class _HanokShakeCountState extends State<HanokShakeCount> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = ServerClock.nowMillis() - widget.startedAt;
    final left = YutTiming.countdown.inMilliseconds - elapsed;
    return widget.builder(
      context,
      (left / 1000).ceil().clamp(0, YutTiming.countdown.inSeconds),
    );
  }
}

/// 윷 하나의 앞·뒤를 납작하게 그린 그림입니다.
class HanokStickIcon extends StatelessWidget {
  const HanokStickIcon({
    super.key,
    required this.flat,
    required this.width,
    this.cap = HanokColors.stickRed,
    this.backDo = false,
    this.outline = false,
  });
  final bool flat;
  final double width;
  final Color cap;
  final bool backDo;

  /// 색 바탕 위에서 윷이 묻히지 않게 크림색 테를 두릅니다.
  final bool outline;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, width * 3.3),
    painter: _StickIconPainter(flat, cap, backDo, outline),
  );
}

class _StickIconPainter extends CustomPainter {
  const _StickIconPainter(this.flat, this.cap, this.backDo, this.outline);
  final bool flat, backDo, outline;
  final Color cap;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(w * .42),
    );
    if (outline) {
      canvas.drawRRect(shape.inflate(2), Paint()..color = HanokColors.cream);
    }
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRect(
        Offset.zero & size,
        Paint()..color = flat ? HanokColors.stickFlat : HanokColors.stickRound,
      );
    final paint = Paint()..color = cap;
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, w, h * .13), paint)
      ..drawRect(Rect.fromLTWH(0, h * .87, w, h * .13), paint);
    final mark = Paint()
      ..color = HanokColors.cream
      ..strokeWidth = w * .09
      ..strokeCap = StrokeCap.round;
    if (!flat) {
      for (final y in const [.3, .5, .7]) {
        final c = Offset(w / 2, h * y), d = w * .17;
        canvas
          ..drawLine(c + Offset(-d, -d), c + Offset(d, d), mark)
          ..drawLine(c + Offset(d, -d), c + Offset(-d, d), mark);
      }
    } else if (backDo) {
      final c = Offset(w / 2, h / 2);
      canvas
        ..drawCircle(c, w * .34, Paint()..color = HanokColors.backDo)
        ..drawLine(c + Offset(0, -w * .15), c + Offset(0, w * .15), mark)
        ..drawLine(c + Offset(-w * .13, w * .03), c + Offset(0, w * .16), mark)
        ..drawLine(c + Offset(w * .13, w * .03), c + Offset(0, w * .16), mark);
    }
    canvas.restore();
    if (flat && !outline) {
      canvas.drawRRect(
        shape.deflate(w * .04),
        Paint()
          ..color = HanokColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .08,
      );
    }
  }

  @override
  bool shouldRepaint(_StickIconPainter old) =>
      old.flat != flat ||
      old.cap != cap ||
      old.backDo != backDo ||
      old.outline != outline;
}

/// 평평한 면 개수로 결과를 읽는 작은 표입니다.
class HanokResultChart extends StatelessWidget {
  const HanokResultChart({super.key, required this.strategy});
  final bool strategy;

  @override
  Widget build(BuildContext context) {
    final rows = [
      if (!strategy) (1, YutResult.doo, false),
      if (strategy) (1, YutResult.backDo, false),
      (2, YutResult.gae, false),
      (3, YutResult.geol, false),
      (4, YutResult.yut, false),
      (0, YutResult.mo, false),
      if (!strategy) (1, YutResult.backDo, true),
    ];
    return Row(
      children: [
        for (final (flats, result, marked) in rows)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 4; i++)
                      Container(
                        width: 8,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: i < flats
                              ? (marked
                                    ? HanokColors.backDo
                                    : HanokColors.stickFlat)
                              : HanokColors.ink,
                          border: Border.all(color: HanokColors.ink, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiText(
                    YutCopy.result(result),
                    maxLines: 1,
                    softWrap: false,
                    style: HanokText.body(16, height: 1.2),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 자리·팀 색으로 칠한 갓 말의 위에서 본 모습입니다.
class HanokHatIcon extends StatelessWidget {
  const HanokHatIcon({
    super.key,
    required this.team,
    required this.size,
    this.empty = false,
  });
  final YutTeam? team;
  final double size;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final color = HanokTeam.color(team);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: empty ? Colors.transparent : color,
        border: Border.all(color: color, width: size * .11),
      ),
      padding: EdgeInsets.all(size * .1),
      child: empty
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: HanokColors.cream, width: size * .09),
              ),
            ),
    );
  }
}
