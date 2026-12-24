import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/theme.dart';

/// 마당 좌표를 화면 좌표로 옮기는 원근 카메라입니다.
class YardCamera {
  YardCamera._(this.size, this.eye, this._r, this._u, this.forward, this._f);

  factory YardCamera.look({
    required Size size,
    required V3 eye,
    required V3 target,
    required V3 up,
    required double fov,
  }) {
    final f = (target - eye).unit;
    final r = f.cross(up).unit;
    return YardCamera._(
      size,
      eye,
      r,
      r.cross(f),
      f,
      size.height / 2 / math.tan(fov / 2),
    );
  }

  /// 태블릿 판을 내려다보는 카메라입니다. 던지는 동안에는 [motion]을 따라 기울어집니다.
  factory YardCamera.board(Size size, YutThrow? motion, double t) {
    // 시안은 1180×820입니다. 더 좁은 화면에서도 좌우 팀 띠가 잘리지 않게 물러납니다.
    const design = 1180 / 820;
    final aspect = size.width / math.max(1, size.height);
    final far = 1.065 * math.max(1, design / aspect);
    final tilt = motion?.tiltAt(t) ?? 0;
    final look = motion?.lookAt(t) ?? 0;
    final distance = (motion?.distanceAt(t) ?? 13.74) * far;
    final swing = motion?.swingAt(t) ?? 0;
    final (sx, sz) = motion?.shakeAt(t) ?? (0.0, 0.0);
    return YardCamera.look(
      size: size,
      eye: V3(
        math.sin(swing) * math.sin(tilt) * distance +
            math.sin(swing) * 1.2 +
            sx,
        look + math.cos(tilt) * distance,
        math.sin(tilt) * distance + .0001 + sz,
      ),
      target: V3(sx, look, sz),
      up: V3(0, math.sin(tilt), -math.cos(tilt)),
      fov: 40 * math.pi / 180,
    );
  }

  /// 휴대폰 속 윷을 마주 보는 카메라입니다.
  factory YardCamera.phone(Size size, {double distance = 13.2, double y = 0}) =>
      YardCamera.look(
        size: size,
        eye: V3(0, y, distance),
        target: V3(0, y, 0),
        up: const V3(0, 1, 0),
        fov: 34 * math.pi / 180,
      );

  final Size size;
  final V3 eye, _r, _u, forward;
  final double _f;

  double depth(V3 p) => (p - eye).dot(forward);
  double scaleAt(V3 p) => _f / math.max(.1, depth(p));

  Offset project(V3 p) {
    final d = p - eye, w = math.max(.1, d.dot(forward));
    return Offset(
      size.width / 2 + d.dot(_r) / w * _f,
      size.height / 2 - d.dot(_u) / w * _f,
    );
  }

  /// 바닥에 놓인 원이 화면에서 눌려 보이는 비율입니다.
  double get floorSquash => forward.y.abs().clamp(.3, 1);

  /// 바닥([y] 높이)에 펼친 그림을 그대로 원근에 맞추는 변환입니다.
  /// 그림 좌표 (u, v)는 마당의 (u / scale - originX, v / scale - originZ)입니다.
  Float64List floor(
    double scale,
    double originX,
    double originZ, [
    double y = 0,
  ]) {
    final base = V3(-originX, y, -originZ) - eye;
    final cx = size.width / 2, cy = size.height / 2;
    List<double> row(double Function(V3) f) => [
      f(V3(1 / scale, 0, 0)),
      f(V3(0, 0, 1 / scale)),
      f(base),
    ];
    final x = row((p) => cx * p.dot(forward) + _f * p.dot(_r));
    final z = row((p) => cy * p.dot(forward) - _f * p.dot(_u));
    final w = row((p) => p.dot(forward));
    return Float64List.fromList([
      x[0], z[0], 0, w[0], //
      x[1], z[1], 0, w[1],
      0, 0, 1, 0,
      x[2], z[2], 0, w[2],
    ]);
  }
}

/// 윷 하나를 이루는 면입니다. 모든 윷이 함께 씁니다.
class _Mesh {
  _Mesh._(this.points, this.normals, this.uvs, this.indices);

