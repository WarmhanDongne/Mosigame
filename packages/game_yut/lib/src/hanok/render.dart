import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/theme.dart';

/// 마당 좌표를 화면 좌표로 옮기는 원근 카메라입니다.
class YardCamera {
  YardCamera._(
    this.size,
    this.eye,
    this._r,
    this._u,
    this.forward,
    this._f, [
    this._shift = Offset.zero,
  ]);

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

  /// 태블릿 판을 왼쪽 아래에서 비스듬히 보는 카메라입니다.
  ///
  /// 바닥은 똑바로 내려다본 것처럼 화면에 꽉 차고, 높이가 있는 것만 오른쪽 위로
  /// 섭니다. 평소에는 멀리서 당겨 봐서 어느 자리든 같은 각도로 보이고, 던질 때는
  /// 가까이서 봐서 윷이 크게 솟습니다. 떨어질 때 살짝 흔들립니다.
  factory YardCamera.board(
    Size size,
    YutThrow? motion,
    double t, {
    double far = 1.065,
  }) {
    // 시안은 1180×820입니다. 더 좁은 화면에서도 좌우 자리가 잘리지 않게 물러나고,
    // 아주 넓은 화면에서는 판 그림 바깥이 드러나지 않게 다가갑니다.
    const design = 1180 / 820;
    final aspect = size.width / math.max(1, size.height);
    final tan = math.tan(20 * math.pi / 180);
    final distance = math.min(
      _height * far * math.max(1, design / aspect),
      YardArt.halfX / (aspect * tan),
    );
    final (sx, sz) = motion?.shakeAt(t) ?? (0.0, 0.0);
    final near = motion == null
        ? 0.0
        : smooth(t / .3) * (1 - smooth((t - motion.settle) / .5));
    final height = distance * (1 + (_farView - 1) * (1 - near));
    final unit = size.height / 2 / tan / distance;
    final (leanX, leanZ) = lean;
    return YardCamera._(
      size,
      V3(sx - leanX * height, height, sz + leanZ * height),
      const V3(1, 0, 0),
      const V3(0, 0, -1),
      const V3(0, -1, 0),
      unit * height,
      Offset(-leanX, leanZ) * height * unit,
    );
  }

  static const _height = 13.74;

  /// 왼쪽·아래로 기운 정도입니다. 판 그림([YardArt])도 같은 값으로 뽑았습니다.
  static const lean = (.5, .52);
  static const _farView = 3.0;

  /// 판 위에 선 것이 화면에서 서 있는 방향(라디안)입니다.
  static final double upright = math.atan2(-lean.$2, lean.$1);

  /// 화면에서 똑바로 위입니다. 결과 장면의 주인공이 섭니다.
  static const double straight = -math.pi / 2;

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

  /// 비스듬히 볼 때 바닥이 제자리에 있도록 화면을 옮기는 만큼입니다.
  final Offset _shift;

  double depth(V3 p) => (p - eye).dot(forward);
  double scaleAt(V3 p) => _f / math.max(.1, depth(p));

  Offset project(V3 p) {
    final d = p - eye, w = math.max(.1, d.dot(forward));
    return Offset(
      size.width / 2 + _shift.dx + d.dot(_r) / w * _f,
      size.height / 2 + _shift.dy - d.dot(_u) / w * _f,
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
    final cx = size.width / 2 + _shift.dx, cy = size.height / 2 + _shift.dy;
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

  surface(_Mesh.shell, skin.shell, gloss: true);
  surface(_Mesh.flat, skin.flat, gloss: false);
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

/// 캐릭터 말입니다. 색 받침 위에 캐릭터가 서 있습니다.
///
/// [jump]는 제자리에서 뛴 높이(0~1), [scale]은 1이 판 위의 크기입니다. [up]은 화면에서
/// 머리가 향하는 방향(라디안)입니다.
void paintPiece(
  Canvas canvas,
  YardCamera camera,
  V3 position, {
  required String characterId,
  required Color color,
  double? up,
  double jump = 0,
  double scale = 1,
  double breath = 0,
  bool blink = false,
  CharacterMood? mood,
}) {
  if (scale <= 0) return;
  final head = up ?? YardCamera.upright;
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
  // 높이는 화면에서 [YardCamera.upright] 쪽으로 보이므로, 다른 쪽으로 선 말은 그만큼
  // 바닥에서 옮겨 머리 방향으로 뛰게 합니다.
  final (leanX, leanZ) = YardCamera.lean;
  final rise = jump * .5,
      reach = rise * math.sqrt(leanX * leanX + leanZ * leanZ);
  final foot =
      position +
      V3(
        -math.cos(head) * .3 * scale + math.cos(head) * reach - leanX * rise,
        .1 + rise,
        -math.sin(head) * .3 * scale + math.sin(head) * reach + leanZ * rise,
      );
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
    up: head,
    scale: scale,
    stretch: breath,
    blink: blink,
    mood: mood,
  );
}

/// 말이 바닥에 남기는 그림자입니다.
void paintPieceShadow(
  Canvas canvas,
  YardCamera camera,
  V3 position, {
  double scale = 1,
}) {
  final ground = V3(
    position.x + .1 + position.y * .33,
    0,
    position.z + .1 + position.y * .3,
  );
  final unit = camera.scaleAt(ground);
  canvas.drawOval(
    Rect.fromCenter(
      center: camera.project(ground),
      width: .88 * unit * scale,
      height: .88 * unit * scale * camera.floorSquash,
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
