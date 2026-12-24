import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/render.dart';
import 'package:game_yut/src/hanok/theme.dart';

class _CupStick {
  double x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0;

  /// 화면 안에서 기운 각도와, 길이 방향으로 구른 각도입니다.
  double angle = 0, spin = 0, roll = 0, rollSpeed = 0;
  double fx = 0, fy = 0, fz = 0, torque = 0;
}

/// 휴대폰 속 윷 네 개입니다. 흔든 방향의 반대로 쏠려 벽과 서로에게 부딪힙니다.
class CupModel extends ChangeNotifier {
  CupModel({this.onKnock});

  /// 세게 부딪힐 때마다 부릅니다(진동).
  final VoidCallback? onKnock;

  static const _radius = .3;
  static const _reach = [-.92, -.46, 0.0, .46, .92];
  final _sticks = [for (var i = 0; i < 4; i++) _CupStick()];

  /// 화면 크기에 맞춘 윷이 움직일 수 있는 폭과 높이(절반)입니다.
  double halfWidth = 1.92, halfHeight = 2.1;
  Offset _push = Offset.zero;
  double _auto = 0;
  bool shaking = false;
  bool pressing = false;
  double _flight = -1;
  double _sinceKnock = 1;

  bool get flying => _flight >= 0;

  void reset() {
    _flight = -1;
    _push = Offset.zero;
    for (final (i, s) in _sticks.indexed) {
      s
        ..x = (i - 1.5) * .78
        ..y = (i.isOdd ? .06 : -.06)
        ..z = 0
        ..angle = math.pi / 2 - (i - 1.5) * .05
        ..roll = i == 1 ? math.pi : 0
        ..vx = 0
        ..vy = 0
        ..vz = 0
        ..spin = 0
        ..rollSpeed = 0;
    }
    notifyListeners();
  }

  /// 휴대폰의 가속도(화면 오른쪽 +x, 위 +y)입니다. 윷은 관성으로 반대로 쏠립니다.
  void kick(Offset acceleration) {
    _push = -acceleration * 9;
    notifyListeners();
  }

  /// 던져서 위로 날아갑니다.
  void launch() {
    if (flying) return;
    _flight = 0;
    for (final (i, s) in _sticks.indexed) {
      s
        ..spin = i.isOdd ? 2.2 : -2.2
        ..rollSpeed = 14.0 + i * 3;
    }
    notifyListeners();
  }

  bool tick(double dt) {
    dt = dt.clamp(0, .04);
    if (dt == 0) return true;
    _sinceKnock += dt;
    if (flying) {
      _flight += dt;
      for (final (i, s) in _sticks.indexed) {
        if (_flight > i * .035) {
          s
            ..vy += 62 * dt
            ..vx *= math.exp(-2 * dt)
            ..vz += 9 * dt;
        }
        s
          ..x += s.vx * dt
          ..y += s.vy * dt
          ..z += s.vz * dt
          ..angle += s.spin * dt
          ..roll += s.rollSpeed * dt;
      }
      notifyListeners();
      return _flight < .7;
    }
    if (pressing) {
      _auto += dt;
      _push = Offset(math.sin(_auto * 25) * 118, math.sin(_auto * 17 + 1) * 62);
    }
    var fx = _push.dx.clamp(-150.0, 150.0);
    var fy = _push.dy.clamp(-150.0, 150.0);
    _push = _push * math.exp(-dt * 14);
    final loose = shaking || pressing;
    if (!loose) fx = fy = 0;
    const steps = 5;
    final h = dt / steps;
    var hit = 0.0;
    for (var q = 0; q < steps; q++) {
      for (final (i, s) in _sticks.indexed) {
        s
          ..fx = fx
          ..fy = fy
          ..fz = -26 + (fx.abs() + fy.abs()) * .12
          ..torque = 0;
        if (!loose) {
          // 멈추면 제자리로 모여 가지런해집니다.
          s
            ..fx += ((i - 1.5) * .78 - s.x) * 46
            ..fy += ((i.isOdd ? .06 : -.06) - s.y) * 46
            ..torque += (math.pi / 2 - (i - 1.5) * .05 - s.angle) * 40;
        }
      }
      void push(_CupStick s, double cx, double cy, V3 n, double depth) {
        final speed = s.vx * n.x + s.vy * n.y + s.vz * n.z;
        final force = 2600 * depth - math.min(0, speed) * 16;
        s
          ..fx += n.x * force
          ..fy += n.y * force
          ..fz += n.z * force
          ..torque += (cx * n.y - cy * n.x) * force;
        if (speed < -1.6) hit = math.max(hit, -speed);
      }

      for (var a = 0; a < 4; a++) {
        final s = _sticks[a];
        final ca = math.cos(s.angle), sa = math.sin(s.angle);
        for (final r in _reach) {
          final cx = ca * r, cy = sa * r, x = s.x + cx, y = s.y + cy;
          final right = x - halfWidth + _radius,
              left = -halfWidth + _radius - x;
          final top = y - halfHeight + _radius, low = -halfHeight + _radius - y;
          if (right > 0) push(s, cx, cy, const V3(-1, 0, 0), right);
          if (left > 0) push(s, cx, cy, const V3(1, 0, 0), left);
          if (top > 0) push(s, cx, cy, const V3(0, -1, 0), top);
          if (low > 0) push(s, cx, cy, const V3(0, 1, 0), low);
          for (var b = a + 1; b < 4; b++) {
            final o = _sticks[b];
            final cb = math.cos(o.angle), sb = math.sin(o.angle);
            for (final e in _reach) {
              final d = V3(x - o.x - cb * e, y - o.y - sb * e, s.z - o.z);
              final length = d.length;
              if (length >= .56 || length < .001) continue;
              final n = d * (1 / length), depth = (.56 - length) * .5;
              push(s, cx, cy, n, depth);
              push(o, cb * e, sb * e, n * -1, depth);
            }
          }
        }
      }
      final drag = math.exp(-3.4 * h);
      for (final s in _sticks) {
        s
          ..vx = (s.vx + s.fx * h) * drag
          ..vy = (s.vy + s.fy * h) * drag
          ..vz = (s.vz + s.fz * h) * drag
          ..spin = (s.spin + s.torque * .9 * h) * math.exp(-4.5 * h)
          ..x += s.vx * h
          ..y += s.vy * h
          ..z = (s.z + s.vz * h).clamp(0, 1.5);
        if (s.z == 0 && s.vz < 0) s.vz = 0;
        s.angle += s.spin * h;
        s.rollSpeed =
            (s.rollSpeed +
                (s.vx * math.sin(s.angle) - s.vy * math.cos(s.angle)) * 9 * h) *
            math.exp(-3 * h);
        s.roll += s.rollSpeed * h;
        if (!loose) {
          final rest = (s.roll / math.pi).roundToDouble() * math.pi;
          s.roll += (rest - s.roll) * (1 - math.exp(-9 * h));
        }
      }
    }
    if (hit > 2.4 && _sinceKnock > .07) {
      _sinceKnock = 0;
      onKnock?.call();
    }
    notifyListeners();
    if (loose) return true;
    return _sticks.any(
      (s) => s.vx.abs() + s.vy.abs() + s.spin.abs() + s.rollSpeed.abs() > .02,
    );
  }
}

