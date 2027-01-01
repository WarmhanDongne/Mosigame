// [room_painter.dart] 는 취조실 무대([RoomWorld])를 위에서 내려다본 그림으로 그리는 파일이다.
//
// 방은 프로토타입의 3D 무대를 낮과 밤에 한 장씩 찍은 그림이고, 두 장을 겹쳐 해가 뜨고 집니다.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/tablet/table_camera.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';
import 'package:game_mafia/tablet/src/room_world.dart';

class RoomPainter extends CustomPainter {
  RoomPainter({
    required this.world,
    required this.day,
    required this.night,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final RoomWorld world;
  final ui.Image day;
  final ui.Image night;

  /// 방 그림이 담은 넓이(기준 화면 크기)입니다.
  static const _room = Size(1520, 920);

  @override
  void paint(Canvas canvas, Size size) {
    final world = this.world, zoom = world.partyZoom;
    final shaking = world.still ? 0.0 : world.shake * .22;
    final camera = TableCamera(
      size,
      zoom: 1 + zoom * .28,
      at: Offset(0, zoom * 1.6),
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(
        math.sin(world.time * 71) * shaking * camera.scaleAt(0),
        math.sin(world.time * 83 + 1) * shaking * camera.scaleAt(0),
      );
    _paintRoom(canvas, camera);
    _paintSpot(canvas, camera);
    _paintClock(canvas, camera);
    final dark = 1 - _ease(world.day);
    canvas.saveLayer(
      null,
      Paint()
        ..colorFilter = ColorFilter.mode(
          Color.lerp(Colors.white, const Color(0xFF9AA0C8), dark * .9)!,
          BlendMode.modulate,
        ),
    );
    for (final person in world.people) {
      _paintPerson(canvas, camera, person);
    }
    canvas.restore();
    _paintPuffs(canvas, camera);
    _paintLight(canvas, size, dark);
    if (world.party != null) _paintConfetti(canvas, camera);
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomPainter old) =>
      old.world != world || old.day != day || old.night != night;

  static double _ease(double t) => t * t * (3 - 2 * t);

  // -------------------------------------------------------------- 방
  void _paintRoom(Canvas canvas, TableCamera camera) {
    // 방 그림이 화면보다 작으면 조금 키워 빈틈을 없앱니다.
    final unit = camera.scaleAt(0) / (417 / .24008 / 27.2);
    final need = math.max(
      1.0,
      math.max(
        camera.size.width / (_room.width * unit),
        camera.size.height / (_room.height * unit),
      ),
    );
    final target = Rect.fromCenter(
      center: camera.project(0, 0),
      width: _room.width * unit * need,
      height: _room.height * unit * need,
    );
    void draw(ui.Image image, double opacity) => canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      target,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.black.withValues(alpha: opacity),
    );
    canvas.drawColor(MafiaColors.night, BlendMode.src);
    draw(day, 1);
    final dark = 1 - _ease(world.day);
    if (dark <= .002) return;
    draw(night, dark);
    // 책상 등이 조금씩 흔들립니다.
    if (world.still) return;
    final flicker =
        math.sin(world.time * 11) * .03 + math.sin(world.time * 27) * .02;
    final radius = 5.4 * camera.scaleAt(0);
    final center = camera.project(0, 0);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(center, radius, [
          const Color(
            0xFFFFB050,
          ).withValues(alpha: clamp01((.05 + flicker) * dark)),
          const Color(0x00FFB050),
        ]),
    );
  }

  /// 해가 뜰 때의 빛과, 밤에 가장자리를 가리는 어둠입니다.
  void _paintLight(Canvas canvas, Size size, double dark) {
    final rect = Offset.zero & size;
    final edge = mix(.72, 1, dark) * .8;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: .72,
          colors: [
            const Color(0x0006091E),
            const Color(0x0006091E),
            const Color(0xFF06091E).withValues(alpha: edge * mix(.45, 1, dark)),
          ],
          stops: const [0, .55, 1],
          transform: _Stretch(size),
        ).createShader(rect),
    );
    final dawn = math.max(0, 1 - (world.day - .5).abs() * 2.4) * .5;
    if (dawn <= .01) return;
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = LinearGradient(
          begin: const Alignment(-1, -.2),
          end: const Alignment(1, .2),
          colors: [
            const Color(0xFFFFE896).withValues(alpha: .7 * dawn),
            const Color(0xFFFFF0B4).withValues(alpha: .25 * dawn),
            const Color(0x00FFF0B4),
          ],
          stops: const [0, .45, .8],
        ).createShader(rect),
    );
  }

  void _paintSpot(Canvas canvas, TableCamera camera) {
    if (world.spotGlow <= .01 || world.people.isEmpty) return;
    final person = world.people[world.spot < 0 ? 0 : world.spot];
    if (world.spot < 0) return;
    final radius = 2.6 * camera.scaleAt(0);
    final center = camera.project(person.at.dx, person.at.dy);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(center, radius, [
          const Color(
            0xFFFFE2A0,
          ).withValues(alpha: world.spotGlow * mix(.6, .42, world.day)),
          const Color(0x00FFE2A0),
        ]),
    );
  }

  /// 책상 테두리 시계입니다. 12시부터 줄고, 10초부터 붉게 깜박입니다.
  void _paintClock(Canvas canvas, TableCamera camera) {
    final alpha = world.clockOpacity;
    if (alpha <= .01) return;
    const table = .86;
    final unit = camera.scaleAt(.07) * table;
    final center = camera.project(0, 0, .07);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .22 * unit;
    canvas.drawCircle(
      center,
      2.91 * unit,
      ring..color = const Color(0xFF120A0A).withValues(alpha: alpha * .75),
    );
    final hot = world.clockHot;
    final blink = hot && !world.still
        ? .84 + .16 * math.sin(world.time * 8)
        : 1;
    final left = clamp01(world.clockShown);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 2.91 * unit),
      -math.pi / 2,
      -left * math.pi * 2,
      false,
      ring
        ..strokeWidth = .16 * unit
        ..color = (hot ? const Color(0xFFFF4B36) : const Color(0xFFFFC93E))
            .withValues(alpha: alpha * blink),
    );
    final angle = -math.pi / 2 - left * math.pi * 2;
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * (2.91 * unit),
      .15 * unit,
      Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: alpha),
    );
  }

  // -------------------------------------------------------------- 사람
  void _paintPerson(Canvas canvas, TableCamera camera, RoomPerson person) {
    final unit = camera.scaleAt(0), t = world.time;
    final floor = person.at + person.out * (.5 * person.scale);
    if (person.glow > .01) {
      canvas.drawCircle(
        camera.project(floor.dx, floor.dy),
        1.19 * person.scale * unit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .14 * person.scale * unit
          ..color = MafiaColors.gold.withValues(alpha: clamp01(person.glow)),
      );
    }
    if (person.gone > .02) _paintChalk(canvas, camera, person, floor);
    if (person.gone >= .97) return;
    final asleep = !world.waking && person.here && person.costume == null;
    final hop = clamp01((t - person.hopAt) / .55);
    final air = hop > 0 && hop < 1 ? 4 * hop * (1 - hop) : 0.0;
    final idle = world.still
        ? 0.0
        : math.sin(t * (asleep ? 1.1 : 2) + person.phase);
    final height = .7 + air * person.hopHeight;
    final mood = world.moods.moodOf(
      person.uid,
      t,
      idle: !world.still && !asleep && world.party == null,
    );
    final foot = person.at - person.out * (.6 * person.scale);
    final size = camera.scaleAt(height);
    canvas.drawOval(
      Rect.fromCenter(
        center: camera.project(
          person.at.dx + .12 + air * .3,
          person.at.dy - .1 - air * .3,
        ),
        width: 1.6 * unit * person.scale,
        height: 1.7 * unit * person.scale,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .24 * (1 - person.gone))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, .18 * unit),
    );
    final shiver = (mood?.shake ?? 0) * size * 3;
    CharacterTopArt.instance.paint(
      canvas,
      characterId: person.characterId,
      foot:
          camera.project(foot.dx, foot.dy, height) +
          Offset(math.sin(t * 47), math.cos(t * 53)) * shiver,
      unit: size * .96,
      up: math.atan2(person.out.dy, person.out.dx),
      lean: idle * (asleep ? .05 : .03) + person.gone * 1.2,
      stretch: idle * (asleep ? .03 : .012) + air * .07,
      scale: person.scale * (1 - person.gone) * (1 + air * .04),
      opacity: 1 - person.gone,
      blink: clamp01((t - person.blinkFrom) / .17) < 1,
      mood: mood,
      overlay: person.costume == null
          ? null
          : (canvas, cell) => MafiaRoleArt.paintHat(
              canvas,
              person.characterId,
              person.costume!,
              cell,
              top: true,
              grow: _spring((t - person.dressedAt) / .5),
            ),
    );
  }

  /// 모자가 톡 튀어나오듯 씌워집니다.
  static double _spring(double p) {
    if (p >= 1) return 1;
    if (p <= 0) return 0;
    return 1 - math.pow(2, -9 * p) * math.cos(p * 9);
  }

  static final _chalk = () {
    final path = Path()
      ..addArc(
        Rect.fromCircle(center: const Offset(128, 62), radius: 34),
        .75 * math.pi,
        1.5 * math.pi,
      );
    for (final (x, y) in const [
      (196.0, 86.0),
      (208.0, 116.0),
      (162.0, 128.0),
      (182.0, 222.0),
      (148.0, 226.0),
      (128.0, 172.0),
      (104.0, 226.0),
      (72.0, 220.0),
      (94.0, 130.0),
      (50.0, 150.0),
      (40.0, 122.0),
      (100.0, 90.0),
    ]) {
      path.lineTo(x, y);
    }
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 39) {
        dashed.addPath(
          metric.extractPath(at, math.min(at + 24, metric.length)),
          Offset.zero,
        );
      }
    }
    return dashed;
  }();

  /// 탈락한 사람이 서 있던 자리의 분필 윤곽선입니다.
  void _paintChalk(
    Canvas canvas,
    TableCamera camera,
    RoomPerson person,
    Offset floor,
  ) {
    final center = camera.project(floor.dx, floor.dy);
    final side = 2.7 * person.scale * camera.scaleAt(0);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(math.atan2(person.out.dy, person.out.dx) + math.pi / 2)
      ..scale(side / 256)
      ..translate(-128, -128)
      ..drawPath(
        _chalk,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(
            0xFFFFF8EA,
          ).withValues(alpha: clamp01(person.gone) * .95),
      )
      ..restore();
  }

  void _paintPuffs(Canvas canvas, TableCamera camera) {
    for (final puff in world.puffs) {
      final t = puff.age / puff.life;
      canvas.drawCircle(
        camera.project(puff.at.dx, puff.at.dy, .8),
        puff.radius * (1 + t) * camera.scaleAt(.8),
        Paint()..color = puff.color.withValues(alpha: clamp01(1 - t * t)),
      );
    }
  }

  void _paintConfetti(Canvas canvas, TableCamera camera) {
    if (world.still) return;
    final t = world.time;
    for (final piece in world.confetti) {
      final q = (piece.from + t * piece.speed) % 1;
      final y = 5 * (1 - q) - .3;
      final size = camera.scaleAt(y) * math.min(1, math.min(q, 1 - q) * 8);
      final center = camera.project(
        piece.x + math.sin(t * 1.3 + piece.angle) * .3,
        piece.z,
        y,
      );
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(t * piece.spin * .7 + piece.angle)
        ..scale(size, size * math.cos(t * piece.spin + piece.angle).abs())
        ..drawRect(
          const Rect.fromLTWH(-.065, -.1, .13, .2),
          Paint()..color = piece.color,
        )
        ..restore();
    }
  }
}

/// 가장자리 어둠을 화면 비율에 맞춰 타원으로 늘립니다.
class _Stretch extends GradientTransform {
  const _Stretch(this.size);
  final Size size;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final center = bounds.center, wide = size.width / size.height;
    return Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(wide, 1, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }
}
