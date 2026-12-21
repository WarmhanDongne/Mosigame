import 'package:game_kit/mosi_ui/mosi_design.dart';
// [seat_layout.dart] 는 태블릿 자리 배치 완료 연출의 ELEVEN 테이블과 자리 카드를 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 금색 각인 펠트 원탁, 흑·백 자리 카드
//
// 시안: 캔버스 '자리 화면 · 테이블 C1 펠트 각인'(`docs/design/eleven/v2/boards/SeatTableC1-tae6.dc.html`). 플랫폼 자리 배치 편집기가
// [TemplateGame.buildLayoutTable]·[TemplateGame.buildLayoutChair]로 받아 그린다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

// ============================================================

//=======================원탁==============================
/// 자리 배치 가운데 원탁: 금색 각인 펠트 테이블(보드 `SeatTableC1-tae6`).
///
/// 펠트 원판 위에 금색 고리 3개와 리벳 11개, 가운데 `11`·`ELEVEN` 각인이 있다.
/// 처음 나타날 때 0.94 → 1배로 커지며 밝아진다(`tableIn` 0.6초 ease-out).
class ElevenLayoutTable extends StatelessWidget {
  const ElevenLayoutTable({super.key});

  static const _size = 360.0;

  @override
  Widget build(BuildContext context) => FittedBox(
    child: _PopIn(
      delay: Duration.zero,
      duration: const Duration(milliseconds: 600),
      fromScale: 0.94,
      overshoot: false,
      child: SizedBox.square(
        dimension: _size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.text, ElevenNoirColors.ink),
              width: 6,
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x0DF7F0E4), spreadRadius: 10),
              BoxShadow(
                color: ElevenFeltColors.tableShadow,
                offset: Offset(0, 12),
              ),
            ],
            // radial-gradient(circle at 50% 42%, #3a3632 0, #2a2724 120px, #1c1a18 175px)
            gradient: const RadialGradient(
              center: Alignment(0, -0.16),
              radius: 175 / 348,
              colors: [
                ElevenFeltColors.feltLight,
                ElevenFeltColors.feltMid,
                ElevenFeltColors.feltDark,
              ],
              stops: [0, 120 / 175, 1],
            ),
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _FeltPainter(
                      mosiTheme: MosiColorTheme.of(context),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '11',
                      style:
                          ElevenNoirText.number(
                            118,
                            color: ElevenFeltColors.engrave,
                            height: 1,
                          ).copyWith(
                            shadows: const [
                              Shadow(
                                color: Color(0x99000000),
                                offset: Offset(-1, -1),
                              ),
                              Shadow(
                                color: Color(0x8CC9A24A),
                                offset: Offset(1, 1),
                              ),
                            ],
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ELEVEN',
                      style: ElevenNoirText.body(
                        12,
                        weight: FontWeight.w700,
                        color: ElevenFeltColors.gold,
                        letterSpacing: 6,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// 펠트 각인: 테두리 띠, 금색 고리 3개, 리벳 11개(보드 348×348 SVG 좌표).
class _FeltPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _FeltPainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 348, size.height / 348);
    const center = Offset(174, 174);
    Paint ring(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas
      ..drawCircle(center, 161, ring(ElevenFeltColors.feltMid, 26))
      ..drawCircle(
        center,
        172.5,
        ring(ElevenFeltColors.gold.withValues(alpha: 0.5), 1.5),
      )
      ..drawCircle(center, 147.5, ring(ElevenFeltColors.gold, 2));

    // r 96 점선 고리(stroke-dasharray 3 6).
    final dash = ring(ElevenFeltColors.gold.withValues(alpha: 0.35), 1);
    const r = 96.0;
    final step = 9 / r;
    for (var a = 0.0; a < 2 * math.pi; a += step) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        a,
        3 / r,
        false,
        dash,
      );
    }

    // 리벳 11개: 12시부터 360/11°씩.
    final rivet = Paint()..color = ElevenFeltColors.gold;
    final rivetEdge = ring(
      mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
      1.5,
    );
    final shine = Paint()
      ..color = mosiTheme
          .pick(MosiColorRole.surface, ElevenNoirColors.cream)
          .withValues(alpha: 0.75);
    for (var i = 0; i < 11; i++) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(i * 2 * math.pi / 11)
        ..translate(-center.dx, -center.dy)
        ..drawCircle(const Offset(174, 13), 5.5, rivet)
        ..drawCircle(const Offset(174, 13), 5.5, rivetEdge)
        ..drawCircle(const Offset(172.4, 11.4), 1.6, shine)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_FeltPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 처음 그려질 때 한 번 커지며 나타납니다. 동작 줄이기면 바로 최종 상태입니다.
///
/// [overshoot]: 보드 `seatPop`(0.55 → 1.06 → 1). 아니면 `tableIn`(0.94 → 1).
class _PopIn extends StatefulWidget {
  const _PopIn({
    required this.delay,
    required this.duration,
    required this.fromScale,
    required this.overshoot,
    required this.child,
  });

  final Duration delay;
  final Duration duration;
  final double fromScale;
  final bool overshoot;
  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _delay?.cancel();
      _controller.value = 1;
    } else if (_controller.isDismissed && _delay == null) {
      _delay = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final t = Curves.easeOut.transform(_controller.value);
      final double scale;
      final double opacity;
      if (widget.overshoot) {
        // 0% .55/0 → 70% 1.06/1 → 100% 1/1.
        scale = t < 0.7
            ? widget.fromScale + (1.06 - widget.fromScale) * (t / 0.7)
            : 1.06 - 0.06 * ((t - 0.7) / 0.3);
        opacity = (t / 0.7).clamp(0.0, 1.0);
      } else {
        scale = widget.fromScale + (1 - widget.fromScale) * t;
        opacity = t;
      }
      return Opacity(
        opacity: opacity,
        child: Transform.scale(scale: scale, child: child),
      );
    },
    child: widget.child,
  );
}

