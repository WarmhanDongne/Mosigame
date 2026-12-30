// [night_props.dart] 는 밤의 방(마피아·경찰·의사)에 놓인 소품을 그리는 파일이다.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/phone/widgets/board_parts.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';

/// 사진을 거는 검은 줄입니다.
class MafiaRope extends StatelessWidget {
  const MafiaRope({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size(390, 30), painter: _RopePainter());
}

class _RopePainter extends CustomPainter {
  const _RopePainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(-5, 4)
      ..quadraticBezierTo(size.width / 2, 34, size.width + 5, 4),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF120102),
  );

  @override
  bool shouldRepaint(_RopePainter old) => false;
}

/// 되풀이하는 움직임입니다. 움직임 줄이기가 켜져 있으면 멈춥니다.
class MafiaLoop extends StatefulWidget {
  const MafiaLoop({
    super.key,
    required this.period,
    required this.builder,
    this.phase = 0,
  });

  final Duration period;
  final double phase;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<MafiaLoop> createState() => _MafiaLoopState();
}

class _MafiaLoopState extends State<MafiaLoop>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.period,
    value: widget.phase % 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context)
        ? _controller.stop()
        : unawaited(_controller.repeat());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}

/// 줄에 매달려 천천히 흔들립니다.
class MafiaSwing extends StatelessWidget {
  const MafiaSwing({super.key, required this.child, this.phase = 0});
  final Widget child;
  final double phase;

  @override
  Widget build(BuildContext context) => MafiaLoop(
    period: const Duration(milliseconds: 5200),
    phase: phase,
    builder: (_, t) => Transform.rotate(
      angle: math.sin(t * math.pi * 2) * .022,
      alignment: Alignment.topCenter,
      child: child,
    ),
  );
}

/// 피가 흘러내리는 사진 속 검은 그림자입니다.
class MafiaBloodPhoto extends StatelessWidget {
  const MafiaBloodPhoto({
    super.key,
    required this.characterId,
    required this.name,
    required this.size,
  });

  final String characterId;
  final String name;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final picture = size.height * .8;
    final small = size.width < 200;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFE8494B),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xA6140002),
                    offset: Offset(0, 14),
                    blurRadius: 26,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: picture,
            child: ClipRect(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -.2),
                    radius: .8,
                    colors: [Color(0xFF7A0E13), Color(0xFF120102)],
                  ),
                ),
                child: OverflowBox(
                  maxWidth: size.width * 1.07,
                  maxHeight: size.width * 1.07,
                  child: MafiaShadow(
                    characterId: characterId,
                    size: size.width * 1.05,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: picture - 2,
            width: size.width,
            child: Image.asset(
              small ? MafiaImages.dripSmall : MafiaImages.drip,
              fit: BoxFit.fitWidth,
              excludeFromSemantics: true,
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: small ? 4 : 12,
            height: small ? 30 : 44,
            child: MafiaPhotoName(
              name,
              color: Colors.white,
              glow: const Color(0xFF2A0205),
            ),
          ),
        ],
      ),
    );
  }
}

/// 키를 재는 벽입니다(경찰 사진의 바탕).
class MafiaHeightLines extends CustomPainter {
  const MafiaHeightLines();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFC3CBD8), BlendMode.src);
    final line = Paint()..color = const Color(0x80141C2C);
    for (var y = 0.0; y < size.height; y += 22) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), line);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, 14, size.height),
      Paint()..color = const Color(0x47141C2C),
    );
  }

  @override
  bool shouldRepaint(MafiaHeightLines old) => false;
}

/// 경찰 배지입니다(58×66 좌표).
class MafiaBadgePainter extends CustomPainter {
  const MafiaBadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 58, size.height / 66);
    final shield = Path()
      ..moveTo(29, 2)
      ..cubicTo(38, 8, 48, 10, 56, 9)
      ..cubicTo(57, 36, 49, 54, 29, 64)
      ..cubicTo(9, 54, 1, 36, 2, 9)
      ..cubicTo(10, 10, 20, 8, 29, 2)
      ..close();
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5, r = i.isEven ? 16.0 : 7.0;
      final at = Offset(29 + math.cos(a) * r, 33 + math.sin(a) * r);
      i == 0 ? star.moveTo(at.dx, at.dy) : star.lineTo(at.dx, at.dy);
    }
    canvas
      ..drawPath(shield, Paint()..color = MafiaColors.gold)
      ..drawPath(
        shield,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFB98A12),
      )
      ..drawPath(star..close(), Paint()..color = const Color(0xFF13244A));
  }

  @override
  bool shouldRepaint(MafiaBadgePainter old) => false;
}