  factory _Mesh.build(int nx, int ny, V3 Function(double s, double v) at) {
    final points = <V3>[], uvs = <double>[], raw = <int>[];
    double along(double u) => u < .09
        ? -1 + .07 * (u / .09)
        : u > .91
        ? 1 - .07 * ((1 - u) / .09)
        : mix(-.93, .93, (u - .09) / .82);
    for (var i = 0; i <= nx; i++) {
      for (var j = 0; j <= ny; j++) {
        points.add(at(along(i / nx), j / ny));
        uvs.addAll([i / nx, j / ny]);
      }
    }
    for (var i = 0; i < nx; i++) {
      for (var j = 0; j < ny; j++) {
        final a = i * (ny + 1) + j, b = a + ny + 1;
        raw.addAll([a, b, a + 1, b, b + 1, a + 1]);
      }
    }
    const centre = V3(0, -.02, 0);
    final normals = List.filled(points.length, const V3(0, 0, 0));
    final indices = <int>[];
    for (var k = 0; k < raw.length; k += 3) {
      var a = raw[k], b = raw[k + 1];
      final c = raw[k + 2];
      var n = (points[b] - points[a]).cross(points[c] - points[a]);
      final middle = (points[a] + points[b] + points[c]) * (1 / 3) - centre;
      if (n.dot(V3(middle.x * .2, middle.y, middle.z)) < 0) {
        (a, b) = (b, a);
        n = n * -1;
      }
      for (final i in [a, b, c]) {
        normals[i] = normals[i] + n;
      }
      indices.addAll([a, b, c]);
    }
    return _Mesh._(points, [for (final n in normals) n.unit], uvs, indices);
  }

  final List<V3> points, normals;
  final List<double> uvs;
  final List<int> indices;

  static final shell = _Mesh.build(34, 14, StickShape.shell);
  static final flat = _Mesh.build(34, 4, StickShape.flat);
}

/// 윷에 입힌 그림입니다. 둥근 면(× 세 개)과 평평한 면(바느질 선)을 코드로 그립니다.
class StickSkin {
  StickSkin._(this._shell, this._flat);

  static Future<StickSkin> paint({
    required Color cap,
    Color? trim,
    bool backDo = false,
  }) async {
    Future<ui.Image> image(
      double w,
      double h,
      void Function(Canvas canvas, Size size) draw,
    ) {
      final recorder = ui.PictureRecorder();
      draw(Canvas(recorder), Size(w, h));
      return recorder.endRecording().toImage(w.toInt(), h.toInt());
    }

    void bands(Canvas canvas, Size size, Color line) {
      final w = size.width, h = size.height, paint = Paint();
      void bar(double from, double to, Color color) {
        paint.color = color;
        canvas.drawRect(Rect.fromLTRB(w * from, 0, w * to, h), paint);
        canvas.drawRect(
          Rect.fromLTRB(w * (1 - to), 0, w * (1 - from), h),
          paint,
        );
      }

      bar(0, .15, cap);
      bar(.088, .112, HanokColors.cream);
      bar(.118, .142, trim ?? cap);
      bar(.15, .162, line);
    }

    final shell = await image(512, 256, (canvas, size) {
      canvas.drawColor(HanokColors.stickRound, BlendMode.src);
      bands(canvas, size, HanokColors.cream);
      final paint = Paint()
        ..color = HanokColors.cream
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round;
      for (final u in const [.31, .5, .69]) {
        final c = Offset(u * size.width, size.height / 2);
        canvas.drawLine(
          c - const Offset(24, 39),
          c + const Offset(24, 39),
          paint,
        );
        canvas.drawLine(
          c - const Offset(-24, 39),
          c + const Offset(-24, 39),
          paint,
        );
      }
    });
    final flat = await image(512, 128, (canvas, size) {
      canvas.drawColor(HanokColors.stickFlat, BlendMode.src);
      final stitch = Paint()
        ..color = HanokColors.stickStitch
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      final box = Rect.fromLTRB(
        size.width * .19,
        size.height * .18,
        size.width * .81,
        size.height * .82,
      );
      void dashes(Offset a, Offset b) {
        final length = (b - a).distance, step = (b - a) / length;
        for (var d = 0.0; d < length; d += 15.5) {
          canvas.drawLine(
            a + step * d,
            a + step * math.min(length, d + 8.5),
            stitch,
          );
        }
      }

      dashes(box.topLeft, box.topRight);
      dashes(box.bottomLeft, box.bottomRight);
      dashes(box.topLeft, box.bottomLeft);
      dashes(box.topRight, box.bottomRight);
      bands(canvas, size, HanokColors.stickRound);
      if (backDo) {
        canvas
          ..translate(size.width / 2, size.height / 2)
          ..scale(1, .77)
          ..drawCircle(Offset.zero, 35, Paint()..color = HanokColors.backDo);
        final arrow = Paint()
          ..color = HanokColors.cream
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(const Offset(18, 0), const Offset(-17, 0), arrow);
        canvas.drawLine(const Offset(-3, -14), const Offset(-18, 0), arrow);
        canvas.drawLine(const Offset(-3, 14), const Offset(-18, 0), arrow);
      }
    });
    return StickSkin._(shell, flat);
  }

