// [sea_painter.dart] 는 바다 무대([SeaWorld])를 위에서 내려다본 그림으로 그리는 파일이다.
//
// 짐꾼·돌·뗏목은 프로토타입의 3D 무대를 찍은 조각(`pieces.webp`)을, 캐릭터는 모든 게임이
// 함께 쓰는 위에서 본 그림([CharacterTopArt])을 씁니다.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/widgets/pieces.dart';
import 'package:game_heavy_thirteen/tablet/src/sea_world.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/tablet/table_camera.dart';

class SeaPainter extends CustomPainter {
  SeaPainter({
    required this.world,
    required this.pieces,
    required this.sea,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final SeaWorld world;
  final ui.Image pieces;
  final ui.Image sea;

  static const _seaPixels = 90.0;
  static final _image = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    final world = this.world, zoom = world.winZoom;
    final hero = world.winner < 0 ? null : world.seats[world.winner];
    final shaking = world.still ? 0.0 : world.shake * .2;
    final camera = TableCamera(
      size,
      zoom: 1 - zoom * .5,
      at: hero == null
          ? Offset.zero
          : Offset(hero.at.dx, hero.at.dy + .5) * zoom,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(
        math.sin(world.time * 71) * shaking * camera.scaleAt(0),
        math.sin(world.time * 83) * shaking * camera.scaleAt(0),
      );
    _paintSea(canvas, camera);
    _paintFoam(canvas, camera);
    if (hero != null) _paintRays(canvas, camera, hero, zoom);
    for (final porter in world.porters) {
      _paintSwirl(canvas, camera, porter);
    }
    for (final porter in world.porters) {
      _paintPorter(canvas, camera, porter);
    }
    _paintWaves(canvas, camera);
    for (final seat in world.seats) {
      _paintPick(canvas, camera, seat);
    }
    for (final seat in world.seats) {
      _paintSeat(canvas, camera, seat);
    }
    _paintDrops(canvas, camera);
    for (final stone in world.flying) {
      _paintStone(canvas, camera, stone, 0);
    }
    if (hero != null) _paintConfetti(canvas, camera, hero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SeaPainter old) =>
      old.world != world || old.pieces != pieces || old.sea != sea;

  // -------------------------------------------------------------- 조각 그리기
  /// 조각을 판 단위 좌표계(1 = 판 한 칸)의 원점에 그립니다.
  void _piece(Canvas canvas, HeavyPiece piece) =>
      canvas.drawImageRect(pieces, piece.source, piece.at & piece.size, _image);

  /// [pivot]을 축으로 [angle]만큼 돌린 조각입니다.
  void _turned(Canvas canvas, HeavyPiece piece, Offset pivot, double angle) {
    canvas
      ..save()
      ..translate(pivot.dx, pivot.dy)
      ..rotate(-angle)
      ..translate(-pivot.dx, -pivot.dy);
    _piece(canvas, piece);
    canvas.restore();
  }

  void _at(
    Canvas canvas,
    TableCamera camera,
    Offset at,
    double y,
    VoidCallback paint, {
    double angle = 0,
    double scale = 1,
  }) {
    final center = camera.project(at.dx, at.dy, y);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(camera.scaleAt(y) * scale)
      ..rotate(angle);
    paint();
    canvas.restore();
  }

  /// 높이 [y]까지 내려간 물체의 진하기입니다. [from]부터 잠기기 시작해 [to]에서 다 잠기면
  /// 바닷물에 비쳐 희미하게만 보입니다.
  static double _sunk(double y, double from, double to) {
    final under = clamp01((from - y) / (from - to));
    final deep = clamp01((-y - 2.6) / 1);
    return (1 - under * .84) * math.max(.35, 1 - deep);
  }

  void _faded(Canvas canvas, double opacity, VoidCallback paint) {
    if (opacity >= .995) return paint();
    if (opacity <= .01) return;
    canvas.saveLayer(
      null,
      Paint()..color = Colors.black.withValues(alpha: opacity),
    );
    paint();
    canvas.restore();
  }

  // -------------------------------------------------------------- 바다
  void _paintSea(Canvas canvas, TableCamera camera) {
    final unit = Size(sea.width / _seaPixels, sea.height / _seaPixels);
    final scale = camera.scaleAt(SeaWorld.seaLevel);
    final need = math.max(
      1.0,
      math.max(
        camera.size.width / (unit.width * scale),
        camera.size.height / (unit.height * scale),
      ),
    );
    final target = Rect.fromCenter(
      center: camera.project(0, 0, SeaWorld.seaLevel),
      width: unit.width * scale * need,
      height: unit.height * scale * need,
    );
    canvas
      ..drawColor(HeavyColors.sea, BlendMode.src)
      ..drawImageRect(
        sea,
        Offset.zero & Size(sea.width.toDouble(), sea.height.toDouble()),
        target,
        _image,
      );
  }

  /// 짐꾼과 뗏목 둘레로 번지는 잔물결입니다.
  void _paintFoam(Canvas canvas, TableCamera camera) {
    void ring(Offset at, double radius, double phase, double dive) {
      final t = world.still ? .3 : (world.time * .22 + phase) % 1;
      final alpha = (1 - t) * .4 * (1 - clamp01(dive * 1.6));
      if (alpha <= .01) return;
      final unit = camera.scaleAt(SeaWorld.seaLevel);
      canvas.drawCircle(
        camera.project(at.dx, at.dy, SeaWorld.seaLevel),
        (radius + .03) * (1 + t * .17) * unit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .06 * unit
          ..color = HeavyColors.foam.withValues(alpha: alpha),
      );
    }

    for (final porter in world.porters) {
      for (var j = 0; j < 2; j++) {
        ring(
          Offset(porter.x, 0),
          2.5 * SeaWorld.porterScale,
          porter.index * .37 + j * .5,
          porter.dive + porter.sink,
        );
      }
    }
    for (final seat in world.seats) {
      for (var j = 0; j < 2; j++) {
        ring(seat.at, 1.24, (seat.index + 3) * .37 + j * .5, seat.dive);
      }
    }
  }

  void _paintWaves(Canvas canvas, TableCamera camera) {
    final unit = camera.scaleAt(SeaWorld.seaLevel);
    for (final wave in world.waves) {
      final t = wave.age / 1.3, radius = wave.radius * (1 + t * wave.grow);
      canvas.drawCircle(
        camera.project(wave.x, wave.z, SeaWorld.seaLevel),
        radius * .97 * unit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * .06 * unit
          ..color = HeavyColors.foam.withValues(alpha: .75 * (1 - t)),
      );
    }
  }

  void _paintDrops(Canvas canvas, TableCamera camera) {
    for (final drop in world.drops) {
      final t = drop.age / drop.life;
      canvas.drawCircle(
        camera.project(drop.x, drop.z, drop.y),
        drop.r * camera.scaleAt(drop.y),
        Paint()
          ..color = (drop.bubble ? HeavyColors.bubble : HeavyColors.foam)
              .withValues(alpha: clamp01(1 - t * t)),
      );
    }
  }

  /// 짐꾼이 가라앉은 자리에 남는 소용돌이입니다.
  void _paintSwirl(Canvas canvas, TableCamera camera, SeaPorter porter) {
    final v = porter.swirl;
    if (v <= .01) return;
    const radius = 3.3 * SeaWorld.porterScale;
    _at(
      canvas,
      camera,
      Offset(porter.x, 0),
      SeaWorld.seaLevel,
      () {
        canvas.drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              radius,
              [
                const Color(0xFF042630).withValues(alpha: .95 * v),
                const Color(0xFF084250).withValues(alpha: .75 * v),
                const Color(0x000C5A68),
              ],
              const [.04, .45, 1],
            ),
        );
        final line = Paint()..style = PaintingStyle.stroke;
        for (var arm = 0; arm < 5; arm++) {
          for (var i = 0; i < 46; i += 2) {
            final fade = 1 - i / 46;
            canvas.drawArc(
              Rect.fromCircle(
                center: Offset.zero,
                radius: (24 + i * 4.5) / 256 * radius,
              ),
              arm / 5 * math.pi * 2 + i * .085,
              .172,
              false,
              line
                ..strokeWidth = (9 - i * .13) / 256 * radius
                ..color = HeavyColors.foam.withValues(alpha: .75 * fade * v),
            );
          }
        }
      },
      angle: -world.time * 4.2,
      scale: .55 + v * .45,
    );
  }

  // -------------------------------------------------------------- 짐꾼
  void _paintPorter(Canvas canvas, TableCamera camera, SeaPorter porter) {
    if (porter.dive >= 1) return;
    final y = porter.height - .35;
    _faded(canvas, _sunk(y, -.8, -1.7), () {
      _at(canvas, camera, Offset(porter.x, 0), y, () {
        // 기울면 위에서 본 폭이 줄고, 등에 진 받침이 기운 쪽으로 밀립니다.
        canvas.scale(math.cos(porter.tiltZ), math.cos(porter.tiltX));
        switch (porter.index) {
          case 0:
            _paintCrab(canvas);
          case 1:
            _paintTurtle(canvas);
          case _:
            _paintWhale(canvas);
        }
        canvas.translate(
          -math.sin(porter.tiltZ) * .55,
          math.sin(porter.tiltX) * .55,
        );
        _paintTray(canvas, porter);
      });
    });
    _faded(canvas, _sunk(y, -1.2, -2.1), () {
      for (final stone in porter.stones) {
        _paintStone(canvas, camera, stone, porter.x, porter: porter);
      }
    });
  }

  double get _t => world.still ? 0 : world.time;

  void _paintCrab(Canvas canvas) {
    const s = SeaWorld.porterScale;
    _piece(canvas, HeavyPieces.crabBody);
    for (final (i, piece, x) in const [
      (0, HeavyPieces.crabClawL, -1.75),
      (1, HeavyPieces.crabClawR, 1.75),
    ]) {
      _turned(
        canvas,
        piece,
        Offset(x * s, -1.35 * s),
        math.sin(_t * 1.6 + i * 2) * .12,
      );
    }
    for (final (i, piece, x) in const [
      (0, HeavyPieces.crabEyeL, -.5),
      (1, HeavyPieces.crabEyeR, .5),
    ]) {
      final angle = math.sin(_t * 1.1 + i * .4) * .12;
      final pivot = Offset(x * s, -2.0 * s);
      _turned(canvas, piece, pivot, angle);
      canvas
        ..save()
        ..translate((x + .5) * s, 0);
      _pupil(canvas, HeavyPieces.crabPupil, (_t * .7 + i * .03) % 2.6 < .08);
      canvas.restore();
    }
  }

  void _paintTurtle(Canvas canvas) {
    const s = SeaWorld.porterScale;
    for (final (i, piece, x, z) in const [
      (0, HeavyPieces.turtleFinA, -1.0, -1.0),
      (1, HeavyPieces.turtleFinB, 1.0, -1.0),
      (2, HeavyPieces.turtleFinC, -1.0, 1.0),
      (3, HeavyPieces.turtleFinD, 1.0, 1.0),
    ]) {
      _turned(
        canvas,
        piece,
        Offset(x * 1.55 * s, z * 1.4 * s),
        math.sin(_t * 1.5 + i * 1.6) * .2 * x,
      );
    }
    canvas
      ..save()
      ..translate(0, -2.1 * s + math.sin(_t * .6) * .06)
      ..rotate(-math.sin(_t * .8) * .16)
      ..translate(0, 2.1 * s);
    _piece(canvas, HeavyPieces.turtleHead);
    final shut = _t * .6 % 2.9 < .09;
    _pupil(canvas, HeavyPieces.turtlePupil, shut);
    canvas.translate(.54 * s, 0);
    _pupil(canvas, HeavyPieces.turtlePupil, shut);
    canvas.restore();
    _piece(canvas, HeavyPieces.turtleBody);
  }

  void _paintWhale(Canvas canvas) {
    const s = SeaWorld.porterScale;
    for (final (piece, x) in const [
      (HeavyPieces.whaleFinL, -1.0),
      (HeavyPieces.whaleFinR, 1.0),
    ]) {
      _turned(
        canvas,
        piece,
        Offset(x * 1.85 * s, .1 * s),
        math.sin(_t * 1.3) * .18 * x,
      );
    }
    _turned(
      canvas,
      HeavyPieces.whaleTail,
      const Offset(0, 1.95 * s),
      math.sin(_t * 1.7) * .12,
    );
    _piece(canvas, HeavyPieces.whaleBody);
    final shut = (_t * .5 + 1) % 2.4 < .08;
    _pupil(canvas, HeavyPieces.whalePupil, shut);
    canvas
      ..save()
      ..translate(2.68 * s, 0);
    _pupil(canvas, HeavyPieces.whalePupil, shut);
    canvas.restore();
    if (world.still) return;
    // 숨구멍에서 물방울이 다섯 갈래로 솟습니다.
    for (var i = 0; i < 5; i++) {
      final q = (_t * .34 + i * .07) % 1;
      if (q >= .28) continue;
      final u = q / .28, a = i / 5 * math.pi * 2;
      canvas.drawCircle(
        Offset(math.cos(a) * u * .5, -2.15 + math.sin(a) * u * .4) * s,
        .1 * s * (1 + u * (1 - u) * .6),
        Paint()..color = const Color(0xFFE6FAFF),
      );
    }
  }

  /// 눈동자입니다. 감으면 가로로 납작해집니다.
  void _pupil(Canvas canvas, HeavyPiece piece, bool shut) {
    if (!shut) return _piece(canvas, piece);
    final rect = piece.at & piece.size;
    canvas.drawImageRect(
      pieces,
      piece.source,
      Rect.fromCenter(center: rect.center, width: rect.width, height: .04),
      _image,
    );
  }

  /// 돌을 올리는 받침과 열세 칸짜리 합 눈금입니다.
  void _paintTray(Canvas canvas, SeaPorter porter) {
    _piece(canvas, HeavyPieces.tray);
    const s = SeaWorld.porterScale, step = math.pi * 2 / 13;
    final rect = Rect.fromCircle(center: Offset.zero, radius: 1.87 * s);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .16 * s;
    for (var i = 0; i < 13; i++) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * step + .035,
        step - .07,
        false,
        paint
          ..color = i < porter.sum
              ? HeavyColors.gauge(porter.sum)
              : i == 12
              ? HeavyColors.gaugeLast
              : HeavyColors.gaugeOff,
      );
    }
  }

  void _paintStone(
    Canvas canvas,
    TableCamera camera,
    SeaStone stone,
    double x, {
    SeaPorter? porter,
  }) {
    final lift = porter == null ? 0.0 : porter.height;
    final tilt = porter == null
        ? Offset.zero
        : Offset(-math.sin(porter.tiltZ), math.sin(porter.tiltX)) *
              (stone.y + .35);
    _at(
      canvas,
      camera,
      Offset(x + stone.x, stone.z) + tilt,
      stone.y + lift,
      () => _piece(canvas, HeavyPieces.stones[stone.weight]),
      angle: stone.angle,
    );
  }

  // -------------------------------------------------------------- 자리
  void _paintSeat(Canvas canvas, TableCamera camera, SeaSeat seat) {
    if (seat.dive >= 1) return;
    final t = world.time;
    final bob = world.still ? 0.0 : math.sin(t * 1.4 + seat.phase) * .04;
    final y = -.42 + bob - seat.dive * 3.4;
    _faded(canvas, _sunk(y, -.7, -1.3), () {
      _at(canvas, camera, seat.at, y, () {
        _piece(canvas, HeavyPieces.raft);
        if (seat.glow > .01) {
          canvas.drawCircle(
            Offset.zero,
            1.055,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = .13
              ..color = HeavyColors.gold.withValues(alpha: clamp01(seat.glow)),
          );
        }
      });
      _paintCharacter(canvas, camera, seat, y);
    });
  }

  void _paintCharacter(
    Canvas canvas,
    TableCamera camera,
    SeaSeat seat,
    double y,
  ) {
    final world = this.world, t = world.time;
    final won = seat.index == world.winner;
    final hop = clamp01((t - seat.hopAt) / .55);
    final air = hop > 0 && hop < 1 ? 4 * hop * (1 - hop) : 0.0;
    final since = t - seat.sadAt;
    final sad = since >= 0 && since < 1.6
        ? math.min(1.0, (1.6 - since) * 2)
        : 0.0;
    final idle = world.still ? 0.0 : math.sin(t * 2 + seat.phase);
    final blinking = clamp01((t - seat.blinkFrom) / .17) < 1;
    // 이긴 사람은 화면을 보는 사람 쪽으로 돌아섭니다.
    final outward = math.atan2(seat.out.dy, seat.out.dx);
    final turn = won ? _shortest(outward, -math.pi / 2) * world.winZoom : 0.0;
    final up = outward + turn;
    final foot = Offset.lerp(
      seat.at - seat.out * .74,
      seat.at + const Offset(0, .8),
      won ? world.winZoom : 0,
    )!;
    final height = y + .7 + air * seat.hopHeight;
    final unit = camera.scaleAt(height);
    final mood = world.moods.moodOf(
      seat.uid,
      t,
      idle: !world.still && !won && world.winner < 0,
    );
    final shake = mood?.shake ?? 0;
    canvas.drawOval(
      Rect.fromCenter(
        center: camera.project(
          seat.at.dx + .12 + air * .3,
          seat.at.dy - .1 - air * .3,
          y,
        ),
        width: 1.5 * camera.scaleAt(y) * seat.scale,
        height: 1.6 * camera.scaleAt(y) * seat.scale,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, .16 * unit),
    );
    CharacterTopArt.instance.paint(
      canvas,
      characterId: seat.characterId,
      foot:
          camera.project(foot.dx, foot.dy, height) +
          Offset(math.sin(t * 47), math.cos(t * 53)) * (shake * unit * 3),
      unit: unit * .92,
      up: up,
      lean: idle * .035 + sad * math.sin(t * 26) * .05,
      stretch: idle * .012 - sad * .12 + air * .06,
      scale: seat.scale * (1 + air * .04),
      blink: blinking || sad > .3,
      mood: mood,
    );
  }

  static double _shortest(double from, double to) {
    var d = (to - from) % (math.pi * 2);
    if (d > math.pi) d -= math.pi * 2;
    return d;
  }

  /// 고른 칩과 돌입니다. 공개 전에는 보라 조개로 덮어 둡니다.
  void _paintPick(Canvas canvas, TableCamera camera, SeaSeat seat) {
    final bob = world.still
        ? 0.0
        : math.sin(world.time * 1.4 + seat.phase + .6) * .03;
    if (seat.chip case final chip?) {
      _at(
        canvas,
        camera,
        seat.trayAt,
        -.36 + bob,
        () => _piece(canvas, HeavyPieces.mats[chip]),
      );
    }
    if (seat.stone case final stone?) {
      _at(
        canvas,
        camera,
        seat.trayAt,
        -.2 + bob + stone.radius,
        () => _piece(canvas, HeavyPieces.stones[stone.weight]),
        angle: stone.angle,
      );
    }
    if (seat.lid <= 0) return;
    _faded(canvas, 1 - seat.lidLift, () {
      _at(
        canvas,
        camera,
        seat.trayAt,
        -.2 + bob + seat.lidLift * 2.2,
        () => _piece(canvas, HeavyPieces.shell),
        angle: seat.facing,
        scale: seat.lid,
      );
    });
  }

  // -------------------------------------------------------------- 승리
  void _paintRays(
    Canvas canvas,
    TableCamera camera,
    SeaSeat hero,
    double zoom,
  ) {
    const radius = 7.5;
    _at(canvas, camera, hero.at, -.5, () {
      final path = Path();
      for (var i = 0; i < 14; i++) {
        final a = i / 14 * math.pi * 2;
        path
          ..moveTo(0, 0)
          ..arcTo(
            Rect.fromCircle(center: Offset.zero, radius: radius),
            a,
            math.pi / 14,
            false,
          )
          ..close();
      }
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            radius,
            [
              const Color(0xFFFFD66B).withValues(alpha: .57 * zoom),
              const Color(0xFFFFD66B).withValues(alpha: .36 * zoom),
              const Color(0x00FFD66B),
            ],
            const [.08, .45, 1],
          ),
      );
    }, angle: world.still ? 0 : -world.time * .16);
  }

  void _paintConfetti(Canvas canvas, TableCamera camera, SeaSeat hero) {
    final since = world.time - world.winAt;
    if (since < .25 || world.still) return;
    for (final piece in world.confetti) {
      final q = (piece.from + since * piece.speed) % 1;
      final y = 5 * (1 - q) - .2;
      final size = camera.scaleAt(y) * math.min(1, math.min(q, 1 - q) * 8);
      final center = camera.project(
        hero.at.dx + piece.x,
        hero.at.dy + piece.z,
        y,
      );
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(since * piece.spin * .7 + piece.angle)
        ..scale(size, size * math.cos(since * piece.spin + piece.angle).abs())
        ..drawRect(
          const Rect.fromLTWH(-.065, -.1, .13, .2),
          Paint()..color = piece.color,
        )
        ..restore();
    }
  }
}