/// 엑스레이 필름을 잡은 집게입니다.
class MafiaClip extends StatelessWidget {
  const MafiaClip({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width * .36,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(width * .09),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFC9D6D8), Color(0xFF6E8386)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          offset: Offset(0, 3),
          blurRadius: 5,
        ),
      ],
    ),
  );
}

/// 왼쪽에서 오른쪽으로 되풀이해 그려지는 심장 박동 선입니다.
class MafiaHeartbeat extends StatelessWidget {
  const MafiaHeartbeat({super.key});

  @override
  Widget build(BuildContext context) => MafiaLoop(
    period: const Duration(milliseconds: 1900),
    phase: .7,
    builder: (_, t) => CustomPaint(
      size: Size.infinite,
      painter: _HeartbeatPainter(
        MediaQuery.disableAnimationsOf(context) ? 1 : t,
      ),
    ),
  );
}

class _HeartbeatPainter extends CustomPainter {
  const _HeartbeatPainter(this.t);
  final double t;

  static final _path = Path()
    ..addPolygon(const [
      Offset(0, 34),
      Offset(52, 34),
      Offset(60, 26),
      Offset(68, 34),
      Offset(78, 34),
      Offset(86, 6),
      Offset(98, 56),
      Offset(106, 34),
      Offset(118, 34),
      Offset(128, 22),
      Offset(138, 34),
      Offset(200, 34),
    ], false);

  @override
  void paint(Canvas canvas, Size size) {
    final metric = _path.computeMetrics().first;
    final head = math.min(1, t * 1.6), tail = math.max(0, t * 1.6 - .8);
    canvas
      ..scale(size.width / 200)
      ..drawPath(
        metric.extractPath(metric.length * tail, metric.length * head),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF0E8F5B),
      );
  }

  @override
  bool shouldRepaint(_HeartbeatPainter old) => old.t != t;
}

/// 밤에 고를 사람 한 명의 사진입니다. 방마다 모습이 다릅니다.
class MafiaNightPhoto extends StatelessWidget {
  const MafiaNightPhoto({
    super.key,
    required this.police,
    required this.doctor,
    required this.characterId,
    required this.name,
    required this.index,
    required this.selected,
    required this.dimmed,
    this.mates = const [],
    this.stamp,
    this.struck = false,
  });

  final bool police;
  final bool doctor;
  final String characterId;
  final String name;
  final int index;
  final bool selected;

  /// 다른 사람을 골라 흐려진 사진입니다.
  final bool dimmed;

  /// 이 사람을 고른 동료의 이름입니다.
  final List<String> mates;

  /// 경찰의 조사 결과입니다: 글자와 색.
  final (String, Color)? stamp;