  final ui.Image _shell, _flat;

  void dispose() {
    _shell.dispose();
    _flat.dispose();
  }
}

/// 윷 하나를 입체로 그립니다. 빛 계산도 화면마다 똑같이 여기서 합니다.
void paintStick(
  Canvas canvas,
  YardCamera camera,
  StickSkin skin,
  V3 position,
  Rot rotation, {
  required V3 light,
  double scale = 1,
  double brightness = 1,
}) {
  void surface(_Mesh mesh, ui.Image image, {required bool gloss}) {
    final n = mesh.points.length;
    final positions = Float32List(n * 2), uvs = Float32List(n * 2);
    final colors = Int32List(n), shine = Int32List(n);
    for (var i = 0; i < n; i++) {
      final p = rotation.apply(mesh.points[i] * scale) + position;
      final q = camera.project(p);
      positions[i * 2] = q.dx;
      positions[i * 2 + 1] = q.dy;
      uvs[i * 2] = mesh.uvs[i * 2] * image.width;
      uvs[i * 2 + 1] = mesh.uvs[i * 2 + 1] * image.height;
      final normal = rotation.apply(mesh.normals[i]);
      final lit = math.max(0, normal.dot(light));
      final sky = .5 + .5 * normal.y;
      final v = ((.56 + .1 * sky + .4 * lit) * brightness).clamp(0.0, 1.0);
      final c = (v * 255).round();
      final warm = (c * (.94 + .06 * lit)).round();
      colors[i] = 0xFF000000 | c << 16 | c - ((c - warm) ~/ 2) << 8 | warm;
      if (gloss) {
        final view = (camera.eye - p).unit;
        final half = (light + view).unit;
        final s = math.pow(math.max(0, normal.dot(half)), 26) * .5;
        shine[i] = (s * 255).round() << 24 | 0xFFFFFF;
      }
    }
    final front = <int>[];
    for (var k = 0; k < mesh.indices.length; k += 3) {
      final a = mesh.indices[k] * 2;
      final b = mesh.indices[k + 1] * 2, c = mesh.indices[k + 2] * 2;
      final cross =
          (positions[b] - positions[a]) *
              (positions[c + 1] - positions[a + 1]) -
          (positions[b + 1] - positions[a + 1]) * (positions[c] - positions[a]);
      if (cross < 0) front.addAll([a ~/ 2, b ~/ 2, c ~/ 2]);
    }
    if (front.isEmpty) return;
    final indices = Uint16List.fromList(front);
    canvas.drawVertices(
      ui.Vertices.raw(
        VertexMode.triangles,
        positions,
        textureCoordinates: uvs,
        colors: colors,
        indices: indices,
      ),
      BlendMode.modulate,
      Paint()
        ..shader = ImageShader(
          image,
          TileMode.clamp,
          TileMode.clamp,
          _identity,
          filterQuality: FilterQuality.medium,
        ),
    );
    if (gloss) {
      canvas.drawVertices(
        ui.Vertices.raw(
          VertexMode.triangles,
          positions,
          colors: shine,
          indices: indices,
        ),
        BlendMode.dst,
        Paint(),
      );
    }
  }

  surface(_Mesh.shell, skin._shell, gloss: true);
  surface(_Mesh.flat, skin._flat, gloss: false);
}

final _identity = Matrix4.identity().storage;

/// 윷의 그림자를 [plane]에 떨어뜨립니다. 높이 뜰수록 옅고 넓게 번집니다.
void paintStickShadow(
  Canvas canvas,
  YardCamera camera,
  V3 position,
  Rot rotation, {
  required V3 light,
  required V3 plane,
  required V3 normal,
  double scale = 1,
}) {
  final points = <Offset>[];
  final rate = light.dot(normal);
  for (final s in const [-.97, -.8, 0.0, .8, .97]) {
    for (final v in const [0.0, .25, .5, .75, 1.0]) {
      final p = rotation.apply(StickShape.shell(s, v) * scale) + position;
      points.add(camera.project(p - light * ((p - plane).dot(normal) / rate)));
    }
  }
  final height = math.max(0.0, (position - plane).dot(normal) - .3);
  final unit = camera.scaleAt(plane);
  canvas.drawPath(
    _hull(points),
    Paint()
      ..color = HanokColors.shade.withValues(
        alpha: (.42 - height * .035).clamp(.12, .42),
      )
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        unit * (.03 + height * .035),
      ),
  );
}

