import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/render.dart';
import 'package:game_yut/src/hanok/stage.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/view.dart';

/// 태블릿 가운데 놓이는 윷판입니다(연못 또는 나무). [stage]의 장면을 그대로 그립니다.
class YutYard extends StatefulWidget {
  const YutYard({super.key, required this.stage, required this.game});
  final YardStage stage;
  final YutGameView game;

  @override
  State<YutYard> createState() => _YutYardState();
}

class _YutYardState extends State<YutYard> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  static const _idleStep = 1 / 20;
  Duration _last = Duration.zero;
  bool _idle = false;
  YardArt? _art;
  List<StickSkin> _skins = const [];
  String _paintedFor = '';

  @override
  void initState() {
    super.initState();
    widget.stage.addListener(_wake);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.stage.reduceMotion = MediaQuery.disableAnimationsOf(context);
    _receive();
  }

  @override
  void didUpdateWidget(YutYard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage != widget.stage) {
      oldWidget.stage.removeListener(_wake);
      widget.stage.addListener(_wake);
    }
    _receive();
  }

  void _receive() {
    // build 도중에 다른 위젯을 다시 그리게 하지 않도록 한 박자 늦춥니다.
    scheduleMicrotask(() {
      if (!mounted) return;
      widget.stage.receive(widget.game);
      _wake();
      unawaited(_paintAssets());
    });
  }

  void _wake() {
    if (!mounted) return;
    _idle = false;
    if (_ticker.isActive) return;
    _last = Duration.zero;
    unawaited(_ticker.start());
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    // 캐릭터가 숨만 쉴 때는 가볍게 드문드문 그립니다.
    if (_idle && dt < _idleStep) {
      _last = now - Duration(microseconds: (dt * 1e6).round());
      return;
    }
    _idle = !widget.stage.tick(dt);
    if (_idle && !widget.stage.idles) _ticker.stop();
  }

  /// 앉은 사람이 바뀔 때만 판과 윷 그림을 다시 읽습니다.
  Future<void> _paintAssets() async {
    final game = widget.game, look = widget.stage.look;
    if (!game.loaded || game.players.isEmpty) return;
    final seats = game.seated;
    final key =
        '${game.gameId}:${seats.map((p) => '${p.uid}/${p.team}').join(',')}';
    if (key == _paintedFor) return;
    _paintedFor = key;
    CharacterTopArt.instance.preload([for (final p in seats) p.characterId]);
    final art = await YardArt.load(look, corners: widget.stage.corners);
    final skins = <StickSkin>[
      for (var i = 0; i < 4; i++)
        await StickSkin.load(
          look,
          team: seats.elementAtOrNull(i)?.team,
          backDo: i == 0,
        ),
    ];
    if (!mounted) {
      art.dispose();
      for (final skin in skins) {
        skin.dispose();
      }
      return;
    }
    final oldArt = _art, oldSkins = _skins;
    setState(() {
      _art = art;
      _skins = skins;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldArt?.dispose();
      for (final skin in oldSkins) {
        skin.dispose();
      }
    });
  }

  @override
  void dispose() {
    widget.stage.removeListener(_wake);
    _ticker.dispose();
    _art?.dispose();
    for (final skin in _skins) {
      skin.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _YardPainter(widget.stage, _art, _skins),
    ),
  );
}

/// 이름표 위에 겹쳐 그리는 말입니다. 말이 뛰어올라도 이름표에 가리지 않습니다.
class YutYardPieces extends StatelessWidget {
  const YutYardPieces({super.key, required this.stage});
  final YardStage stage;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _PiecePainter(stage)),
    ),
  );
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.stage)
    : super(repaint: Listenable.merge([stage, CharacterTopArt.instance]));
  final YardStage stage;

  @override
  void paint(Canvas canvas, Size size) {
    if (!stage.piecesOnTop || size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _jolt(canvas, stage, size);
    final camera = YardCamera.board(size, null, 0, far: stage.look.far);
    _paintPieces(canvas, camera, stage, stage.shown!);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PiecePainter old) => old.stage != stage;
}

/// 잡았을 때 판이 흔들리는 만큼 그림을 옮깁니다.
void _jolt(Canvas canvas, YardStage stage, Size size) {
  if (stage.jolt <= 0) return;
  final k = stage.jolt * stage.jolt * size.height * .012;
  canvas.translate(
    math.sin(stage.clock * 71) * k,
    math.cos(stage.clock * 63) * k,
  );
}

