import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:project00/platform/theme/lobby_birthday_tokens.dart';

/// 생일인 사람이 쓰는 고깔모자입니다. 휴대폰 명단과 생일 화면이 함께 씁니다.
class LobbyPartyHat extends StatelessWidget {
  const LobbyPartyHat({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Transform.rotate(
      angle: 9 * math.pi / 180,
      child: CustomPaint(
        size: Size(width, width * 60 / 48),
        painter: const _HatPainter(),
      ),
    ),
  );
}

/// 동그란 얼굴 위에 고깔모자를 얹습니다. [diameter]는 얼굴의 지름입니다.
class LobbyPartyHatOn extends StatelessWidget {
  const LobbyPartyHatOn({
    super.key,
    required this.show,
    required this.diameter,
    required this.child,
  });

  final bool show;
  final double diameter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!show) return child;
    final width = diameter * .54;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        child,
        Positioned(
          left: diameter * .25,
          top: -diameter * .43,
          child: LobbyPartyHat(width: width),
        ),
      ],
    );
  }
}

class _HatPainter extends CustomPainter {
  const _HatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    final fill = Paint()..color = LobbyBirthdaySpec.hat;
    canvas.drawPath(
      Path()
        ..moveTo(24, 6)
        ..lineTo(42, 50)
        ..quadraticBezierTo(24, 60, 6, 50)
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..addPolygon(const <Offset>[
          Offset(18.5, 19.5),
          Offset(29.7, 20),
          Offset(33, 28),
          Offset(14.9, 28.3),
        ], true)
        ..addPolygon(const <Offset>[
          Offset(11.7, 36.3),
          Offset(36.2, 36),
          Offset(39.3, 43.5),
          Offset(8.7, 43.7),
        ], true),
      fill..color = LobbyBirthdaySpec.hatStripe,
    );
    const pom = Offset(24, 7);
    canvas
      ..drawCircle(pom, 6.5, fill..color = LobbyBirthdaySpec.hatPom)
      ..drawCircle(
        pom,
        6.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = LobbyBirthdaySpec.hatPomLine,
      );
  }

  @override
  bool shouldRepaint(_HatPainter old) => false;
}

/// 위에서 끝없이 내려오는 색종이입니다. 동작 줄이기에서는 멈춰 있습니다.
class LobbyConfetti extends StatefulWidget {
  const LobbyConfetti({super.key, this.count = 26});

  final int count;

  @override
  State<LobbyConfetti> createState() => _LobbyConfettiState();
}

class _LobbyConfettiState extends State<LobbyConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    // 조각마다 빠르기가 달라, 한 바퀴를 길게 잡아 이음매가 보이지 않게 합니다.
    duration: LobbyBirthdaySpec.fall * 20,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.stop();
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_time, widget.count),
        ),
      ),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.time, this.count) : super(repaint: time);

  final Animation<double> time;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    const colors = LobbyBirthdaySpec.confetti;
    for (var i = 0; i < count; i++) {
      // 조각마다 한 바퀴 동안 떨어지는 횟수를 정수로 두어 끊김이 없습니다.
      final turns = 15 + i % 5 * 2;
      final v = (time.value * turns + i * .37) % 1;
      canvas
        ..save()
        ..translate(
          i * 61.8 % 100 / 100 * size.width + math.sin(v * 7 + i) * 14,
          -24 + v * (size.height + 48),
        )
        ..rotate(v * math.pi * 4 + i)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 8.0 + i % 3 * 3,
              height: 12.0 + i % 4 * 3,
            ),
            const Radius.circular(3),
          ),
          paint..color = colors[i % colors.length],
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.time != time || old.count != count;
}