Path _hull(List<Offset> points) {
  final sorted = [
    ...points,
  ]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  List<Offset> half(Iterable<Offset> source) {
    final out = <Offset>[];
    for (final p in source) {
      while (out.length >= 2) {
        final a = out[out.length - 2], b = out.last;
        if ((b - a).dx * (p - a).dy - (b - a).dy * (p - a).dx > 0) break;
        out.removeLast();
      }
      out.add(p);
    }
    return out..removeLast();
  }

  return Path()..addPolygon([...half(sorted), ...half(sorted.reversed)], true);
}

/// 움직이지 않는 마당 그림입니다. 가운데는 또렷하게, 화면 밖 띠는 가볍게 두 장으로 나눕니다.
class YardGround {
  YardGround._(this._core, this._wide);

  static const _coreX = 7.8, _coreZ = 6.4, _wideX = 17.0, _wideZ = 14.0;
  static const _coreScale = 140.0, _wideScale = 40.0;

  final ui.Image _core, _wide;

  void dispose() {
    _core.dispose();
    _wide.dispose();
  }

  /// [bands]는 변마다 (앞쪽 절반, 뒤쪽 절반) 색입니다.
  static Future<YardGround> paint({required List<(Color, Color)> bands}) async {
    Future<ui.Image> render(double x, double z, double scale) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(scale)
        ..translate(x, z);
      _paintYard(canvas, bands);
      return recorder.endRecording().toImage(
        (x * 2 * scale).round(),
        (z * 2 * scale).round(),
      );
    }

