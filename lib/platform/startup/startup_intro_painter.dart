// [startup_intro_painter.dart] 는 앱 시작 모션의 한 장면을 그리는 파일이다.
//
// - [Platform] : 앱 시작
// - [Startup] : 태블릿에 둘러앉은 휴대폰 네 대가 로고 막대로 맞물리는 장면
//
// 즉, 시각 하나만 받아 그 순간의 그림을 그려서 건너뛰기와 짧은 시작이 같은
// 그림을 쓰게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:project00/platform/theme/startup_intro_tokens.dart';

// ============================================================

typedef _P3 = (double x, double y, double z);
typedef _Turn = _P3 Function(_P3 point);

const double _rad = math.pi / 180;

/// 로고 막대의 가운데(153 기준)와, 휴대폰으로 앉아 있을 때의 방향(도)입니다.
const List<(double, double, double)> _bars = [
  (54.5, 18, -90),
  (134.5, 54.5, 0),
  (98.5, 134.5, 90),
  (18, 98.5, 180),
];

/// 태블릿 게임판입니다. 가장자리 12칸을 시계 방향으로 돕니다.
const List<Offset> _path = [
  Offset(-60, -30),
  Offset(-30, -30),
  Offset(0, -30),
  Offset(30, -30),
  Offset(60, -30),
  Offset(60, 0),
  Offset(60, 30),
  Offset(30, 30),
  Offset(0, 30),
  Offset(-30, 30),
  Offset(-60, 30),
  Offset(-60, 0),
];

/// 휴대폰마다 말이 처음 놓이는 칸입니다.
const List<int> _seats = [2, 5, 8, 11];

/// '모시겜' 글자 윤곽입니다(assets/images/logo/mosigame_wordmark.svg와 같은 좌표).
const List<List<List<Offset>>> _letters = [
  [
    [
      Offset(37.52, 86),
      Offset(37.52, 52.84),
      Offset(4.23, 52.84),
      Offset(4.23, .53),
      Offset(86.66, .53),
      Offset(86.66, 52.84),
      Offset(53.37, 52.84),
      Offset(53.37, 86),
      Offset(90.89, 86),
      Offset(90.89, 100),
      Offset(0, 100),
      Offset(0, 86),
    ],
    [
      Offset(20.61, 38.57),
      Offset(70.28, 38.57),
      Offset(70.28, 14.8),
      Offset(20.61, 14.8),
    ],
  ],
  [
    [
      Offset(188.64, 100),
      Offset(173.98, 100),
      Offset(173.98, 0),
      Offset(188.64, 0),
    ],
    [
      Offset(146.76, 99.47),
      Offset(132.1, 34.74),
      Offset(117.44, 99.47),
      Offset(101.85, 99.47),
      Offset(124.97, .53),
      Offset(139.23, .53),
      Offset(162.35, 99.47),
    ],
  ],
  [
    [
      Offset(210.44, 62.88),
      Offset(275.83, 62.88),
      Offset(275.83, 0),
      Offset(290.49, 0),
      Offset(290.49, 100),
      Offset(210.44, 100),
    ],
    [
      Offset(202.11, .53),
      Offset(244.52, .53),
      Offset(244.52, 14.8),
      Offset(236.86, 52.84),
      Offset(220.87, 52.84),
      Offset(228.93, 14.8),
      Offset(202.11, 14.8),
    ],
    [
      Offset(254.69, 33.55),
      Offset(245.18, 33.55),
      Offset(245.18, 19.55),
      Offset(254.69, 19.55),
      Offset(254.69, 0),
      Offset(269.09, 0),
      Offset(269.09, 53.5),
      Offset(254.69, 53.5),
    ],
    [
      Offset(225.1, 87.19),
      Offset(275.83, 87.19),
      Offset(275.83, 75.83),
      Offset(225.1, 75.83),
    ],
  ],
];

const String _latinName = 'MosiGame';