/// 휴대폰 속 윷 네 개를 입체로 보여 줍니다.
class YutCup extends StatefulWidget {
  const YutCup({super.key, required this.model});
  final CupModel model;

  @override
  State<YutCup> createState() => _YutCupState();
}

class _YutCupState extends State<YutCup> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  List<StickSkin> _skins = const [];

  @override
  void initState() {
    super.initState();
    widget.model
      ..reset()
      ..addListener(_wake);
    unawaited(_load());
  }

  Future<void> _load() async {
    final skins = [
      for (var i = 0; i < 4; i++)
        await StickSkin.paint(
          cap: HanokColors.stickRed,
          trim: HanokColors.stickGreen,
          backDo: i == 0,
        ),
    ];
    if (mounted) {
      setState(() => _skins = skins);
    } else {
      for (final skin in skins) {
        skin.dispose();
      }
    }
  }

  void _wake() {
    if (!mounted || _ticker.isActive) return;
    _last = Duration.zero;
    unawaited(_ticker.start());
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (!widget.model.tick(dt)) _ticker.stop();
  }

  @override
  void dispose() {
    widget.model.removeListener(_wake);
    _ticker.dispose();
    for (final skin in _skins) {
      skin.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // 넓은 화면에서도 윷이 화면 끝까지 돌아다니게 벽을 화면에 맞춥니다.
      final half = 13.2 * math.tan(17 * math.pi / 180);
      final height = _CupPainter.half(box.biggest, half);
      widget.model
        ..halfHeight = math.max(1.5, height * .94)
        ..halfWidth = math.max(
          1.7,
          height * box.maxWidth / math.max(1, box.maxHeight) * .94,
        );
      return RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _CupPainter(widget.model, _skins),
        ),
      );
    },
  );
}

class _CupPainter extends CustomPainter {
  _CupPainter(this.model, this.skins) : super(repaint: model);
  final CupModel model;
  final List<StickSkin> skins;
  static const _scale = .8;
  static final light = const V3(-4, 5, 9).unit;

  /// 세운 뒤 평평한 면이 보는 사람을 향하게 하는 회전입니다.
  static const face = math.pi / 2;

  /// 윷 네 개가 좌우로 다 들어가도록 물러난 카메라의 세로 절반 높이입니다.
  static double half(Size size, double base) =>
      math.max(base * .62, 1.95 * size.height / math.max(1, size.width));

