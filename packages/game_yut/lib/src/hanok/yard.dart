import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/render.dart';
import 'package:game_yut/src/hanok/stage.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/view.dart';

/// 태블릿 가운데 놓이는 한옥 마당 윷판입니다. [stage]의 장면을 그대로 그립니다.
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
  YardGround? _ground;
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

  /// 앉은 사람이 바뀔 때만 마당과 윷 그림을 다시 만듭니다.
  Future<void> _paintAssets() async {
    final game = widget.game;
    if (!game.loaded || game.players.isEmpty) return;
    YutStartLabel.text = YutCopy.start;
    final seats = game.seated;
    final key =
        '${game.gameId}:${YutCopy.start}:'
        '${seats.map((p) => '${p.uid}/${p.seatIndex}/${p.team}').join(',')}';
    if (key == _paintedFor) return;
    _paintedFor = key;
    CharacterTopArt.instance.preload([for (final p in seats) p.characterId]);
    // 빈 변은 가장 가까운 사람 색이 이어받아, 화면 끝까지 모두 누군가의 자리입니다.
    final spots = YardMap.spotsFor(seats.length, corners: widget.stage.corners);
    Color half(int side, int half) => HanokTeam.color(
      seats.elementAtOrNull(YardMap.seatOfHalf(spots, side, half))?.team,
    );
    final ground = await YardGround.paint(
      bands: [
        for (var side = 0; side < 4; side++) (half(side, 0), half(side, 1)),
      ],
    );
    final skins = <StickSkin>[
      for (var i = 0; i < 4; i++)
        if (game.strategy)
          await StickSkin.paint(
            cap: i < seats.length
                ? HanokTeam.stick(seats[i])
                : HanokColors.stickRed,
          )
        else
          await StickSkin.paint(
            cap: HanokColors.stickRed,
            trim: HanokColors.stickGreen,
            backDo: i == 0,
          ),
    ];
    if (!mounted) {
      ground.dispose();
      for (final skin in skins) {
        skin.dispose();
      }
      return;
    }
    final oldGround = _ground, oldSkins = _skins;
    setState(() {
      _ground = ground;
      _skins = skins;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldGround?.dispose();
      for (final skin in oldSkins) {
        skin.dispose();
      }
    });
  }

  @override
  void dispose() {
    widget.stage.removeListener(_wake);
    _ticker.dispose();
    _ground?.dispose();
    for (final skin in _skins) {
      skin.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _YardPainter(widget.stage, _ground, _skins),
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
    _paintPieces(canvas, YardCamera.board(size, null, 0), stage, stage.shown!);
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
  _YardPainter(this.stage, this.ground, this.skins)
    : super(repaint: Listenable.merge([stage, CharacterTopArt.instance]));
  final YardStage stage;
  final YardGround? ground;
  final List<StickSkin> skins;

  static final _sun = const V3(-5, 15, -4.5).unit;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = HanokColors.sand);
    final game = stage.shown, ground = this.ground;
    if (game == null || ground == null || size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _jolt(canvas, stage, size);
    final motion = stage.motion, t = stage.throwTime;
    final camera = YardCamera.board(size, motion, t);
    ground.draw(canvas, camera);
    _bands(canvas, camera);
    if (motion != null) _dim(canvas, size, motion, t);
    _choices(canvas, camera, game);
    if (!stage.piecesOnTop) _paintPieces(canvas, camera, stage, game);
    if (stage.celebrating) _celebrate(canvas, size, camera, game);
    if (motion != null) _throw(canvas, camera, motion, t, game);
    if (stage.opening case final opening?) {
      _night(canvas, size, camera, opening);
    }
    canvas.restore();
  }

  /// 차례가 아닌 자리는 어두워지고, 차례인 자리에는 금색 띠가 뻗습니다.
  void _bands(Canvas canvas, YardCamera camera) {
    if (stage.calm <= 0 || stage.spots.isEmpty) return;
    canvas
      ..save()
      ..transform(camera.floor(1, 0, 0));
    for (var side = 0; side < 4; side++) {
      for (var half = 0; half < 2; half++) {
        final seat = YardMap.seatOfHalf(stage.spots, side, half);
        final dim = stage.calm * (1 - stage.glow[seat]) * .58;
        if (dim <= 0) continue;
        canvas.drawPath(
          YardGround.bandPath(side, half),
          Paint()..color = HanokColors.bandShade.withValues(alpha: dim),
        );
      }
    }
    for (final (seat, spot) in stage.spots.indexed) {
      final v = stage.glow[seat];
      if (v <= .02) continue;
      final path = _turnLine(spot, v);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = .13;
      canvas
        ..drawPath(
          path.shift(const Offset(0, .035)),
          paint..color = HanokColors.turnShade,
        )
        ..drawPath(path, paint..color = HanokColors.turn);
    }
    canvas.restore();
  }

  /// 자리 한가운데에서 양쪽으로 뻗는 선입니다.
  static Path _turnLine(int spot, double v) {
    const x = YardMap.edgeX, z = YardMap.edgeZ;
    final path = Path();
    if (spot.isEven) {
      switch (spot ~/ 2) {
        case 0 || 2:
          final at = spot == 0 ? x : -x, d = (z - .8) * v;
          path
            ..moveTo(at, -d)
            ..lineTo(at, d);
        default:
          final at = spot == 2 ? z : -z, d = (x - .8) * v;
          path
            ..moveTo(-d, at)
            ..lineTo(d, at);
      }
      return path;
    }
    final cx = spot == 1 || spot == 7 ? x : -x;
    final cz = spot == 1 || spot == 3 ? z : -z;
    return path
      ..moveTo(cx - cx.sign * 4.2 * v, cz)
      ..lineTo(cx, cz)
      ..lineTo(cx, cz - cz.sign * 2.6 * v);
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
        jump: still ? 0 : 4 * f * (1 - f) * .8,
        scale: pop * YardPieceSpec.winScale,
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
      poses.add((i, pose));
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

  /// 윷이 닿을 때마다 이는 흙먼지입니다.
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
            ..color = HanokColors.dust.withValues(
              alpha: .55 * (1 - u) * math.min(1, u * 20),
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_YardPainter old) =>
      old.ground != ground || old.skins != skins || old.stage != stage;
}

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
            if (!winners.contains(game.pieceKeeper(piece.owner, piece.id)?.uid))
              piece,
      ]..sort((a, b) {
        final height = a.position.y.compareTo(b.position.y);
        return (a.position.y - b.position.y).abs() > .1
            ? height
            : a.position.z.compareTo(b.position.z);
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
      up: YardStage.upOf(stage.spotOf(keeper?.uid)),
      jump: piece.jump(stage.clock),
      scale: scaleOf(piece),
      breath: stage.idles ? .02 * math.sin(stage.clock * 2.4 + phase) : 0,
      blink: stage.idles && (stage.clock + phase) % 3.7 < .13,
    );
  }
}