/// 주사위 눈의 자리입니다. 면마다 1·2·3·4·5·6 순서입니다.
const List<List<Offset>> _pips = [
  [Offset.zero],
  [Offset(-5, -5), Offset(5, 5)],
  [Offset(-6, -6), Offset.zero, Offset(6, 6)],
  [Offset(-5, -5), Offset(5, 5), Offset(-5, 5), Offset(5, -5)],
  [Offset(-6, -6), Offset(6, 6), Offset(-6, 6), Offset(6, -6), Offset.zero],
  [
    Offset(-5, -7),
    Offset(-5, 0),
    Offset(-5, 7),
    Offset(5, -7),
    Offset(5, 0),
    Offset(5, 7),
  ],
];

//=======================이징==============================
double _unit(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

/// [start]초부터 [length]초 동안 0에서 1로 갑니다.
double _seg(double t, double start, double length) =>
    _unit((t - start) / length);

double _mix(double a, double b, double p) => a + (b - a) * p;
double _out(double p) => 1 - math.pow(1 - p, 3).toDouble();
double _inOut(double p) =>
    p < .5 ? 4 * p * p * p : 1 - math.pow(-2 * p + 2, 3).toDouble() / 2;
double _back(double p, [double k = 1.5]) => p <= 0
    ? 0
    : 1 +
          (k + 1) * math.pow(p - 1, 3).toDouble() +
          k * math.pow(p - 1, 2).toDouble();
double _hop(double p) => p <= 0 || p >= 1 ? 0 : 4 * p * (1 - p);
double _bump(double p) => math.sin(math.pi * p);

//=======================도형==============================
/// 가운데가 원점인 둥근 네모의 윤곽점입니다.
List<Offset> _round(double width, double height, double radius) {
  final r = math.min(radius, math.min(width, height) / 2);
  final steps = r > 30 ? 28 : 6;
  final points = <Offset>[];
  for (final (sx, sy, from) in const [
    (1.0, 1.0, 0.0),
    (-1.0, 1.0, 90.0),
    (-1.0, -1.0, 180.0),
    (1.0, -1.0, 270.0),
  ]) {
    for (var i = 0; i <= steps; i++) {
      final a = (from + 90 * i / steps) * _rad;
      points.add(
        Offset(
          sx * (width / 2 - r) + r * math.cos(a),
          sy * (height / 2 - r) + r * math.sin(a),
        ),
      );
    }
  }
  return points;
}

/// 점들을 감싸는 볼록한 윤곽입니다. 두께가 있는 물체의 실루엣에 씁니다.
List<Offset> _hull(List<Offset> source) {
  final points = [
    ...source,
  ]..sort((a, b) => a.dx == b.dx ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx));
  double cross(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  List<Offset> half(Iterable<Offset> list) {
    final result = <Offset>[];
    for (final point in list) {
      while (result.length > 1 &&
          cross(result[result.length - 2], result.last, point) <= 0) {
        result.removeLast();
      }
      result.add(point);
    }
    if (result.isNotEmpty) result.removeLast();
    return result;
  }

  return [...half(points), ...half(points.reversed)];
}

/// x축, y축, z축 순서로 돌립니다(라디안).
_Turn _turn(double rx, double ry, double rz) {
  final cx = math.cos(rx), sx = math.sin(rx);
  final cy = math.cos(ry), sy = math.sin(ry);
  final cz = math.cos(rz), sz = math.sin(rz);
  return (p) {
    final (x, y, z) = p;
    final y1 = y * cx - z * sx, z1 = y * sx + z * cx;
    final x2 = x * cy + z1 * sy, z2 = -x * sy + z1 * cy;
    return (x2 * cz - y1 * sz, x2 * sz + y1 * cz, z2);
  };
}

//=======================그리기==============================
/// 시작 모션의 [seconds]초 장면입니다.
///
/// 화이트와 [keyColor]만 씁니다. 옆면·그림자는 키컬러의 농도만 바꿉니다.
class StartupIntroPainter extends CustomPainter {
  const StartupIntroPainter({
    required this.seconds,
    required this.keyColor,
    required this.white,
    required this.shadow,
    required this.latinStyle,
    this.korean = true,
    this.shortened = false,
    this.spinDegrees = 0,
    this.hat,
  });

  final double seconds;
  final Color keyColor;
  final Color white;
  final Color shadow;

  /// 한국어가 아닐 때 쓰는 영문 로고 글꼴입니다.
  final TextStyle latinStyle;
  final bool korean;

  /// 두 번째 실행부터 쓰는 짧은 시작입니다.
  final bool shortened;

  /// 준비가 늦어질 때 심벌이 도는 각도입니다.
  final double spinDegrees;

  /// 크리스마스 산타 모자입니다. 심벌 왼쪽 위를 원점으로 153 기준에 그립니다.
  final void Function(Canvas canvas, double seconds)? hat;

  /// 흰빛이 화면을 덮은 정도(0~1)입니다. 시즌 효과의 색을 바꿀 때도 씁니다.
  static double floodAt(double seconds) => _inOut(
    _seg(seconds, StartupIntroSpec.floodAt, StartupIntroSpec.floodTime),
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scene = _Scene(this, canvas, size);
    scene.background();
    if (scene.assembling) {
      scene.world();
    } else {
      scene.symbol();
    }
    scene.fadeFromKey();
    scene.lockLines();
    scene.wordmark();
    scene.topHat();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StartupIntroPainter oldDelegate) =>
      oldDelegate.seconds != seconds ||
      oldDelegate.keyColor != keyColor ||
      oldDelegate.white != white ||
      oldDelegate.shadow != shadow ||
      oldDelegate.latinStyle != latinStyle ||
      oldDelegate.korean != korean ||
      oldDelegate.shortened != shortened ||
      oldDelegate.spinDegrees != spinDegrees ||
      oldDelegate.hat != hat;
}

/// 휴대폰 한 대의 지금 자리입니다.
class _PhonePose {
  const _PhonePose({
    required this.index,
    required this.enter,
    required this.x,
    required this.y,
    required this.z,
    required this.angle,
    required this.nod,
  });

  final int index;
  final double enter;
  final double x;
  final double y;
  final double z;
  final double angle;
  final double nod;
}

/// 한 장면을 그리는 동안만 쓰는 카메라와 붓입니다.
class _Scene {
  _Scene(this.style, this.canvas, this.size)
    : t = style.seconds,
      flood = StartupIntroPainter.floodAt(style.seconds),
      swirl = _inOut(
        _seg(
          style.seconds,
          StartupIntroSpec.swirlAt,
          StartupIntroSpec.swirlTime,
        ),
      ),
      move = _inOut(
        _seg(style.seconds, StartupIntroSpec.moveAt, StartupIntroSpec.moveTime),
      ) {
    final tilt = _mix(_mix(60, 50, _inOut(_seg(t, .5, 2.9))), 0, swirl) * _rad;
    final yaw = _mix(_mix(-74, -40, _seg(t, 0, 3.9)), 0, swirl) * _rad;
    cosYaw = math.cos(yaw);
    sinYaw = math.sin(yaw);
    cosTilt = math.cos(tilt);
    sinTilt = math.sin(tilt);

    lockup = StartupIntroSpec.lockupZoom(size);
    final near =
        StartupIntroSpec.sceneZoom(size) *
        _mix(1.12, 1, _out(_seg(t, .4, 1.6)));
    final pulse = 1 + .07 * _bump(_seg(t, StartupIntroSpec.lockAt, .3));
    final arrive = style.shortened
        ? _mix(.8, 1, _out(_seg(t, StartupIntroSpec.shortStart, .4)))
        : 1.0;
    zoom =
        _mix(_mix(near, StartupIntroSpec.markZoom(size), swirl), lockup, move) *
        pulse *
        arrive;

    final middle = size.center(Offset.zero);
    lockupLeft = middle.dx - StartupIntroSpec.lockupWidth * lockup / 2;
    lockupY = middle.dy - StartupIntroSpec.lockupRise(size);
    center = Offset(
      _mix(middle.dx, lockupLeft + StartupIntroSpec.mark / 2 * lockup, move),
      _mix(
        _mix(middle.dy + StartupIntroSpec.sceneDrop(size), middle.dy, swirl),
        lockupY,
        move,
      ),
    );
  }

  final StartupIntroPainter style;
  final Canvas canvas;
  final Size size;
  final double t;
  final double flood;
  final double swirl;
  final double move;

  late final double cosYaw;
  late final double sinYaw;
  late final double cosTilt;
  late final double sinTilt;
  late final double zoom;
  late final double lockup;
  late final double lockupLeft;
  late final double lockupY;
  late final Offset center;

  /// 휴대폰이 로고로 맞물리기 전인지입니다.
  bool get assembling => t < StartupIntroSpec.moveAt;

  /// 흰색(0)과 키컬러(1) 사이의 색입니다.
  Color tint(double amount) => Color.lerp(style.white, style.keyColor, amount)!;

  Color white(double opacity) => style.white.withValues(alpha: _unit(opacity));

  /// 두께의 옆면입니다. 바탕이 하얘지면 함께 사라집니다.
  Color get side => tint(StartupIntroSpec.sideTint * (1 - flood));

  //=======================투영==============================
  Offset project(_P3 point) {
    final (x, y, z) = point;
    final a = x * cosYaw - y * sinYaw;
    final b = x * sinYaw + y * cosYaw;
    const far = StartupIntroSpec.cameraDistance;
    final k = far / (far - (b * sinTilt + z * cosTilt)) * zoom;
    return center + Offset(a * k, (b * cosTilt - z * sinTilt) * k);
  }

  /// 면이 카메라 쪽을 보는 정도입니다.
  double facing(_P3 normal) {
    final (x, y, z) = normal;
    return (x * sinYaw + y * cosYaw) * sinTilt + z * cosTilt;
  }

  double depth(double x, double y) => x * sinYaw + y * cosYaw;

  void fill(List<Offset> points, Color color) {
    canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);
  }

  /// 바닥과 나란한 납작한 모양입니다.
  void flat(
    List<Offset> shape,
    double x,
    double y,
    double z,
    double angle,
    Color color,
  ) {
    final turn = _turn(0, 0, angle);
    fill([
      for (final p in shape) project(_shift(turn((p.dx, p.dy, 0)), x, y, z)),
    ], color);
  }

  _P3 _shift(_P3 p, double x, double y, double z) =>
      (p.$1 + x, p.$2 + y, p.$3 + z);

  void shadowOf(
    List<Offset> shape,
    double x,
    double y,
    double height,
    double angle,
    double floor,
    double opacity,
  ) {
    final alpha = opacity * (1 - flood);
    if (alpha <= .005) return;
    flat(
      shape,
      x + 5 + height * .25,
      y + 5 + height * .25,
      floor,
      angle,
      style.shadow.withValues(alpha: alpha),
    );
  }

  /// 두께가 있는 판입니다. 윗면 위의 점을 화면 좌표로 바꾸는 함수를 돌려줍니다.
  Offset Function(Offset) slab(
    List<Offset> shape,
    double thickness,
    double x,
    double y,
    double z,
    _Turn turn,
    Color top,
    Color edge,
  ) {
    Offset at(Offset p, double height) => project(
      _shift(
        turn((p.dx, p.dy, height - thickness / 2)),
        x,
        y,
        z + thickness / 2,
      ),
    );
    final up = facing(turn((0, 0, 1))) >= 0;
    final upper = [for (final p in shape) at(p, thickness)];
    final lower = [for (final p in shape) at(p, 0)];
    if (thickness > .2) fill(_hull([...upper, ...lower]), edge);
    fill(up ? upper : lower, top);
    return (p) => at(p, up ? thickness : 0);
  }

  void ring(double radius, double width, Color color) {
    if (width <= .05) return;
    final path = Path();
    for (var i = 0; i < 48; i++) {
      final a = i / 48 * math.pi * 2;
      final p = project((radius * math.cos(a), radius * math.sin(a), 0));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * zoom
        ..color = color,
    );
  }

  //=======================장면==============================
  void background() => canvas.drawRect(
    Offset.zero & size,
    Paint()..color = assembling ? style.keyColor : style.white,
  );

  void world() {
    for (final delay in const [0.0, .12]) {
      final p = _out(_seg(t, StartupIntroSpec.diceLand + delay, .8));
      if (p > 0 && p < 1) {
        ring(20 + 170 * p, 5 * (1 - p), white(.55 * (1 - p)));
      }
    }
    final floor = tablet();
    if (flood > 0) {
      final spread = flood * flood;
      flat(
        _round(2600 * spread, 2300 * spread, _mix(8, 200, flood)),
        0,
        0,
        floor,
        0,
        style.white,
      );
    }
    phones();
    pieces(floor);
  }

  double landing(int i) =>
      StartupIntroSpec.throwAt +
      i * StartupIntroSpec.throwGap +
      StartupIntroSpec.throwTime;

  /// 태블릿을 그리고 윗면 높이를 돌려줍니다.
  double tablet() {
    const spec = StartupIntroSpec.tablet;
    final wide = _back(_seg(t, StartupIntroSpec.tabletOpen, .62), 1.9);
    final tall = _back(_seg(t, StartupIntroSpec.tabletOpen + .1, .62), 1.9);
    final thickness =
        StartupIntroSpec.tabletDepth * _seg(t, .6, .3) * (1 - swirl);
    if (wide <= 0) return thickness;

    var dip = 0.0;
    for (var i = 0; i < _seats.length; i++) {
      dip -= 1.1 * _bump(_seg(t, landing(i), .18));
    }
    final width = _mix(20, spec.width, wide);
    final height = _mix(20, spec.height, tall);
    final body = _round(width, height, StartupIntroSpec.tabletRadius);
    shadowOf(body, 0, 0, 3, 0, 0, .34);
    slab(body, thickness, 0, 0, dip, _turn(0, 0, 0), style.white, side);

    final top = thickness + dip;
    final on = _out(_seg(t, StartupIntroSpec.screenOn, .34));
    if (on > 0) {
      flat(
        _round(
          (width - StartupIntroSpec.tabletBezel) * on,
          (height - StartupIntroSpec.tabletBezel) * on,
          StartupIntroSpec.screenRadius,
        ),
        0,
        0,
        top,
        0,
        style.keyColor,
      );
    }
    for (var i = 0; i < _path.length; i++) {
      final s = _back(_seg(t, StartupIntroSpec.tilesIn + i * .035, .3));
      if (s <= 0) continue;
      const tile = StartupIntroSpec.tile;
      final spot = _path[i];
      flat(
        _round(tile * s, tile * s, StartupIntroSpec.tileRadius),
        spot.dx,
        spot.dy,
        top,
        0,
        tint(StartupIntroSpec.tileTint),
      );
      final lit = _tileGlow(i);
      if (lit > 0) {
        flat(
          _round(tile, tile, StartupIntroSpec.tileRadius),
          spot.dx,
          spot.dy,
          top,
          0,
          white(.85 * lit),
        );
      }
    }
    return thickness;
  }

  /// 말이 막 닿은 칸이 반짝이는 정도입니다.
  double _tileGlow(int tile) {
    var lit = 0.0;
    for (var k = 0; k < _seats.length; k++) {
      double flash(double at) => _seg(t, at, .06) * (1 - _seg(t, at + .1, .4));
      if (_seats[k] == tile) lit = math.max(lit, flash(landing(k)));
      if ((_seats[k] + 1) % _path.length == tile) {
        lit = math.max(lit, flash(StartupIntroSpec.hopAt + .04 + k * .05));
      }
    }
    return lit;
  }

  double _seatRadius(int i) =>
      (i.isOdd
          ? StartupIntroSpec.tablet.width
          : StartupIntroSpec.tablet.height) /
      2;

  _PhonePose _pose(int i) {
    final (barX, barY, seat) = _bars[i];
    final enter = StartupIntroSpec.phonesIn + i * StartupIntroSpec.phoneGap;
    const half = StartupIntroSpec.mark / 2;
    final target = Offset(barX - half, barY - half);
    final arrive = _back(_seg(t, enter, .62), 1.1);
    final nod = _bump(_seg(t, 2 + i * StartupIntroSpec.throwGap, .3));
    final from =
        _seatRadius(i) +
        68 +
        (1 - arrive) * 330 +
        16 * _bump(_seg(t, StartupIntroSpec.pullAt, .5)) -
        nod * 9;
    var to = target.direction / _rad;
    while (to < seat - 180) {
      to += 360;
    }
    while (to > seat + 180) {
      to -= 360;
    }
    final radius = _mix(from, target.distance, swirl);
    final angle = _mix(seat, to, swirl) * _rad;
    return _PhonePose(
      index: i,
      enter: enter,
      x: radius * math.cos(angle),
      y: radius * math.sin(angle),
      z:
          60 * (1 - _out(_seg(t, enter, .6))) +
          20 * _hop(_seg(t, 3.36 + i * .05, .32)) +
          34 * _bump(swirl) * (1 - swirl),
      angle: (seat + 90 * swirl) * _rad,
      nod: nod,
    );
  }

  /// 흰 몸체는 흰 바탕에 묻히고, 키컬러 화면이 로고 막대로 남습니다.
  void phones() {
    final poses =
        [
            for (var i = 0; i < _bars.length; i++) _pose(i),
          ].where((p) => t >= p.enter).toList()
          ..sort((a, b) => depth(a.x, a.y).compareTo(depth(b.x, b.y)));
    const phone = StartupIntroSpec.phone;
    const screen = StartupIntroSpec.phoneScreen;
    const bar = StartupIntroSpec.bar;
    for (final p in poses) {
      final body = _round(
        _mix(phone.width, bar.width + 4, swirl),
        _mix(phone.height, bar.height + 3.6, swirl),
        _mix(13, 11, swirl),
      );
      shadowOf(body, p.x, p.y, p.z, p.angle, 0, .3);
      final at = slab(
        body,
        StartupIntroSpec.phoneDepth * (1 - swirl),
        p.x,
        p.y,
        p.z,
        _turn(0, .16 * p.nod, p.angle),
        style.white,
        side,
      );
      fill(
        _round(
          _mix(screen.width, bar.width, swirl),
          _mix(screen.height, bar.height, swirl),
          _mix(9, StartupIntroSpec.barRadius, swirl),
        ).map(at).toList(),
        style.keyColor,
      );
      _face(p, at);
    }
  }

  /// 휴대폰 화면의 눈입니다. 다 같이 움직일 때는 웃습니다.
  void _face(_PhonePose p, Offset Function(Offset) at) {
    final open = _back(_seg(t, p.enter + .42, .28)) * (1 - _seg(t, 3.84, .16));
    if (open <= .02) return;
    final blink =
        1 - _bump(_seg(t, 2 + p.index * StartupIntroSpec.throwGap, .16));
    final smiling = t >= StartupIntroSpec.joyAt + .05;
    for (final eye in const [-10.0, 10.0]) {
      if (!smiling) {
        fill([
          for (final q in _round(
            17 * open * math.max(.12, blink),
            7.5 * open,
            4,
          ))
            at(Offset(q.dx + 6, q.dy + eye)),
        ], style.white);
        continue;
      }
      final path = Path();
      for (var k = 0; k <= 10; k++) {
        final a = k / 10 * math.pi;
        final q = at(
          Offset(11 - 9 * math.sin(a) * open, eye + 6.2 * math.cos(a) * open),
        );
        k == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * zoom * open
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = style.white,
      );
    }
  }

  /// 휴대폰이 던진 말 네 개와 가운데 주사위입니다. 먼 것부터 그립니다.
  void pieces(double floor) {
    final left = 1 - _seg(t, 3.96, .2);
    if (left <= 0) return;
    final items = <(double, VoidCallback)>[
      (0, () => _dice(floor, left)),
      for (var i = 0; i < _seats.length; i++)
        if (t > StartupIntroSpec.throwAt + i * StartupIntroSpec.throwGap)
          _piece(i, floor, left),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final item in items) {
      item.$2();
    }
  }

  static final List<List<Offset>> _pieceShapes = [
    _round(17, 17, 8.5),
    _round(17, 17, 4),
    _hull([
      for (final corner in const [
        Offset(-8, -6.4),
        Offset(-8, 6.4),
        Offset(7.2, 0),
      ])
        for (final p in _round(5, 5, 2.5)) p + corner,
    ]),
    _round(21, 12, 3.5),
  ];

  (double, VoidCallback) _piece(int i, double floor, double left) {
    final start = StartupIntroSpec.throwAt + i * StartupIntroSpec.throwGap;
    final p = _seg(t, start, StartupIntroSpec.throwTime);
    final angle = _bars[i].$3 * _rad;
    final from = _seatRadius(i) + 40;
    final home = _path[_seats[i]];
    final next = _path[(_seats[i] + 1) % _path.length];
    _P3 flight(double q) => (
      _mix(from * math.cos(angle), home.dx, q),
      _mix(from * math.sin(angle), home.dy, q),
      _mix(8, floor, q) + 74 * _hop(q),
    );
    final step = _seg(t, StartupIntroSpec.hopAt + i * .05, .3);
    final spot = Offset.lerp(home, next, _inOut(step))!;
    final (x, y, z) = p < 1
        ? flight(p)
        : (spot.dx, spot.dy, floor + 26 * _hop(step));

    return (
      depth(x, y),
      () {
        if (p < 1) {
          for (var k = 7; k >= 1; k--) {
            final q = p - k * .035;
            if (q <= 0) continue;
            final (tx, ty, tz) = flight(q);
            canvas.drawCircle(
              project((tx, ty, tz + 3)),
              (5 - k * .55) * zoom,
              Paint()..color = white(.5 - k * .06),
            );
          }
        }
        final shape = [for (final q in _pieceShapes[i]) q * left];
        shadowOf(shape, x, y, (z - floor) * .4, angle, floor + .1, .3);
        final squash =
            1 - .35 * _bump(_seg(t, start + StartupIntroSpec.throwTime, .16));
        slab(
          shape,
          7 * squash * left,
          x,
          y,
          z,
          _turn(p < 1 ? math.pi * 2 * _out(p) : 0, 0, angle),
          style.white,
          tint(StartupIntroSpec.pieceSideTint),
        );
      },
    );
  }

  void _dice(double floor, double left) {
    const start = StartupIntroSpec.diceDrop;
    const land = StartupIntroSpec.diceLand;
    final fall = _seg(t, start, land - start);
    final roll = _seg(t, StartupIntroSpec.diceRoll, .44);
    final height =
        420 * (1 - fall * fall) +
        52 * _hop(_seg(t, land, .36)) +
        10 * _hop(_seg(t, land + .36, .2)) +
        40 * _hop(roll);
    final tumble = 1 - _seg(t, start, .78);
    final quarter = _inOut(roll) * math.pi / 2;
    final side = StartupIntroSpec.dice * left;
    final half = side / 2;
    final turn = _turn(
      -tumble * 5 * math.pi / 2 + quarter,
      tumble * 2.4,
      .5 + tumble * 1.4 + quarter,
    );
    shadowOf(
      _round(side, side, 5),
      0,
      0,
      math.min(40, height) * .4,
      .5,
      floor + .1,
      .34 * _seg(t, .25, .27),
    );
    Offset at(_P3 p) => project(_shift(turn(p), 0, 0, height + floor + half));

    final inner = half - 1.6;
    fill(
      _hull([
        for (final z in [-inner, inner])
          for (final v in _round(side, side, 4)) ...[
            at((v.dx, v.dy, z)),
            at((v.dx, z, v.dy)),
            at((z, v.dx, v.dy)),
          ],
      ]),
      tint(StartupIntroSpec.diceSideTint),
    );
    final faces = <(_P3 Function(double, double), _P3, int)>[
      ((u, v) => (u, v, half), (0, 0, 1), 4),
      ((u, v) => (u, v, -half), (0, 0, -1), 1),
      ((u, v) => (half, u, v), (1, 0, 0), 2),
      ((u, v) => (-half, u, v), (-1, 0, 0), 3),
      ((u, v) => (u, half, v), (0, 1, 0), 0),
      ((u, v) => (u, -half, v), (0, -1, 0), 5),
    ];
    for (final (place, normal, pips) in faces) {
      final n = turn(normal);
      if (facing(n) <= .02) continue;
      final shade = n.$3 > .6
          ? 0.0
          : _mix(
              StartupIntroSpec.sideTint,
              StartupIntroSpec.diceSideTint,
              _unit(n.$3 + .5 + n.$1 * .3),
            );
      fill([
        for (final v in _round(side * .96, side * .96, 4.5))
          at(place(v.dx, v.dy)),
      ], tint(shade));
      for (final pip in _pips[pips]) {
        fill([
          for (final q in _round(4.6 * left, 4.6 * left, 2.3))
            at(place(q.dx + pip.dx * left, q.dy + pip.dy * left)),
        ], style.keyColor);
      }
    }
  }

  //=======================로고==============================
  void symbol() {
    const half = StartupIntroSpec.mark / 2;
    const bar = StartupIntroSpec.bar;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(zoom);
    canvas.rotate(style.spinDegrees * _rad);
    final paint = Paint()..color = style.keyColor;
    for (final (x, y, seat) in _bars) {
      final upright = seat % 180 == 0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x - half, y - half),
            width: upright ? bar.height : bar.width,
            height: upright ? bar.width : bar.height,
          ),
          const Radius.circular(StartupIntroSpec.barRadius),
        ),
        paint,
      );
    }
    canvas.restore();
  }

  /// 짧은 시작은 네이티브 시작 화면과 같은 키컬러에서 떠오릅니다.
  void fadeFromKey() {
    if (!style.shortened) return;
    final cover = 1 - _seg(t, StartupIntroSpec.shortStart, .22);
    if (cover <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = style.keyColor.withValues(alpha: cover),
    );
  }

  /// 막대가 맞물리는 순간 퍼지는 짧은 선입니다.
  void lockLines() {
    final p = _seg(t, StartupIntroSpec.lockAt + .02, .42);
    if (p <= 0 || p >= 1) return;
    final from = _mix(100, 150, 1 - math.pow(1 - p, 5).toDouble());
    final to = from + 20 * (1 - p);
    final paint = Paint()
      ..color = style.keyColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5 * zoom * (1 - p);
    for (var i = 0; i < 12; i++) {
      final a = (i * 30 + 15) * _rad;
      final way = Offset(math.cos(a), math.sin(a)) * zoom;
      canvas.drawLine(center + way * from, center + way * to, paint);
    }
  }

  /// 글자가 한 자씩 아래에서 올라옵니다.
  void wordmark() {
    if (t <= StartupIntroSpec.wordAt) return;
    const spec = StartupIntroSpec.wordScale;
    canvas.save();
    canvas.translate(
      lockupLeft + StartupIntroSpec.wordLeft * lockup,
      lockupY + (StartupIntroSpec.wordTop - StartupIntroSpec.mark / 2) * lockup,
    );
    canvas.scale(lockup * spec);
    canvas.clipRect(const Rect.fromLTRB(-12, -6, 306, 103));
    style.korean ? _koreanWord() : _latinWord();
    canvas.restore();
  }

  double _rise(int index, double gap) =>
      116 *
      (1 -
          _back(
            _seg(
              t,
              StartupIntroSpec.wordAt + index * gap,
              StartupIntroSpec.wordTime,
            ),
            1.2,
          ));

  void _koreanWord() {
    final paint = Paint()..color = style.keyColor;
    for (var i = 0; i < _letters.length; i++) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final outline in _letters[i]) {
        path.addPolygon(outline, true);
      }
      canvas.drawPath(
        path.shift(Offset(0, _rise(i, StartupIntroSpec.wordGap))),
        paint,
      );
    }
  }

  void _latinWord() {
    final letters = [
      for (final letter in _latinName.split(''))
        TextPainter(
          text: TextSpan(
            text: letter,
            style: style.latinStyle.copyWith(
              color: style.keyColor,
              fontSize: 96,
              height: 1,
              letterSpacing: 0,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
    ];
    final width = letters.fold<double>(0, (sum, p) => sum + p.width);
    if (width > 290) canvas.scale(290 / width);
    var x = 0.0;
    for (var i = 0; i < letters.length; i++) {
      final letter = letters[i];
      letter.paint(
        canvas,
        Offset(x, (100 - letter.height) / 2 + _rise(i, .04)),
      );
      x += letter.width;
      letter.dispose();
    }
  }

  void topHat() {
    final hat = style.hat;
    if (hat == null || t < StartupIntroSpec.lockAt) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(zoom);
    canvas.translate(-StartupIntroSpec.mark / 2, -StartupIntroSpec.mark / 2);
    hat(canvas, t);
    canvas.restore();
  }
}