class _YardPainter extends CustomPainter {
  _YardPainter(this.stage, this.art, this.skins)
    : super(repaint: Listenable.merge([stage, CharacterTopArt.instance]));
  final YardStage stage;
  final YardArt? art;
  final List<StickSkin> skins;

  static final _sun = const V3(-5, 15, -4.5).unit;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = stage.look.back);
    final game = stage.shown, art = this.art;
    if (game == null || art == null || size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _jolt(canvas, stage, size);
    final motion = stage.motion, t = stage.throwTime;
    final camera = YardCamera.board(size, motion, t, far: stage.look.far);
    final fate = stage.fate;
    if (fate != null) _focus(canvas, size, camera, fate);
    _onFloor(canvas, camera, () {
      if (stage.opening case final opening? when art.water != null) {
        _rise(canvas, art, opening);
      } else {
        _image(canvas, art.board, _whole);
        _labels(canvas, (_) => 1);
      }
      if (stage.look == YutLook.wood) _trays(canvas, art, game);
      _turnGlow(canvas, game);
      if (fate != null && !fate.heaven) _trap(canvas, fate);
    });
    if (motion != null) _dim(canvas, size, motion, t);
    _choices(canvas, camera, game);
    if (!stage.piecesOnTop) _paintPieces(canvas, camera, stage, game);
    if (fate != null) _paintFate(canvas, camera, fate, game);
    if (stage.celebrating) _celebrate(canvas, size, camera, game);
    if (motion != null) {
      if (art.lotus case final lotus?) _bloom(canvas, camera, lotus, t);
      _throw(canvas, camera, motion, t, game);
    }
    if (stage.opening case final opening? when art.water == null) {
      _night(canvas, size, camera, opening);
    }
    canvas.restore();
  }

  static const _whole = Rect.fromLTRB(
    -YardArt.halfX,
    -YardArt.halfZ,
    YardArt.halfX,
    YardArt.halfZ,
  );

  /// 판 좌표 그대로 바닥에 그립니다.
  static void _onFloor(Canvas canvas, YardCamera camera, VoidCallback draw) {
    canvas
      ..save()
      ..transform(camera.floor(1, 0, 0));
    draw();
    canvas.restore();
  }

  static void _image(
    Canvas canvas,
    ui.Image image,
    Rect to, {
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      to,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.black.withValues(alpha: math.min(1, opacity)),
    );
  }

  /// 칸에 쓰는 글자입니다. [show]는 칸 번호마다 보이는 정도(0~1)입니다.
  void _labels(Canvas canvas, double Function(int node) show) {
    for (final (node, text, color, size) in YutBoardLabels.of(stage.look)) {
      final opacity = show(node);
      if (opacity < 1) continue;
      final (x, z) = YardMap.node(node);
      YutBoardLabels.paint(
        canvas,
        Offset(x, z),
        text,
        color,
        size,
        YardMap.big.contains(node) ? .86 : .66,
      );
    }
  }

  /// 연못에서 칸이 하나씩 물 위로 솟고, 다리와 정자가 이어집니다.
  void _rise(Canvas canvas, YardArt art, YardOpening opening) {
    final t = opening.rise;
    _image(canvas, art.water!, _whole);
    double up(double at) => clamp01((t - at) / .75);
    // 칸마다 받침 기둥까지 담는 조각입니다. 기둥은 왼쪽 아래로 뻗어 있습니다.
    Path piece((double, double) at, double radius, double depth) {
      final (x, z) = at;
      final (dx, dz) = YardCamera.lean;
      final path = Path();
      for (var k = 0; k <= 4; k++) {
        path.addOval(
          Rect.fromCircle(
            center: Offset(x - dx * depth * k / 4, z + dz * depth * k / 4),
            radius: radius,
          ),
        );
      }
      return path;
    }

    final parts = <(Path, (double, double), double)>[
      for (var n = 0; n < YutBoard.nodeCount; n++)
        (
          piece(
            YardMap.node(n),
            n == YutBoard.center
                ? 1.3
                : YardMap.big.contains(n)
                ? .8
                : .47,
            1.7,
          ),
          YardMap.node(n),
          YardOpening.nodeAt(n),
        ),
      for (final (seat, spot) in stage.spots.indexed)
        (
          piece(YardMap.waiting(spot, 0, 1), 1.16, 1.4),
          YardMap.waiting(spot, 0, 1),
          YardOpening.homeAt(seat),
        ),
    ];
    final bridges = smooth((t - YardOpening.bridgesAt) / 1.6);
    if (bridges > 0) {
      canvas.save();
      if (bridges < 1) {
        for (final (path, _, at) in parts) {
          if (up(at) < 1) {
            canvas.clipPath(
              Path.combine(
                PathOperation.difference,
                Path()..addRect(_whole),
                path,
              ),
            );
          }
        }
      }
      _image(canvas, art.board, _whole, opacity: bridges);
      canvas.restore();
    }
    for (final (path, at, start) in parts) {
      final u = up(start);
      if (u <= 0) continue;
      // 끝에서 살짝 더 솟았다가 제자리에 앉습니다.
      final b = u - 1, back = 1 + 2.2 * b * b * b + 1.2 * b * b;
      final depth = 2.2 * (1 - back);
      final (dx, dz) = YardCamera.lean;
      canvas
        ..save()
        ..translate(-dx * depth, dz * depth)
        ..clipPath(path);
      _image(canvas, art.board, _whole, opacity: smooth(u * 2.2));
      canvas.restore();
      final ring = clamp01((t - start - .05) / 1.25);
      if (ring > 0 && ring < 1) {
        canvas.drawCircle(
          Offset(at.$1 - dx * .6, at.$2 + dz * .6),
          .45 + (1 - math.pow(1 - ring, 3)) * .95,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .07
            ..color = HanokColors.ripple.withValues(alpha: .75 * (1 - ring)),
        );
      }
    }
    _labels(canvas, (node) => up(YardOpening.nodeAt(node)));
  }

  /// 나무 윷판에서 말이 기다리는 홈입니다.
  void _trays(Canvas canvas, YardArt art, YutGameView game) {
    for (final player in game.seated) {
      final spot = stage.spotOf(player.uid);
      final (x, z) = YardMap.waiting(spot, 0, 1);
      final image = art.trayOf(player.team);
      canvas
        ..save()
        ..translate(x, z);
      if (spot == 2 || spot == 6) canvas.rotate(math.pi / 2);
      _image(
        canvas,
        image,
        Rect.fromCenter(
          center: Offset.zero,
          width: image.width / YardArt.scale,
          height: image.height / YardArt.scale,
        ),
      );
      canvas.restore();
    }
  }

  /// 차례인 자리의 불빛입니다. 나무 윷판은 홈에 따뜻한 불이 켜지고, 연못은 디딤돌
  /// 아래 물이 팀 색으로 빛납니다.
  void _turnGlow(Canvas canvas, YutGameView game) {
    for (final (seat, spot) in stage.spots.indexed) {
      final v = stage.glow[seat];
      if (v <= .02) continue;
      final (x, z) = YardMap.waiting(spot, 0, 1);
      final pond = stage.look == YutLook.pond;
      final color = pond
          ? HanokTeam.glow(game.seated.elementAtOrNull(seat)?.team)
          : HanokColors.trayLight;
      final pulse = v * (.86 + .14 * math.sin(stage.clock * 3));
      canvas
        ..save()
        ..translate(x, z);
      if (spot == 2 || spot == 6) canvas.rotate(math.pi / 2);
      if (pond) {
        // 돌 위는 밝히지 않고 둘레의 물만 빛납니다.
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(const Rect.fromLTRB(-4, -4, 4, 4))
            ..addOval(
              Rect.fromCenter(center: Offset.zero, width: .98, height: 2.12),
            ),
        );
      }
      canvas.scale(.62, 1);
      const reach = 1.95;
      canvas
        ..drawCircle(
          Offset.zero,
          reach,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.radial(
              Offset.zero,
              reach,
              [
                color.withValues(alpha: (pond ? .95 : .55) * pulse),
                color.withValues(alpha: (pond ? .5 : .28) * pulse),
                color.withValues(alpha: 0),
              ],
              const [0, .55, 1],
            ),
        )
        ..restore();
    }
  }

  /// 던질 때 물속에서 연꽃이 피어 윷을 받습니다.
  void _bloom(Canvas canvas, YardCamera camera, ui.Image lotus, double t) {
    final open = smooth((t - .25) / .9);
    final v = open * (1 - smooth(stage.clearing));
    if (v <= 0) return;
    const left = 725 / YardArt.scale - YardArt.halfX;
    const top = 628 / YardArt.scale - YardArt.halfZ;
    const width = 968 / YardArt.scale, height = 566 / YardArt.scale;
    final b = open - 1, pop = 1 + 1.9 * b * b * b + .9 * b * b;
    _onFloor(canvas, camera, () {
      canvas
        ..scale(math.max(.01, pop * (1 - .4 * smooth(stage.clearing))))
        ..rotate((1 - open) * -.7);
      _image(
        canvas,
        lotus,
        const Rect.fromLTWH(left, top, width, height),
        opacity: v * 1.4,
      );
    });
  }

  /// 천국·지옥 장면에서 그 칸으로 다가갑니다. 판 그림 밖이 보이지 않게 멈춥니다.
  void _focus(Canvas canvas, Size size, YardCamera camera, YardFate fate) {
    final k = fate.focus;
    if (k <= 0) return;
    final (x, z) = fate.at;
    final unit = camera.scaleAt(const V3(0, 0, 0));
    final zoom = 1 / mix(1, 1 / fate.zoom, k);
    double within(double at, double half, double edge) {
      final room = math.max(0.0, edge * unit - half / zoom);
      return at.clamp(-room, room);
    }

    final center = size.center(Offset.zero);
    final at = camera.project(V3(x, fate.heaven ? .9 : 0, z)) - center;
    canvas
      ..translate(center.dx, center.dy)
      ..scale(zoom)
      ..translate(
        -within(at.dx * k, center.dx, YardArt.halfX),
        -within(at.dy * k, center.dy, YardArt.halfZ),
      )
      ..translate(-center.dx, -center.dy);
  }

  static const _holeRadius = .5;

  /// 지옥 칸의 발판이 열리고 불길이 올라옵니다.
  void _trap(Canvas canvas, YardFate fate) {
    final open = fate.open;
    if (open <= 0) return;
    final (x, z) = fate.at;
    const radius = _holeRadius;
    canvas
      ..save()
      ..translate(x, z);
    final hole = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..drawCircle(
        Offset.zero,
        radius * 2.6,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(Offset.zero, radius * 2.6, [
            HanokColors.fire.withValues(alpha: .55 * fate.fire),
            HanokColors.fire.withValues(alpha: 0),
          ]),
      )
      ..save()
      ..clipPath(Path()..addOval(hole))
      ..drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: radius * 2 * open,
          height: radius * 2,
        ),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            radius,
            [
              Color.lerp(HanokColors.pit, HanokColors.fireCore, fate.fire)!,
              Color.lerp(HanokColors.pit, HanokColors.fire, fate.fire * .7)!,
              HanokColors.pit,
            ],
            const [0, .5, 1],
          ),
      )
      ..restore()
      ..restore();
  }

  void _paintFate(
    Canvas canvas,
    YardCamera camera,
    YardFate fate,
    YutGameView game,
  ) {
    if (fate.heaven) _beam(canvas, camera, fate);
    for (final (i, piece) in fate.pieces.indexed) {
      final keeper = game.pieceKeeper(piece.owner, piece.id);
      final pose = fate.pose(i);
      if (pose.scale <= 0) continue;
      // 바닥 아래로 내려간 뒤에는 열린 발판 안에서만 보입니다.
      final fallen = pose.position.y < -.2;
      if (fallen) {
        final (x, z) = fate.at;
        final hole = camera.project(V3(x, 0, z));
        canvas
          ..save()
          ..clipPath(
            Path()..addOval(
              Rect.fromCircle(
                center: hole,
                radius: _holeRadius * camera.scaleAt(V3(x, 0, z)),
              ),
            ),
          );
      }
      paintPiece(
        canvas,
        camera,
        pose.position,
        characterId: keeper?.characterId ?? '',
        color: HanokTeam.color(game.teamOfOwner(piece.owner)),
        up: YardCamera.upright + pose.tilt,
        scale: pose.scale,
        mood: stage.moodOf(piece),
      );
      if (fallen) canvas.restore();
    }
    if (!fate.heaven) _flames(canvas, camera, fate);
  }

  /// 하늘에서 천국 칸으로 내려오는 빛기둥과 반짝임입니다.
  void _beam(Canvas canvas, YardCamera camera, YardFate fate) {
    final v = fate.open;
    if (v <= 0) return;
    final (x, z) = fate.at;
    final foot = camera.project(V3(x, 0, z));
    final top = camera.project(V3(x, 9, z));
    final unit = camera.scaleAt(V3(x, 0, z));
    final along = top - foot, length = along.distance;
    final across = Offset(-along.dy, along.dx) / length;
    for (final (width, alpha) in const [(.78, .16), (.5, .2), (.24, .24)]) {
      final w = across * width * unit;
      canvas.drawPath(
        Path()
          ..moveTo(foot.dx - w.dx, foot.dy - w.dy)
          ..lineTo(foot.dx + w.dx, foot.dy + w.dy)
          ..lineTo(top.dx + w.dx * 1.9, top.dy + w.dy * 1.9)
          ..lineTo(top.dx - w.dx * 1.9, top.dy - w.dy * 1.9)
          ..close(),
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(foot, top, [
            HanokColors.beam.withValues(alpha: alpha * v),
            HanokColors.beam.withValues(alpha: alpha * v * .25),
          ]),
      );
    }
    canvas.drawCircle(
      foot,
      1.1 * unit,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(foot, 1.1 * unit, [
          HanokColors.beam.withValues(alpha: .55 * v),
          HanokColors.beam.withValues(alpha: 0),
        ]),
    );
    final random = math.Random(21);
    for (var i = 0; i < 26; i++) {
      final p = random.nextDouble(), off = random.nextDouble() * 2 - 1;
      final q = (p + fate.time * (.25 + random.nextDouble() * .2)) % 1;
      final at = foot + along * (q * .7) + across * (off * .62 * unit);
      canvas.drawCircle(
        at,
        unit * (.025 + random.nextDouble() * .035),
        Paint()
          ..color = Colors.white.withValues(
            alpha: v * math.sin(q * math.pi) * .9,
          ),
      );
    }
  }

  void _flames(Canvas canvas, YardCamera camera, YardFate fate) {
    final v = fate.fire;
    if (v <= 0) return;
    final (x, z) = fate.at;
    final random = math.Random(9);
    for (var i = 0; i < 22; i++) {
      final a = random.nextDouble() * math.pi * 2, r = random.nextDouble() * .4;
      final p = random.nextDouble(), size = .1 + random.nextDouble() * .14;
      final q = (p + fate.time * (1.1 + random.nextDouble() * .7)) % 1;
      final at = V3(x + math.cos(a) * r, q * 1.7, z + math.sin(a) * r);
      canvas.drawCircle(
        camera.project(at),
        size * (1 - q * .8) * camera.scaleAt(at),
        Paint()
          ..blendMode = BlendMode.plus
          ..color = Color.lerp(
            HanokColors.fireCore,
            HanokColors.fire,
            q,
          )!.withValues(alpha: v * (1 - q) * .75),
      );
    }
  }

  /// 윷이 떠 있는 동안 마당을 살짝 어둡게 해 윷에 눈이 가게 합니다.
  void _dim(Canvas canvas, Size size, YutThrow motion, double t) {
    final v = curve(const [
      (0, 0),
      (YutThrow.rise, .16),
      (YutThrow.hang, .18),
      (1.7, .04),
      (2.2, 0),
    ], t);
    if (v > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = HanokColors.shade.withValues(alpha: v),
      );
    }
  }

  /// 고를 수 있는 도착 칸입니다. 휴대폰에서 보는 번호와 같은 색입니다.
  void _choices(Canvas canvas, YardCamera camera, YutGameView game) {
    final options = stage.choices;
    if (options.isEmpty) return;
    canvas
      ..save()
      ..transform(camera.floor(1, 0, 0));
    final pulse = .5 + .5 * math.sin(stage.clock * 5);
    for (final (i, option) in options.indexed) {
      final node = option.goesHome ? 0 : option.end;
      final (x, z) = YardMap.node(node);
      final radius =
          (YardMap.big.contains(node) ? .66 : .47) * (1 + .1 * pulse);
      final paint = Paint()..style = PaintingStyle.stroke;
      canvas
        ..drawCircle(
          Offset(x, z),
          radius,
          paint
            ..color = HanokColors.cream
            ..strokeWidth = .24,
        )
        ..drawCircle(
          Offset(x, z),
          radius,
          paint
            ..color = HanokChoice.of(i).fill
            ..strokeWidth = .14,
        );
    }
    canvas.restore();
  }

  /// 이긴 캐릭터가 가운데로 크게 나오고 색종이가 내립니다.
  void _celebrate(
    Canvas canvas,
    Size size,
    YardCamera camera,
    YutGameView game,
  ) {
    final w = stage.celebration, still = stage.reduceMotion;
    final e = still ? 1.0 : smooth(clamp01(w / .8));
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = HanokColors.winShade.withValues(alpha: .42 * e),
    );
    final centre = camera.project(const V3(0, 0, -.5));
    final reach = size.height * .62;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(still ? 0 : stage.clock * .15);
    final ray = Paint()
      ..shader = ui.Gradient.radial(Offset.zero, reach, [
        HanokColors.winRay.withValues(alpha: .6 * e),
        HanokColors.winRay.withValues(alpha: 0),
      ]);
    for (var i = 0; i < 14; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: reach),
        i / 14 * math.pi * 2,
        math.pi / 14,
        true,
        ray,
      );
    }
    canvas.restore();
    final winners = stage.winners;
    for (final (k, player) in winners.indexed) {
      final x = (k - (winners.length - 1) / 2) * 3.4;
      final v = still ? 1.0 : clamp01((w - .15 - k * .12) / .5), b = v - 1;
      final pop = v <= 0 ? 0.0 : 1 + 2.4 * b * b * b + 1.4 * b * b;
      final f = ((stage.clock + k * .13) % .55) / .55;
      paintPiece(
        canvas,
        camera,
        V3(x, 0, .2),
        characterId: player.characterId,
        color: HanokTeam.color(player.team),
        // 판 위의 말과 달리 결과 글자와 나란히 똑바로 섭니다.
        up: YardCamera.straight,
        jump: still ? 0 : 4 * f * (1 - f) * .8,
        scale: pop * YardPieceSpec.winScale,
        mood: CharacterMood.happy,
      );
    }
    final random = math.Random(77);
    for (var i = 0; i < 110; i++) {
      final x = random.nextDouble(), p = random.nextDouble();
      final speed = .16 + random.nextDouble() * .13;
      final a = random.nextDouble() * 6, turn = 2 + random.nextDouble() * 4;
      final q = (p + (still ? 0 : w * speed)) % 1;
      final fade = math.min(1.0, math.min(q * 8, (1 - q) * 8));
      final show = still ? fade : fade * clamp01((w - .25) * 4);
      if (show <= 0) continue;
      final t = still ? 0.0 : stage.clock;
      canvas
        ..save()
        ..translate(
          x * size.width + math.sin(t * 1.3 + a) * 20,
          q * size.height,
        )
        ..rotate(a + t * turn * .4)
        ..scale(math.cos(t * turn + a), 1)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.height * .014 * show,
            height: size.height * .022 * show,
          ),
          Paint()
            ..color = HanokColors.confetti[i % HanokColors.confetti.length],
        )
        ..restore();
    }
  }

  /// 어두운 마당에 등불이 번지고, 자리마다 제 색 불이 켜집니다.
  void _night(
    Canvas canvas,
    Size size,
    YardCamera camera,
    YardOpening opening,
  ) {
    if (opening.night <= .01) return;
    final unit = size.width / 14.4;
    final flicker =
        1 + math.sin(stage.clock * 11) * .03 + math.sin(stage.clock * 27) * .02;
    final lit = clamp01((opening.time - opening.nightAt - .1) / .5);
    final lamps = <(Offset, double, Color, double)>[
      (
        size.center(Offset.zero),
        opening.radius * unit * flicker,
        HanokColors.lamp,
        lit,
      ),
      for (final (seat, spot) in stage.spots.indexed)
        if (opening.lit[seat] > .01)
          (
            camera.project(_at(YardMap.waiting(spot, 0))),
            unit * 3.3 * opening.lit[seat],
            HanokTeam.color(stage.shown?.seated.elementAtOrNull(seat)?.team),
            opening.lit[seat],
          ),
    ];
    void blobs(BlendMode mode, Color Function(Color) color, double strength) {
      for (final (at, radius, tint, power) in lamps) {
        if (radius < 1 || power <= 0) continue;
        final c = color(tint);
        canvas.drawCircle(
          at,
          radius,
          Paint()
            ..blendMode = mode
            ..shader = ui.Gradient.radial(
              at,
              radius,
              [
                c.withValues(alpha: strength * power),
                c.withValues(alpha: strength * power * .8),
                c.withValues(alpha: 0),
              ],
              const [0, .55, 1],
            ),
        );
      }
    }

    canvas
      ..saveLayer(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: opening.night),
      )
      ..drawColor(HanokColors.night.withValues(alpha: .93), BlendMode.src);
    blobs(BlendMode.dstOut, (_) => Colors.black, .96);
    blobs(BlendMode.srcOver, (tint) => tint, .2);
    canvas.restore();
  }

  static V3 _at((double, double) p) => V3(p.$1, 0, p.$2);

  void _throw(
    Canvas canvas,
    YardCamera camera,
    YutThrow motion,
    double t,
    YutGameView game,
  ) {
    if (skins.length < 4) return;
    final out = stage.clearing;
    // 연못에서는 연꽃 위에 떨어집니다.
    final lift = V3(0, art?.lotus == null ? 0 : .27, 0);
    final poses = <(int, StickPose)>[];
    for (var i = 0; i < 4; i++) {
      var pose = motion.pose(i, t);
      if (out > 0) {
        final (dx, dz) = YardMap.directions[i];
        final e = out * out;
        pose = StickPose(
          V3(
            mix(pose.position.x, dx * 10.5, e),
            pose.position.y + 1.3 * math.sin(clamp01(out) * math.pi / 2),
            mix(pose.position.z, dz * 8, e),
          ),
          pose.rotation * Rot.axisX(out * 3.8),
          pose.height,
        );
      }
      poses.add((
        i,
        StickPose(pose.position + lift, pose.rotation, pose.height),
      ));
    }
    _dust(canvas, camera, motion, t);
    const floor = V3(0, 0, 0), up = V3(0, 1, 0);
    for (final (_, pose) in poses) {
      paintStickShadow(
        canvas,
        camera,
        pose.position,
        pose.rotation,
        light: _sun,
        plane: floor,
        normal: up,
      );
    }
    if (out == 0) {
      for (var i = 0; i < 4; i++) {
        _ribbon(canvas, camera, motion, i, t, game);
      }
    }
    poses.sort(
      (a, b) =>
          camera.depth(b.$2.position).compareTo(camera.depth(a.$2.position)),
    );
    for (final (i, pose) in poses) {
      paintStick(
        canvas,
        camera,
        skins[i],
        pose.position,
        pose.rotation,
        light: _sun,
      );
    }
  }

  /// 날아온 자리를 따라 남는 색 꼬리입니다.
  void _ribbon(
    Canvas canvas,
    YardCamera camera,
    YutThrow motion,
    int i,
    double t,
    YutGameView game,
  ) {
    final land = motion.landsAt(i) + .14;
    if (t < .05 || t > land) return;
    const n = 14;
    final fade = clamp01((land - t) / .16);
    final base = game.strategy && i < game.seated.length
        ? HanokTeam.stick(game.seated[i])
        : HanokTeam.color(game.player(game.turnUid)?.team ?? YutTeam.east);
    final trail = [
      for (var k = 0; k <= n; k++)
        motion.pose(i, math.max(0, t - k * .021)).position,
    ];
    final points = <Offset>[], colors = <Color>[];
    for (var k = 0; k <= n; k++) {
      final velocity = trail[math.max(0, k - 1)] - trail[math.min(n, k + 1)];
      final view = camera.eye - trail[k];
      final across = velocity.cross(view).unit;
      final speed = smooth((velocity.length - .05) / .16);
      final width = .24 * (1 - .7 * k / n) * fade * speed;
      final sway = math.sin(k * .86 - t * 16) * .12 * k / n;
      final alpha = .8 * math.min(1, k / 4) * math.pow(1 - k / n, .9);
      for (final side in const [-1.0, 1.0]) {
        points.add(camera.project(trail[k] + across * (side * width + sway)));
        colors.add(base.withValues(alpha: alpha.toDouble()));
      }
    }
    canvas.drawVertices(
      ui.Vertices(VertexMode.triangleStrip, points, colors: colors),
      BlendMode.dst,
      Paint(),
    );
  }

  Color get _dustColor =>
      stage.look == YutLook.pond ? HanokColors.petal : HanokColors.dust;

  /// 윷이 닿을 때마다 이는 먼지입니다. 연못에서는 꽃잎이 튑니다.
  void _dust(Canvas canvas, YardCamera camera, YutThrow motion, double t) {
    final random = math.Random(motion.seed + 5);
    const life = 1.0;
    for (final hit in motion.hits) {
      final u = t - hit.time;
      for (var k = 0; k < 14; k++) {
        final a = random.nextDouble() * math.pi * 2;
        final speed = .8 + random.nextDouble() * 2.6;
        final up =
            (1.2 + random.nextDouble() * 2.6) * math.sqrt(hit.force / .27);
        final along = (random.nextDouble() - .5) * 2.2;
        final scale = .45 + random.nextDouble() * .9;
        if (u <= 0 || u >= life || hit.force < .05) continue;
        final drag = (1 - math.exp(-2.2 * u)) / 2.2;
        final rest = motion.restAngle(hit.stick);
        final p = V3(
          hit.x + math.cos(rest) * along + math.cos(a) * speed * drag,
          math.max(.05, .1 + up * u - 2.1 * u * u),
          hit.z - math.sin(rest) * along + math.sin(a) * speed * drag,
        );
        canvas.drawCircle(
          camera.project(p),
          .16 * scale * (1 - u * .4) * camera.scaleAt(p),
          Paint()
            ..color = _dustColor.withValues(
              alpha: .55 * (1 - u) * math.min(1, u * 20),
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_YardPainter old) =>
      old.art != art || old.skins != skins || old.stage != stage;
}

/// 보는 쪽(왼쪽 아래)에 얼마나 가까운지입니다. 가까운 말을 나중에 그립니다.
double _front(V3 p) => p.z * YardCamera.lean.$2 - p.x * YardCamera.lean.$1;

/// 판 위와 대기석의 말을 그립니다.
void _paintPieces(
  Canvas canvas,
  YardCamera camera,
  YardStage stage,
  YutGameView game,
) {
  final movable = <String>{};
  final owner = game.turnOwner;
  if (owner != null) {
    for (final option in stage.choices) {
      for (final piece in game.piecesOf(owner)) {
        final picked = option.from < 0
            ? piece.id == option.pieceId
            : piece.onBoard && piece.position == option.from;
        if (picked) movable.add('$owner:${piece.id}');
      }
    }
  }
  final celebrating = stage.celebrating;
  final winners = {
    if (celebrating)
      for (final player in stage.winners) player.uid,
  };
  final list =
      [
        for (final piece in stage.pieces.values)
          if (!piece.hidden && !piece.gone)
            if (!(stage.fate?.pieces.contains(piece) ?? false) &&
                !winners.contains(game.pieceKeeper(piece.owner, piece.id)?.uid))
              piece,
      ]..sort((a, b) {
        final height = a.position.y.compareTo(b.position.y);
        return (a.position.y - b.position.y).abs() > .1
            ? height
            : _front(a.position).compareTo(_front(b.position));
      });
  double scaleOf(YardPiece piece) => piece.leaveAt < 0
      ? piece.size
      : piece.size * (1 - smooth(clamp01((stage.clock - piece.leaveAt) / .4)));
  for (final piece in list) {
    final scale = scaleOf(piece);
    if (scale > .4) {
      paintPieceShadow(canvas, camera, piece.position, scale: scale);
    }
  }
  for (final piece in list) {
    final keeper = game.pieceKeeper(piece.owner, piece.id);
    final lift = movable.contains('${piece.owner}:${piece.id}')
        ? .16 + .08 * math.sin(stage.clock * 5)
        : 0.0;
    final phase = piece.id * 1.7 + (keeper?.seatIndex ?? 0) * 2.3;
    paintPiece(
      canvas,
      camera,
      piece.position + V3(0, lift, 0),
      characterId: keeper?.characterId ?? '',
      color: HanokTeam.color(game.teamOfOwner(piece.owner)),
      jump: piece.jump(stage.clock),
      scale: scaleOf(piece),
      breath: stage.idles ? .02 * math.sin(stage.clock * 2.4 + phase) : 0,
      blink: stage.idles && (stage.clock + phase) % 3.7 < .13,
      mood: stage.moodOf(piece),
    );
  }
}