  @override
  void paint(Canvas canvas, Size size) {
    if (skins.length < 4 || size.isEmpty) return;
    final base = math.tan(17 * math.pi / 180);
    final distance = half(size, 13.2 * base) / base;
    final camera = YardCamera.phone(size, distance: distance);
    final order = [0, 1, 2, 3]
      ..sort((a, b) => model._sticks[a].z.compareTo(model._sticks[b].z));
    (V3, Rot) pose(int i) {
      final s = model._sticks[i];
      return (V3(s.x, s.y, s.z), Rot.axisZ(s.angle) * Rot.axisX(s.roll + face));
    }

    for (final i in order) {
      final (position, rotation) = pose(i);
      paintStickShadow(
        canvas,
        camera,
        position,
        rotation,
        light: light,
        plane: const V3(0, 0, -.32),
        normal: const V3(0, 0, 1),
        scale: _scale,
      );
    }
    for (final i in order) {
      final (position, rotation) = pose(i);
      paintStick(
        canvas,
        camera,
        skins[i],
        position,
        rotation,
        light: light,
        scale: _scale,
        brightness: 1.06,
      );
    }
  }

  @override
  bool shouldRepaint(_CupPainter old) =>
      old.skins != skins || old.model != model;
}

/// 전략판에서 내가 고르는 윷 하나입니다. 누르면 뒤집히고, 고르면 위로 날아갑니다.
class YutChoiceStick extends StatefulWidget {
  const YutChoiceStick({
    super.key,
    required this.flat,
    required this.sent,
    required this.cap,
  });
  final bool flat;
  final bool sent;
  final Color cap;

  @override
  State<YutChoiceStick> createState() => _YutChoiceStickState();
}

class _YutChoiceStickState extends State<YutChoiceStick>
    with TickerProviderStateMixin {
  late final _flip = AnimationController.unbounded(
    vsync: this,
    value: widget.flat ? 0 : math.pi,
  );
  late final _send = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: widget.sent ? 1 : 0,
  );
  StickSkin? _skin;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final skin = await StickSkin.paint(cap: widget.cap);
    if (!mounted) {
      skin.dispose();
      return;
    }
    final old = _skin;
    setState(() => _skin = skin);
    old?.dispose();
  }

  @override
  void didUpdateWidget(YutChoiceStick old) {
    super.didUpdateWidget(old);
    if (old.cap != widget.cap) unawaited(_load());
    final still = MediaQuery.disableAnimationsOf(context);
    if (old.flat != widget.flat) {
      final target = widget.flat ? 0.0 : math.pi;
      if (still) {
        _flip.value = target;
      } else {
        unawaited(
          _flip.animateWith(
            SpringSimulation(
              const SpringDescription(mass: 1, stiffness: 190, damping: 17),
              _flip.value,
              target,
              0,
            ),
          ),
        );
      }
    }
    if (old.sent != widget.sent) {
      if (still) {
        _send.value = widget.sent ? 1 : 0;
      } else if (widget.sent) {
        unawaited(_send.forward());
      } else {
        unawaited(_send.reverse());
      }
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _send.dispose();
    _skin?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _ChoicePainter(_skin, _flip, _send),
    ),
  );
}

class _ChoicePainter extends CustomPainter {
  _ChoicePainter(this.skin, this.flip, this.send)
    : super(repaint: Listenable.merge([flip, send]));
  final StickSkin? skin;
  final Animation<double> flip;
  final Animation<double> send;

  @override
  void paint(Canvas canvas, Size size) {
    final skin = this.skin;
    if (skin == null || size.isEmpty || send.value >= 1) return;
    // 윷 길이(2.9)가 칸 높이에 여유 있게 들어가는 거리입니다.
    final half = math.max(1.85, .7 * size.height / math.max(1, size.width));
    final camera = YardCamera.phone(
      size,
      distance: half / math.tan(17 * math.pi / 180),
    );
    final go = Curves.easeInCubic.transform(send.value);
    final wind = math.sin(clamp01(send.value / .3) * math.pi) * .16;
    final position = V3(
      -go * 1.2,
      -wind * (1 - go) + go * 6.4,
      2.2 * math.sin(go * math.pi * .7) +
          math.sin(clamp01(flip.value / math.pi) * math.pi) * .5,
    );
    final rotation =
        Rot.axisZ(-.13 + go * .7) *
        Rot.axisY(flip.value + go * 6) *
        Rot.axisZ(math.pi / 2) *
        Rot.axisX(_CupPainter.face);
    paintStickShadow(
      canvas,
      camera,
      position,
      rotation,
      light: _CupPainter.light,
      plane: const V3(0, 0, -1.1),
      normal: const V3(0, 0, 1),
    );
    paintStick(
      canvas,
      camera,
      skin,
      position,
      rotation,
      light: _CupPainter.light,
      brightness: 1.06,
    );
  }

  @override
  bool shouldRepaint(_ChoicePainter old) => old.skin != skin;
}