    final wide = await render(_wideX, _wideZ, _wideScale);
    final core = await render(_coreX, _coreZ, _coreScale);
    return YardGround._(core, wide);
  }

  void draw(Canvas canvas, YardCamera camera, {double blur = 0}) {
    void image(ui.Image image, double scale, double x, double z) {
      canvas
        ..save()
        ..transform(camera.floor(scale, x, z))
        ..drawImage(
          image,
          Offset.zero,
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..restore();
    }

    image(_wide, _wideScale, _wideX, _wideZ);
    if (blur < 1) image(_core, _coreScale, _coreX, _coreZ);
  }

  static void _paintYard(Canvas canvas, List<(Color, Color)> bands) {
    final random = math.Random(11);
    double r() => random.nextDouble();
    const yard = Rect.fromLTRB(
      -YardMap.edgeX,
      -YardMap.edgeZ,
      YardMap.edgeX,
      YardMap.edgeZ,
    );
    canvas
      ..drawRect(yard.inflate(.3), Paint()..color = HanokColors.sand)
      ..drawRect(
        yard,
        Paint()
          ..shader = ui.Gradient.radial(Offset.zero, 7, [
            HanokColors.sandLight,
            HanokColors.sandLight.withValues(alpha: 0),
          ]),
      );
    // 빗자루 자국과 모래알
    final broom = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < 1100; i++) {
      final radius = 1 + r() * 7.6;
      broom
        ..color = r() < .5 ? HanokColors.broomLight : HanokColors.broomDark
        ..strokeWidth = .012 + r() * .02;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 2.5,
          height: radius * 1.8,
        ),
        r() * math.pi * 2,
        .05 + r() * .22,
        false,
        broom,
      );
    }
    final grain = Paint();
    for (var i = 0; i < 2600; i++) {
      grain.color = r() < .5 ? HanokColors.grainLight : HanokColors.grainDark;
      canvas.drawCircle(
        Offset((r() - .5) * 14, (r() - .5) * 9.4),
        .008 + r() * .018,
        grain,
      );
    }
    Offset at(int node) {
      final (x, z) = YardMap.node(node);
      return Offset(x, z);
    }

    // 전돌을 깐 길
    for (final (a, b) in const [
      (0, 5),
      (5, 10),
      (10, 15),
      (15, 0),
      (5, 15),
      (10, 0),
    ]) {
      final from = at(a),
          to = at(b),
          count = ((to - from).distance / .36).round();
      for (var i = 0; i < count; i++) {
        final c = Offset.lerp(from, to, (i + .5) / count)!;
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate((to - from).direction)
          ..drawRect(
            const Rect.fromLTWH(-.155, -.1, .33, .25),
            Paint()..color = HanokColors.brickShade,
          )
          ..drawRect(
            const Rect.fromLTWH(-.165, -.125, .32, .24),
            Paint()..color = HanokColors.bricks[random.nextInt(3)],
          )
          ..restore();
      }
    }
    for (var n = 0; n < 29; n++) {
      _paintNode(canvas, n, at(n));
    }
    _paintBands(canvas, bands);
  }

  static void _paintNode(Canvas canvas, int n, Offset c) {
    final big = YardMap.big.contains(n), radius = big ? .56 : .31;
    void disc(double r, Color color, [Offset shift = Offset.zero]) =>
        canvas.drawCircle(c + shift, r, Paint()..color = color);
    void ring(double r, Color color, double width) => canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    disc(radius, HanokColors.stoneShade, const Offset(.03, .07));
    if (!big) {
      disc(radius, HanokColors.stone);
      ring(radius - .045, HanokColors.stoneLine, .03);
      return;
    }
    if (n == 0) {
      disc(radius, HanokColors.start);
      ring(radius - .07, HanokColors.gold, .04);
      final text = TextPainter(
        text: TextSpan(
          text: YutStartLabel.text,
          style: HanokText.body(38, color: HanokColors.cream, height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final fit = .0100 * math.min(1, 80 / text.width);
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..scale(fit);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
      return;
    }
    disc(radius, HanokColors.tile);
    ring(radius - .04, HanokColors.tileLine, .04);
    for (var i = 0; i < 18; i++) {
      disc(
        .031,
        HanokColors.tileDot,
        Offset.fromDirection(i / 18 * math.pi * 2, radius - .117),
      );
    }
    if (n == 15) {
      for (var i = 0; i < 8; i++) {
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate(i / 8 * math.pi * 2)
          ..drawPath(
            Path()
              ..moveTo(.08, 0)
              ..quadraticBezierTo(.2, -.117, .34, 0)
              ..quadraticBezierTo(.2, .117, .08, 0),
            Paint()..color = HanokColors.tileDot,
          )
          ..restore();
      }
      disc(.07, HanokColors.gold);
      return;
    }
    // 지름길 방향 화살표
    final (x, z) = YardMap.node(
      n == 5
          ? 20
          : n == 10
          ? 25
          : 27,
    );
    final arrow = Paint()
      ..color = HanokColors.cream
      ..strokeWidth = .1
      ..strokeCap = StrokeCap.round;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate((Offset(x, z) - c).direction)
      ..drawLine(const Offset(-.265, 0), const Offset(.25, 0), arrow)
      ..drawLine(const Offset(.047, -.21), const Offset(.265, 0), arrow)
      ..drawLine(const Offset(.047, .21), const Offset(.265, 0), arrow)
      ..restore();
  }

  /// 변 하나의 띠를 마당 끝에서 화면 밖까지 잇습니다. [half]는 0 앞쪽, 1 뒤쪽, null 전체입니다.
  static Path bandPath(int side, [int? half]) {
    const out = 10.0;
    final a = side.isOdd ? YardMap.edgeX : YardMap.edgeZ;
    final d = side.isOdd ? YardMap.edgeZ : YardMap.edgeX;
    // 변을 바라보는 방향에서 왼쪽 끝부터 오른쪽 끝까지입니다.
    final near = half == 1 ? 0.0 : -a, far = half == 0 ? 0.0 : a;
    final nearOut = half == 1 ? 0.0 : -a - out;
    final farOut = half == 0 ? 0.0 : a + out;
    final points = [
      Offset(near, d),
      Offset(far, d),
      Offset(farOut, d + out),
      Offset(nearOut, d + out),
    ];
    // 아래(1)를 기준으로 그려 네 변에 돌려 씁니다.
    Offset turn(Offset p) => switch (side) {
      1 => p,
      0 => Offset(p.dy, -p.dx),
      3 => -p,
      _ => Offset(-p.dy, p.dx),
    };
    return Path()..addPolygon(points.map(turn).toList(), true);
  }

  static void _paintBands(Canvas canvas, List<(Color, Color)> bands) {
    // 마당 안쪽으로 드리운 띠 그늘
    canvas.drawRect(
      const Rect.fromLTRB(
        -YardMap.edgeX,
        -YardMap.edgeZ,
        YardMap.edgeX,
        YardMap.edgeZ,
      ),
      Paint()
        ..color = HanokColors.shade.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .22
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .08),
    );
    for (var side = 0; side < 4; side++) {
      final (first, second) = bands[side];
      for (var half = 0; half < 2; half++) {
        final path = bandPath(side, half);
        canvas
          ..drawPath(path, Paint()..color = half == 0 ? first : second)
          ..save()
          ..clipPath(path);
        final lattice = Paint()..color = HanokColors.latticeShade;
        for (var k = -44; k <= 44; k++) {
          final width = k.isEven ? .046 : .033;
          canvas
            ..drawRect(Rect.fromLTWH(k * .425, -18, width, 36), lattice)
            ..drawRect(Rect.fromLTWH(-18, k * .425, 36, width), lattice);
        }
        canvas.restore();
      }
    }
    canvas.drawRect(
      const Rect.fromLTRB(
        -YardMap.edgeX,
        -YardMap.edgeZ,
        YardMap.edgeX,
        YardMap.edgeZ,
      ),
      Paint()
        ..color = HanokColors.cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = .07,
    );
  }
}

/// 출발 칸 글자입니다. 언어가 바뀌면 마당 그림을 다시 그립니다.
abstract final class YutStartLabel {
  static String text = '출발';
}

/// 캐릭터 말입니다. 색 받침 위에 캐릭터가 서 있습니다.
///
/// [jump]는 제자리에서 뛴 높이(0~1), [scale]은 1이 판 위의 크기입니다.
void paintPiece(
  Canvas canvas,
  YardCamera camera,
  V3 position, {
  required String characterId,
  required Color color,
  double jump = 0,
  double scale = 1,
  double breath = 0,
  bool blink = false,
}) {
  if (scale <= 0) return;
  final squash = camera.floorSquash;
  void disc(double y, double radius, Color c, {double? stroke}) {
    final p = position + V3(0, y, 0);
    final unit = camera.scaleAt(p) * scale, r = radius * unit;
    final paint = Paint()..color = c;
    if (stroke != null) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * unit;
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: camera.project(p),
        width: r * 2,
        height: r * 2 * squash,
      ),
      paint,
    );
  }

  final dark = Color.lerp(color, Colors.black, .26)!;
  for (final y in const [.02, .04, .06]) {
    disc(y, .42, dark);
  }
  disc(.085, .41, color);
  disc(.088, .345, HanokColors.cream, stroke: .032);
  final foot = position + V3(0, .1 + jump * .5, .3 * scale);
  final unit = camera.scaleAt(foot);
  if (jump > 0) {
    final ground = position + V3(0, .09, .1);
    canvas.drawOval(
      Rect.fromCenter(
        center: camera.project(ground),
        width: .5 * unit * scale,
        height: .3 * unit * scale,
      ),
      Paint()..color = HanokColors.shade.withValues(alpha: .3 * jump),
    );
  }
  CharacterTopArt.instance.paint(
    canvas,
    characterId: characterId,
    foot: camera.project(foot),
    unit: unit * YardPieceSpec.artScale,
    scale: scale,
    stretch: breath,
    blink: blink,
  );
}

/// 캐릭터 말의 치수입니다.
abstract final class YardPieceSpec {
  /// 판 좌표 1을 캐릭터 그림 좌표 1로 바꾸는 비율입니다. 캐릭터 키가 약 1입니다.
  static const artScale = .34;

  /// 이긴 캐릭터의 크기입니다.
  static const winScale = 3.0;
}

/// 말이 바닥에 남기는 그림자입니다.
void paintPieceShadow(Canvas canvas, YardCamera camera, V3 position) {
  final ground = V3(
    position.x + .1 + position.y * .33,
    0,
    position.z + .1 + position.y * .3,
  );
  final unit = camera.scaleAt(ground);
  canvas.drawOval(
    Rect.fromCenter(
      center: camera.project(ground),
      width: .88 * unit,
      height: .88 * unit * camera.floorSquash,
    ),
    Paint()
      ..color = HanokColors.shade.withValues(
        alpha: (.4 - position.y * .06).clamp(.12, .4),
      )
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        unit * (.03 + position.y * .03),
      ),
  );
}