//=======================자리 카드==============================
/// 자리 카드: 첫 자리는 흑 카드, 둘째 자리는 백 카드에 사람 아이콘과 자리 이름.
class ElevenLayoutSeat extends StatelessWidget {
  const ElevenLayoutSeat({super.key, required this.seatIndex});

  final int seatIndex;

  @override
  Widget build(BuildContext context) {
    final dark = seatIndex.isEven;
    final fg = dark
        ? MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.surface, ElevenNoirColors.cream)
        : MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.text, ElevenNoirColors.ink);
    final label = dark
        ? GameLocale.select(
            ko: '흑 자리',
            en: 'Black seat',
            zhHans: '黑方座位',
            zhHant: '黑方座位',
          )
        : GameLocale.select(
            ko: '백 자리',
            en: 'White seat',
            zhHans: '白方座位',
            zhHant: '白方座位',
          );
    return Semantics(
      label: label,
      child: FittedBox(
        // 보드 `seatPop` 0.5초, 흑 자리 0.35초·백 자리 0.55초 뒤.
        child: _PopIn(
          delay: Duration(milliseconds: dark ? 350 : 550),
          duration: const Duration(milliseconds: 500),
          fromScale: 0.55,
          overshoot: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 136,
                height: 160,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dark
                      ? ElevenNoirColors.blackTile
                      : ElevenNoirColors.whiteTile,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: MosiColorTheme.of(
                      context,
                    ).pick(MosiColorRole.text, ElevenNoirColors.ink),
                    width: 4,
                  ),
                  boxShadow: [
                    const BoxShadow(
                      color: Color(0xFF000000),
                      offset: Offset(0, 8),
                    ),
                    if (dark)
                      const BoxShadow(
                        color: Color(0x80F7F0E4),
                        spreadRadius: 3,
                      ),
                  ],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: dark
                                  ? ElevenNoirColors.innerLineOnDark
                                  : ElevenNoirColors.innerLineOnLight,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: CustomPaint(
                        size: const Size.square(64),
                        painter: _PersonPainter(color: fg),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dark
                      ? MosiColorTheme.of(
                          context,
                        ).pick(MosiColorRole.text, ElevenNoirColors.ink)
                      : MosiColorTheme.of(
                          context,
                        ).pick(MosiColorRole.surface, ElevenNoirColors.cream),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: dark
                        ? MosiColorTheme.of(
                            context,
                          ).pick(MosiColorRole.surface, ElevenNoirColors.cream)
                        : MosiColorTheme.of(
                            context,
                          ).pick(MosiColorRole.text, ElevenNoirColors.ink),
                    width: 2,
                  ),
                ),
                child: Text(
                  label,
                  style: ElevenNoirText.body(
                    15,
                    weight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 사람 아이콘(머리 원 + 어깨 호), 64×64 시안 좌표.
class _PersonPainter extends CustomPainter {
  const _PersonPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(32, 22), 10, paint);
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(32, 55), width: 38, height: 34),
      3.14159,
      3.14159,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(_PersonPainter oldDelegate) => oldDelegate.color != color;
}