  /// 확정된 표적에 손자국(마피아)이나 십자(의사)를 찍습니다.
  final bool struck;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      if (doctor) _film() else if (police) _mugshot() else _hanging(),
      if (mates.isNotEmpty) ...[
        const Positioned.fill(child: MafiaScribble(MafiaMark.mate)),
        Positioned(
          right: 0,
          top: -6,
          child: Transform.rotate(
            angle: .12,
            child: MosiText(
              mates.join(', '),
              style: MafiaStyle.text(20, Colors.white).copyWith(
                shadows: const [
                  Shadow(color: Color(0xFF3A0306), blurRadius: 6),
                ],
              ),
            ),
          ),
        ),
      ],
      if (struck && doctor)
        const Positioned(right: 4, top: -4, child: MafiaSlap(child: _Cross()))
      else if (struck && !police)
        Positioned(
          left: 70,
          top: 26,
          child: MafiaSlap(
            child: Transform.rotate(
              angle: .21,
              child: Image.asset(MafiaImages.hand, width: 92, height: 118),
            ),
          ),
        ),
      if (stamp case final stamp?)
        Positioned(
          left: 0,
          right: 0,
          top: 84,
          child: MafiaSlap(
            child: Center(child: MafiaStamp(stamp.$1, color: stamp.$2)),
          ),
        ),
    ],
  );

  Widget _hanging() => Positioned(
    left: 24,
    top: 6,
    child: MafiaSwing(
      phase: index * .17,
      child: selected
          ? MafiaBloodPhoto(
              characterId: characterId,
              name: name,
              size: const Size(128, 152),
            )
          : SizedBox(
              width: 128,
              height: 152,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFFE8494B),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x99140002),
                            offset: Offset(0, 12),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 114,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(color: Color(0xFFD8403F)),
                      child: Center(
                        child: Opacity(
                          opacity: .85,
                          child: CharacterMoodView(
                            characterId: characterId,
                            size: 108,
                            mood: CharacterMood.scared,
                            filter: _redroom,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 58,
                    top: -12,
                    child: Container(
                      width: 12,
                      height: 26,
                      decoration: BoxDecoration(
                        color: const Color(0xFF160203),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    right: 6,
                    bottom: 4,
                    height: 30,
                    child: MafiaPhotoName(name, color: const Color(0xFF210204)),
                  ),
                ],
              ),
            ),
    ),
  );

  /// 붉은 암실 빛에 비친 흑백 사진입니다. 어두울수록 검붉습니다.
  static const _redroom = ColorFilter.matrix(<double>[
    .24, .47, .09, 0, 6, //
    .07, .14, .03, 0, 0, //
    .07, .14, .03, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  Widget _mugshot() => Positioned(
    left: 24,
    top: 12,
    width: 128,
    height: 152,
    child: Transform.rotate(
      angle: mafiaPhotoTilt(index),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          dimmed ? const Color(0xFFCCCCCC) : Colors.white,
          BlendMode.modulate,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0E6),
                  boxShadow: [
                    const BoxShadow(
                      color: Color(0x80000000),
                      offset: Offset(0, 10),
                      blurRadius: 16,
                    ),
                    if (selected)
                      const BoxShadow(color: MafiaColors.gold, spreadRadius: 5),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 114,
              child: ClipRect(
                child: CustomPaint(
                  painter: const MafiaHeightLines(),
                  child: Center(
                    child: CharacterMoodView(
                      characterId: characterId,
                      size: 106,
                      mood: CharacterMood.scared,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 5,
              height: 28,
              child: MafiaPhotoName(name, color: const Color(0xFF141C2C)),
            ),
            const Positioned(left: 56, top: -7, child: MafiaPin()),
          ],
        ),
      ),
    ),
  );

  Widget _film() => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 24,
        top: 8,
        width: 128,
        height: 160,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            gradient: selected
                ? const RadialGradient(
                    center: Alignment(0, -.2),
                    radius: .9,
                    colors: [
                      Colors.white,
                      Color(0xFFBDF0F1),
                      Color(0xFF6CC5CB),
                    ],
                    stops: [0, .6, 1],
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0B2C36), Color(0xFF061A21)],
                  ),
            border: selected
                ? null
                : Border.all(color: const Color(0x4DAAF0F4), width: 1.5),
            boxShadow: selected
                ? const [BoxShadow(color: Color(0xBFAAF5F8), blurRadius: 34)]
                : null,
          ),
          child: Stack(
            children: [
              if (selected) ...[
                Positioned(
                  left: 6,
                  top: 4,
                  child: CharacterMoodView(characterId: characterId, size: 116),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 92,
                  height: 38,
                  child: MafiaHeartbeat(),
                ),
              ] else
                Positioned(
                  left: 2,
                  top: 4,
                  child: Opacity(
                    opacity: .75,
                    child: MafiaShadow(
                      characterId: characterId,
                      size: 122,
                      filter: _xray,
                    ),
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 5,
                height: 28,
                child: MafiaPhotoName(
                  name,
                  color: selected
                      ? const Color(0xFF04252B)
                      : const Color(0xFFD5F8FA),
                ),
              ),
            ],
          ),
        ),
      ),
      const Positioned(left: 69, top: 0, child: MafiaClip(width: 38)),
    ],
  );

  /// 검은 그림자를 푸른 엑스레이처럼 뒤집습니다. 눈은 어둡게 남습니다.
  static const _xray = ColorFilter.matrix(<double>[
    -.42, 0, 0, 0, 116, //
    0, -.62, 0, 0, 186, //
    0, 0, -.62, 0, 192, //
    0, 0, 0, 1, 0,
  ]);
}

class _Cross extends StatelessWidget {
  const _Cross();

  @override
  Widget build(BuildContext context) => Container(
    width: 62,
    height: 62,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFF0E8F5B),
      border: Border.all(color: Colors.white, width: 5),
    ),
    child: const Icon(Icons.add_rounded, size: 46, color: Colors.white),
  );
}

/// 도장입니다.
class MafiaStamp extends StatelessWidget {
  const MafiaStamp(this.text, {super.key, required this.color, this.size = 27});
  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -.18,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: size * .46, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xEBFBF7EC),
        borderRadius: BorderRadius.circular(size * .29),
        border: Border.all(color: color, width: size * .148),
      ),
      child: MosiText(text, style: MafiaStyle.text(size, color, spacing: -1)),
    ),
  );
}

/// 위에서 탁 찍히듯 나타납니다.
class MafiaSlap extends StatelessWidget {
  const MafiaSlap({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  static const _length = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final total = delay + _length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : total,
      builder: (_, value, child) {
        final t =
            ((value * total.inMilliseconds - delay.inMilliseconds) /
                    _length.inMilliseconds)
                .clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.scale(
            scale: 2.2 - 1.2 * Curves.easeIn.transform(t),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
