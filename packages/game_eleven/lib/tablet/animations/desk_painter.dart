// [desk_painter.dart] 는 태블릿 상판을 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Animation] : 바닥층([ElevenDeskBoardPainter])과 움직이는 층([ElevenDeskActorPainter])
//
// 장면([ElevenDeskShow])과 그 장면의 시간에서 자리를 바로 계산한다. 좌표는 1194×834이고,
// '아래 사람 기준' 좌표를 [_seat]으로 돌려 두 사람 것을 같은 식으로 그린다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/character_act.dart';
import 'package:game_eleven/shared/widgets/desk_art.dart';
import 'package:game_eleven/shared/widgets/torch_art.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';

// ============================================================

/// 밝은 나무·어두운 나무 그림을 읽어 두고, 화면을 떠날 때 놓아 줍니다.
class ElevenDeskWood extends ChangeNotifier {
  ElevenDeskWood() {
    _load(ElevenImages.deskCream, (image) => cream = image);
    _load(ElevenImages.deskBrown, (image) => brown = image);
  }

  ui.Image? cream;
  ui.Image? brown;
  final List<VoidCallback> _release = [];
  bool _disposed = false;

  void _load(String asset, ValueChanged<ui.Image> done) {
    final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) {
      if (_disposed) {
        info.dispose();
        return;
      }
      done(info.image);
      _release.add(info.dispose);
      notifyListeners();
    }, onError: (error, _) => debugPrint('ELEVEN 상판 그림을 읽지 못했습니다: $error'));
    stream.addListener(listener);
    _release.add(
      () => scheduleMicrotask(() => stream.removeListener(listener)),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    for (final release in _release) {
      release();
    }
    super.dispose();
  }
}

double _bottomless(double bleed) => ElevenDeskLayout.size.height + bleed;

/// 좌석 기준 좌표를 상판 좌표로 옮깁니다. 위 사람(1)은 가운데를 중심으로 돌립니다.
Offset _seat(int seat, Offset p) => seat == 0
    ? p
    : Offset(
        ElevenDeskLayout.size.width - p.dx,
        ElevenDeskLayout.size.height - p.dy,
      );

/// 머리가 가운데([toCenter] 1)로 향하는지, 바깥(0)으로 향하는지에 따른 방향입니다.
double _up(int seat, double toCenter) =>
    (seat == 0 ? 0 : math.pi) + math.pi / 2 - math.pi * toCenter;

double _turn(int seat) => seat == 0 ? 0 : math.pi;

/// 위에서 내려다본 원근: 옆면이 화면 가운데 쪽으로 보이는 만큼입니다.
Offset _side(Offset center) => (ElevenDeskLayout.center - center) * .0082;

/// 큰 칸이 [round] 자리(소수면 옮겨 가는 중)일 때 [column] 칸의 가운데 x입니다.
double elevenColumnX(int column, double round) {
  var left = ElevenDeskLayout.columnsLeft;
  for (var r = 1; r < column; r++) {
    left += _cell(r, round);
  }
  return left + _cell(column, round) / 2;
}

double _bigness(int column, double round) =>
    (1 - (column - round).abs()).clamp(0.0, 1.0);

double _cell(int column, double round) => ElevenEase.mix(
  ElevenDeskLayout.smallCell,
  ElevenDeskLayout.bigCell,
  _bigness(column, round),
);

double _rowY(int seat, double big) {
  final y = ElevenEase.mix(ElevenDeskLayout.smallY, ElevenDeskLayout.bigY, big);
  return seat == 0 ? y : ElevenDeskLayout.size.height - y;
}

/// 엎은 카드 한 장의 가운데입니다.
Offset elevenDeckCenter(int slot) => Offset(
  ElevenDeskLayout.deckLeft + ElevenDeskLayout.deckPitch * slot,
  ElevenDeskLayout.center.dy,
);

/// 이번 라운드 큰 칸의 자리(좌석별)입니다. 시간 선 위젯이 같은 자리를 씁니다.
Rect elevenBigSlotRect(int seat, int round) => Rect.fromCenter(
  center: Offset(elevenColumnX(round, round.toDouble()), _rowY(seat, 1)),
  width: ElevenDeskLayout.bigTile.width,
  height: ElevenDeskLayout.bigTile.height,
);

/// 밝은 땅입니다. 두 사람의 절반이 따로 바뀌고, 바뀌는 절반마다 물결이 왼쪽에서 오른쪽으로 지나갑니다.
class _Light {
  const _Light(this.from, this.to, this.t);

  final ElevenDeskLight from;
  final ElevenDeskLight to;

  /// 물결이 화면을 지나간 정도(0–1).
  final double t;

  bool get _moving => t > 0 && t < 1;
  bool _changes(int seat) => from.lights(seat) != to.lights(seat);

  /// 밝은 땅의 모양. 없으면 빈 길입니다.
  Path area(double bleed) {
    final whole = _whole(bleed);
    if (!_moving) return _lit(t < 1 ? from : to, whole);
    // 물결이 지나간 왼쪽은 다음 색, 아직 안 지나간 오른쪽은 이전 색이다.
    final passed = _crest(bleed)
      ..lineTo(whole.left, whole.bottom)
      ..lineTo(whole.left, whole.top)
      ..close();
    return Path.combine(
      PathOperation.union,
      Path.combine(PathOperation.intersect, _lit(to, whole), passed),
      Path.combine(PathOperation.difference, _lit(from, whole), passed),
    );
  }

  /// 색이 바뀌는 절반에만 그리는 물결 앞머리. 바뀌는 것이 없으면 null입니다.
  (Path, Rect)? front(double bleed) {
    if (!_moving) return null;
    final whole = _whole(bleed);
    return switch ((_changes(0), _changes(1))) {
      (true, true) => (_crest(bleed), whole),
      (true, false) => (_crest(bleed), _half(0, whole)),
      (false, true) => (_crest(bleed), _half(1, whole)),
      _ => null,
    };
  }

  Path _crest(double bleed) => _crestPath(_waveFront(t, bleed), t, bleed);

  static Rect _whole(double bleed) => Rect.fromLTRB(
    -bleed,
    -bleed,
    ElevenDeskLayout.size.width + bleed,
    _bottomless(bleed),
  );

  static Rect _half(int seat, Rect whole) => seat == 0
      ? Rect.fromLTRB(whole.left, _middle, whole.right, whole.bottom)
      : Rect.fromLTRB(whole.left, whole.top, whole.right, _middle);

  static final double _middle = ElevenDeskLayout.center.dy;

  static Path _lit(ElevenDeskLight light, Rect whole) => switch (light) {
    ElevenDeskLight.bottom => Path()..addRect(_half(0, whole)),
    ElevenDeskLight.top => Path()..addRect(_half(1, whole)),
    ElevenDeskLight.both => Path()..addRect(whole),
    ElevenDeskLight.none => Path(),
  };
}

/// [bounds]에서 밝은 땅을 뺀 나머지입니다.
Path _outside(Path cream, Rect bounds) =>
    Path.combine(PathOperation.difference, Path()..addRect(bounds), cream);

/// 재생 중인 장면을 읽기 쉽게 묶은 값입니다.
class _Moment {
  _Moment(this.show) : beat = show.beat, state = show.state, t = show.beatTime;

  final ElevenDeskShow show;
  final ElevenDeskBeat? beat;
  final ElevenDeskState? state;
  final double t;

  ElevenDeskBeatKind? get kind => beat?.kind;
  double seg(double from, double to) => ElevenEase.seg(t, from, to);

  _Light get light {
    final item = beat;
    if (item == null) {
      final light = state!.light;
      return _Light(light, light, 1);
    }
    final from = item.before.light, to = item.after.light;
    const none = ElevenDeskLight.none;
    switch (item.kind) {
      case ElevenDeskBeatKind.intro:
        return const _Light(none, none, 1);
      case ElevenDeskBeatKind.deal:
        return _Light(none, to, seg(.15, 1));
      case ElevenDeskBeatKind.pick:
        return _Light(
          from,
          to,
          seg(ElevenDeskMotion.pickSettle, ElevenDeskMotion.pickTurn),
        );
      case ElevenDeskBeatKind.reveal:
        return t < ElevenDeskMotion.revealStamp
            // 남은 카드를 쓸어 가는 물결([_sweepLines])과 한 줄로 지나간다.
            ? _Light(
                from,
                none,
                ElevenEase.smooth(seg(0, ElevenDeskMotion.revealWave)),
              )
            : _Light(
                none,
                to,
                seg(
                  ElevenDeskMotion.revealStamp,
                  ElevenDeskMotion.revealStamp + ElevenDeskMotion.turnWave,
                ),
              );
      case ElevenDeskBeatKind.toBoard:
        return _Light(from, to, 1);
      case ElevenDeskBeatKind.push:
        return _Light(
          from,
          to,
          seg(item.length - ElevenDeskMotion.turnWave, item.length),
        );
      case ElevenDeskBeatKind.bump:
        return _Light(from, none, seg(.05, ElevenDeskMotion.bumpWaveEnd));
      case ElevenDeskBeatKind.nextRound:
        return _Light(
          none,
          to,
          seg(
            ElevenDeskMotion.nextRoundWave,
            ElevenDeskMotion.nextRoundWave + ElevenDeskMotion.turnWave,
          ),
        );
      case ElevenDeskBeatKind.end:
        const at = ElevenDeskMotion.endHold + ElevenDeskMotion.endLight;
        return t < at
            ? _Light(from, none, seg(0, ElevenDeskMotion.endHold))
            : _Light(none, to, seg(at, at + ElevenDeskMotion.turnWave));
    }
  }

  /// 인트로에서 불이 켜지는 순간 화면이 잠깐 흔들리는 만큼입니다.
  Offset get shake {
    if (kind != ElevenDeskBeatKind.intro || t < ElevenIntroMotion.lightsOn) {
      return Offset.zero;
    }
    final left =
        1 -
        seg(
          ElevenIntroMotion.lightsOn,
          ElevenIntroMotion.lightsOn + ElevenIntroMotion.shake,
        );
    return Offset(math.sin(t * 71), math.cos(t * 83)) *
        (ElevenDeskLayout.introShake * left);
  }

  /// 큰 칸이 놓인 라운드(옮겨 가는 중이면 소수).
  double get round => kind == ElevenDeskBeatKind.nextRound
      ? state!.round + ElevenEase.smooth(seg(0, ElevenDeskMotion.nextRoundMove))
      : (kind == ElevenDeskBeatKind.toBoard ? beat!.after : state!).round
            .toDouble();

  bool get showsColumns =>
      kind == ElevenDeskBeatKind.toBoard || state!.mode == ElevenDeskMode.board;

  /// 칸이 물결에 새겨진 정도와, 끝날 때 쓸려 나간 정도입니다(0–1, 왼쪽부터).
  double get carved => kind == ElevenDeskBeatKind.toBoard
      ? seg(ElevenDeskMotion.toBoardClear, ElevenDeskMotion.toBoard - .1)
      : 1;
  double get swept => kind == ElevenDeskBeatKind.end
      ? seg(
          ElevenDeskMotion.endHold,
          ElevenDeskMotion.endHold + ElevenDeskMotion.endWave,
        )
      : 0;
}

/// 왼쪽에서 오른쪽으로 지나가는 물결 앞머리의 x입니다.
double _sweepFront(double t, double bleed) =>
    _waveFront(ElevenEase.smooth(t), bleed);

/// 물결에 쓸린 물건의 밀린 거리와 남은 진하기입니다.
(double, double) _swept(double x, double sweep, double bleed) {
  if (sweep <= 0) return (0, 1);
  final past = _sweepFront(sweep, bleed) - x;
  if (past <= 0) return (0, 1);
  return (past * .72, (1 - past / 260).clamp(0.0, 1.0));
}

/// 차례가 바뀔 때 지나가는 물결 앞머리의 x입니다. 시안처럼 일정한 빠르기로 지나갑니다.
double _waveFront(double t, double bleed) => ElevenEase.mix(
  -bleed - _waveMargin,
  ElevenDeskLayout.size.width + bleed + _waveMargin,
  t,
);

/// 물결이 화면 밖에서 시작해 화면 밖에서 끝나는 여유입니다.
const _waveMargin = 160.0;

/// 위에서 아래로 구불구불 이어지는 물결 앞머리입니다.
Path _crestPath(double front, double t, double bleed) {
  final path = Path();
  final bottom = _bottomless(bleed);
  for (var y = -bleed; ; y += 14) {
    final at = math.min(y, bottom);
    final x = front + 15 * math.sin(at / 76 + t * 9) + 6 * math.sin(at / 31);
    y == -bleed ? path.moveTo(x, at) : path.lineTo(x, at);
    if (at >= bottom) return path;
  }
}

/// 나무판, 라운드 칸, 지난 타일, 엎은 카드. 장면이 있을 때만 다시 그립니다.
class ElevenDeskBoardPainter extends CustomPainter {
  ElevenDeskBoardPainter({
    required this.show,
    required this.wood,
    required this.bleed,
    this.timerSeat,
  }) : super(repaint: Listenable.merge([show.board, wood]));

  final ElevenDeskShow show;
  final ElevenDeskWood wood;
  final EdgeInsets bleed;

  /// 시간 선 위젯이 큰 칸을 대신 그리는 좌석입니다.
  final int? timerSeat;

  double get _spread => math.max(bleed.left, bleed.top);

  @override
  void paint(Canvas canvas, Size size) {
    final screen = bleed.inflateRect(Offset.zero & ElevenDeskLayout.size);
    final shake = show.state == null ? Offset.zero : _Moment(show).shake;
    canvas
      ..save()
      ..clipRect(screen)
      ..translate(shake.dx, shake.dy);
    // 흔들려도 가장자리가 비지 않도록 조금 넓게 칠한다.
    final bounds = screen.inflate(ElevenDeskLayout.introShake);
    _plank(canvas, bounds, wood.brown, ElevenDeskColors.brown);
    if (show.state != null) {
      final now = _Moment(show);
      final light = now.light;
      final cream = light.area(_spread);
      canvas
        ..save()
        ..clipPath(cream);
      _plank(canvas, bounds, wood.cream, ElevenDeskColors.cream);
      _marks(canvas, now, onCream: true);
      canvas
        ..restore()
        ..save()
        ..clipPath(_outside(cream, bounds));
      _marks(canvas, now, onCream: false);
      canvas.restore();
      // 공개할 때는 카드를 쓸어 가는 물결([_sweepLines])이 앞머리를 대신 그린다.
      final swept =
          now.kind == ElevenDeskBeatKind.reveal &&
          now.t < ElevenDeskMotion.revealStamp;
      if (light.front(_spread) case (final crest, final side)? when !swept) {
        canvas
          ..save()
          ..clipRect(side);
        _foam(canvas, crest);
        canvas.restore();
      }
      _sweepLines(canvas, now);
      _history(canvas, now);
      _deck(canvas, now);
    }
    canvas.restore();
  }

  void _plank(Canvas canvas, Rect bounds, ui.Image? image, Color fallback) {
    if (image == null) {
      canvas.drawRect(bounds, Paint()..color = fallback);
      return;
    }
    final scale = ElevenDeskLayout.size.width / image.width;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ImageShader(
          image,
          TileMode.mirror,
          TileMode.mirror,
          Matrix4.diagonal3Values(scale, scale, 1).storage,
          filterQuality: FilterQuality.medium,
        ),
    );
  }

  /// 물결 앞머리의 그늘과 거품.
  void _foam(Canvas canvas, Path crest) => canvas
    ..drawPath(
      crest.shift(const Offset(-16, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 40
        ..color = ElevenDeskColors.waveShade.withValues(alpha: .26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15),
    )
    ..drawPath(
      crest,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = ElevenDeskColors.waveFoam.withValues(alpha: .7),
    );

  /// 판을 새기거나 쓸어 가는 물결의 앞머리.
  void _sweepLines(Canvas canvas, _Moment now) {
    final reveal = now.kind == ElevenDeskBeatKind.reveal
        ? now.seg(0, ElevenDeskMotion.revealWave)
        : 0.0;
    final t = now.kind == ElevenDeskBeatKind.toBoard
        ? now.carved
        : now.swept > 0
        ? now.swept
        : reveal;
    if (t <= 0 || t >= 1) return;
    final k = ElevenEase.smooth(t);
    _foam(canvas, _crestPath(_waveFront(k, _spread), k, _spread));
  }

  /// 점선 칸·라운드 숫자·승패 글자. 나무 색에 따라 글자색이 다르다.
  void _marks(Canvas canvas, _Moment now, {required bool onCream}) {
    if (!now.showsColumns) return;
    final state = now.kind == ElevenDeskBeatKind.toBoard
        ? now.beat!.after
        : now.state!;
    final round = now.round;
    final ink = onCream
        ? ElevenDeskColors.inkOnCream
        : ElevenDeskColors.inkOnBrown;
    final win = onCream
        ? ElevenDeskColors.winOnCream
        : ElevenDeskColors.winOnBrown;
    final front = _sweepFront(now.carved, _spread);
    for (var column = 1; column <= elevenMaxRounds; column++) {
      final x = elevenColumnX(column, round);
      if (now.carved < 1 && x > front) continue;
      final (shift, fade) = _swept(x, now.swept, _spread);
      if (fade <= 0) continue;
      final big = _bigness(column, round);
      for (var seat = 0; seat < 2; seat++) {
        // 이번 라운드 기록은 장면보다 먼저 올 수 있어 결과를 보여 준 뒤에만 쓴다.
        final past = column < state.round || state.resultShown
            ? _entry(state, column)
            : null;
        if (past != null) {
          // 방금 끝난 라운드의 글자는 칸이 작아지며 나타난다.
          final fresh =
              now.kind == ElevenDeskBeatKind.nextRound && column == state.round;
          if (column == state.round && !fresh) continue;
          final tie = past.winnerSeat == null;
          final won = past.winnerSeat == seat;
          final y = seat == 0
              ? ElevenDeskLayout.wordY
              : ElevenDeskLayout.size.height - ElevenDeskLayout.wordY;
          ElevenInk.text(
            canvas,
            tie
                ? ElevenScreenCopy.resultDraw
                : won
                ? ElevenScreenCopy.resultWin
                : ElevenScreenCopy.resultLose,
            Offset(x + shift, y),
            ElevenNoirText.number(
              ElevenDeskLayout.wordSize,
              color: won ? win : ink,
              height: 1,
            ),
            rotation: _turn(seat),
            opacity: fade * (fresh ? now.seg(.45, .85) : 1),
          );
          continue;
        }
        if (column < state.round) continue;
        final taken = column == state.round && state.colors[seat] != null;
        if (taken || (timerSeat == seat && column == state.round)) continue;
        _slot(
          canvas,
          Offset(x + shift, _rowY(seat, big)),
          big: big,
          label: '$column',
          ink: ink,
          rotation: _turn(seat),
          opacity: fade,
        );
      }
    }
  }

  static ElevenDeskRound? _entry(ElevenDeskState state, int column) {
    final entry = state.history[column];
    if (entry != null) return entry;
    return column == state.round && state.resultShown
        ? ElevenDeskRound(colors: state.colors, winnerSeat: state.resultSeat)
        : null;
  }

  void _slot(
    Canvas canvas,
    Offset center, {
    required double big,
    required String label,
    required Color ink,
    required double rotation,
    required double opacity,
  }) => paintElevenSlot(
    canvas,
    center,
    big: big,
    label: label,
    ink: ink,
    rotation: rotation,
    opacity: opacity,
  );

  void _history(Canvas canvas, _Moment now) {
    if (!now.showsColumns || now.kind == ElevenDeskBeatKind.toBoard) return;
    final state = now.state!;
    for (var column = 1; column < state.round; column++) {
      final entry = state.history[column];
      if (entry == null) continue;
      final x = elevenColumnX(column, now.round);
      final (shift, fade) = _swept(x, now.swept, _spread);
      for (var seat = 0; seat < 2; seat++) {
        final color = entry.colors[seat];
        if (color == null) continue;
        final center = Offset(x + shift, _rowY(seat, 0));
        ElevenTileArt.paint(
          canvas,
          center: center,
          size: ElevenDeskLayout.smallTile,
          color: color,
          side: _side(center),
          rotation: shift * .0016,
          opacity: fade,
        );
      }
    }
  }

  void _deck(Canvas canvas, _Moment now) {
    final state = now.state!;
    if (state.mode != ElevenDeskMode.draw ||
        now.kind == ElevenDeskBeatKind.toBoard) {
      return;
    }
    final revealed = state.values.any((value) => value != null);
    if (revealed) return;
    final sweep = now.kind == ElevenDeskBeatKind.reveal
        ? now.seg(0, ElevenDeskMotion.revealWave)
        : 0.0;
    if (sweep >= 1) return;
    // 인트로 동안에는 가운데 더미로 쌓여 있다가 펼쳐진다. 펼쳐지는 동안에는 왼쪽 카드가 더미 위에 있다.
    for (var slot = elevenDrawSlotCount - 1; slot >= 0; slot--) {
      if (state.picks.contains(slot)) continue;
      if (now.kind == ElevenDeskBeatKind.pick &&
          now.beat!.after.picks.contains(slot)) {
        continue;
      }
      final home = elevenDeckCenter(slot);
      final (shift, fade) = _swept(home.dx, sweep, _spread);
      if (fade <= 0) continue;
      final out = (slot - elevenDrawSlotCount ~/ 2).abs();
      final spread = switch (now.kind) {
        ElevenDeskBeatKind.intro => 0.0,
        ElevenDeskBeatKind.deal => ElevenEase.smooth(
          now.seg(.1 + out * .03, .65 + out * .05),
        ),
        _ => 1.0,
      };
      final center =
          Offset.lerp(ElevenDeskLayout.center, home, spread)! +
          Offset(shift, 0);
      ElevenTileArt.paint(
        canvas,
        center: center,
        size: ElevenDeskLayout.deckTile,
        side: _side(center),
        rotation: shift * .0022,
        lift: ElevenEase.hump(spread) * .5,
        opacity: fade,
      );
    }
  }

  @override
  bool shouldRepaint(ElevenDeskBoardPainter old) =>
      old.show != show ||
      old.wood != wood ||
      old.bleed != bleed ||
      old.timerSeat != timerSeat;
}

/// 점선 칸 하나와 라운드 숫자(또는 남은 초)입니다.
void paintElevenSlot(
  Canvas canvas,
  Offset center, {
  required double big,
  required String label,
  required Color ink,
  double rotation = 0,
  double opacity = 1,
}) {
  final size = Size.lerp(
    ElevenDeskLayout.smallSlot,
    ElevenDeskLayout.bigTile,
    big,
  )!;
  final rrect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: size.width, height: size.height),
    Radius.circular(ElevenEase.mix(8, 13, big)),
  );
  canvas.drawRRect(rrect, Paint()..color = ink.withValues(alpha: .1 * opacity));
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = ElevenEase.mix(1.5, 2.6, big)
    ..color = ink.withValues(alpha: .62 * opacity);
  final dash = ElevenEase.mix(6, 9.5, big);
  for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
    final count = (metric.length / (dash * 1.7)).round();
    final step = metric.length / count;
    for (var i = 0; i < count; i++) {
      canvas.drawPath(metric.extractPath(step * i, step * i + dash), line);
    }
  }
  ElevenInk.text(
    canvas,
    label,
    center,
    ElevenNoirText.number(
      ElevenEase.mix(30, 52, big).roundToDouble(),
      color: ink,
      height: 1,
    ),
    rotation: rotation,
    opacity: .72 * opacity,
  );
}

/// 캐릭터, 움직이는 카드, 도장, 먼지, 색종이. 매 프레임 다시 그립니다.
class ElevenDeskActorPainter extends CustomPainter {
  ElevenDeskActorPainter({
    required this.show,
    required this.characters,
    required this.bleed,
    Listenable? art,
  }) : super(repaint: art == null ? show : Listenable.merge([show, art]));

  final ElevenDeskShow show;

  /// 좌석별 캐릭터 ID. 자리가 비었으면 null입니다.
  final List<String?> characters;
  final EdgeInsets bleed;

  double get _spread => math.max(bleed.left, bleed.top);

  @override
  void paint(Canvas canvas, Size size) {
    if (show.state == null) return;
    final screen = bleed.inflateRect(Offset.zero & ElevenDeskLayout.size);
    canvas
      ..save()
      ..clipRect(screen);
    final now = _Moment(show);
    switch (now.kind) {
      case null:
        _rest(canvas, now.state!);
      case ElevenDeskBeatKind.intro:
        _intro(canvas, now, screen);
      case ElevenDeskBeatKind.deal:
        for (var seat = 0; seat < 2; seat++) {
          _home(
            canvas,
            seat,
            ring: now.state!.light.lights(seat),
            ringProgress: now.seg(.4, ElevenDeskMotion.deal),
          );
        }
      case ElevenDeskBeatKind.pick:
        _pick(canvas, now);
      case ElevenDeskBeatKind.reveal:
        _reveal(canvas, now);
      case ElevenDeskBeatKind.toBoard:
        _toBoard(canvas, now);
      case ElevenDeskBeatKind.push:
        _push(canvas, now);
      case ElevenDeskBeatKind.bump:
        _bump(canvas, now);
      case ElevenDeskBeatKind.nextRound:
        _nextRound(canvas, now);
      case ElevenDeskBeatKind.end:
        _end(canvas, now.state!, now.t, now.swept, now.beat!.after);
    }
    canvas.restore();
  }

  // ---- 멈춰 있는 모습 ----
  void _rest(Canvas canvas, ElevenDeskState state) {
    switch (state.mode) {
      case ElevenDeskMode.draw:
        for (var seat = 0; seat < 2; seat++) {
          _pickedCard(canvas, state, seat);
          if (state.drawWinner != null) _orderStamp(canvas, state, seat, 1);
          _home(canvas, seat, ring: state.light.lights(seat));
        }
      case ElevenDeskMode.board:
        for (var seat = 0; seat < 2; seat++) {
          _bigCard(canvas, state, seat);
          if (state.standing == seat) {
            _character(canvas, seat, _standing(state, seat));
          } else if (state.away != seat) {
            _home(canvas, seat);
          }
        }
      case ElevenDeskMode.end:
        _end(canvas, state, double.infinity, 1, state);
    }
  }

  void _character(Canvas canvas, int seat, ElevenCharacterPose pose) {
    final id = characters[seat];
    if (id == null) return;
    ElevenCharacterArt.paint(canvas, id, pose, clock: show.clock, seed: seat);
  }

  static const _homeFoot = Offset(597, ElevenDeskLayout.seatFoot);

  void _home(
    Canvas canvas,
    int seat, {
    bool ring = false,
    double ringProgress = 1,
    ElevenCharacterAct act = ElevenCharacterAct.idle,
  }) {
    if (ring) {
      paintElevenRedCircle(
        canvas,
        _seat(seat, ElevenDeskLayout.seatRing),
        ElevenDeskLayout.seatRingRadius,
        progress: ringProgress,
      );
    }
    _character(
      canvas,
      seat,
      ElevenCharacterPose(
        foot: _seat(seat, _homeFoot),
        height: ElevenDeskLayout.characterHeight,
        up: _up(seat, 0),
        act: act,
      ),
    );
  }

  /// 두 자리 사이를 통통 뛰어가는 자세입니다. [turnFrom]·[turnTo]는 머리가 가운데를 보는 정도,
  /// [backFrom]·[backTo]는 등을 보이는 정도.
  ElevenCharacterPose _hopping(
    int seat,
    Offset from,
    Offset to,
    double t, {
    required double turnFrom,
    required double turnTo,
    double backFrom = 0,
    double backTo = 0,
    int hops = 2,
  }) {
    final k = ElevenEase.smooth(t);
    return ElevenCharacterPose(
      foot: _seat(seat, Offset.lerp(from, to, k)!),
      height: ElevenDeskLayout.characterHeight,
      up: _up(seat, ElevenEase.mix(turnFrom, turnTo, k)),
      turn: ElevenEase.mix(backFrom, backTo, k),
      hop: 26 * (math.sin(t * math.pi * hops)).abs(),
      squash: t <= 0 || t >= 1 ? 0 : .1 * math.cos(t * math.pi * 2 * hops),
    );
  }

  /// 카드를 다 민 사람이 그 자리에서 카드에 손을 얹고 기다리는 자세입니다.
  /// [ready]는 부딪치러 갈 자세로 다가선 정도(0–1).
  ElevenCharacterPose _standing(
    ElevenDeskState state,
    int seat, {
    double ready = 0,
  }) {
    final x = elevenColumnX(state.round, state.round.toDouble());
    final column = seat == 0 ? x : ElevenDeskLayout.size.width - x;
    final edge = ElevenDeskLayout.bigY + ElevenDeskLayout.bigTile.height / 2;
    double mix(double pushed, double hold) =>
        ElevenEase.mix(pushed, hold, ready);
    final grip = mix(_pushGrip.dx, _holdGrip.dx);
    final hand = edge - mix(_pushGrip.dy, _holdGrip.dy);
    return ElevenCharacterPose(
      foot: _seat(seat, Offset(column, edge + mix(_pushStep, _holdStep))),
      height: ElevenDeskLayout.characterHeight,
      up: _up(seat, 1),
      act: ElevenCharacterAct.push,
      turn: 1,
      hands: [
        _seat(seat, Offset(column - grip, hand)),
        _seat(seat, Offset(column + grip, hand)),
      ],
    );
  }

  /// 카드 아래 끝에서 발까지의 거리와 손 자리(가운데에서 옆, 끝에서 위). 밀 때와 부딪칠 때.
  static const _pushStep = 62.0;
  static const _pushGrip = Offset(41, 6);
  static const _holdStep = 34.0;
  static const _holdGrip = Offset(45, 12);

  /// 휴대폰으로 가려고 판 밖으로 뛰어나갑니다.
  void _leave(Canvas canvas, int seat, double t, {Offset from = _homeFoot}) {
    if (t >= 1) return;
    _character(
      canvas,
      seat,
      _hopping(
        seat,
        from,
        Offset(from.dx, ElevenDeskLayout.size.height + 190 + _spread),
        t,
        turnFrom: 0,
        turnTo: 0,
      ),
    );
  }

  // ---- 게임 시작 인트로 ----
  /// 손전등 수색: 살금살금 걷던 둘이 차례로 들키고, 가운데에서 ELEVEN을 찾으면 불이 켜진다.
  void _intro(Canvas canvas, _Moment now, Rect screen) {
    final shake = now.shake;
    canvas
      ..save()
      ..translate(shake.dx, shake.dy);
    if (now.t > ElevenIntroMotion.titleFrom) {
      const on = ElevenIntroMotion.lightsOn;
      for (var seat = 0; seat < 2; seat++) {
        ElevenStampArt.paintTitle(
          canvas,
          text: ElevenScreenCopy.introTitle,
          center: _seat(seat, ElevenDeskLayout.introTitle),
          size:
              ElevenDeskLayout.introTitleSize *
              (1 + .07 * ElevenEase.hump(now.seg(on, on + .3))),
          color: ElevenIntroColors.title,
          rotation: _turn(seat),
          opacity:
              1 -
              now.seg(
                ElevenIntroMotion.titleOutFrom,
                ElevenIntroMotion.titleOutTo,
              ),
        );
      }
    }
    for (var seat = 0; seat < 2; seat++) {
      _character(canvas, seat, _sneaking(seat, now));
    }
    canvas.restore();
    paintElevenIntroDark(
      canvas,
      screen,
      now.t,
      path: ElevenIntroMotion.deskTorch,
      sway: 7 - 4 * now.seg(1, 1.2),
    );
  }

  /// 어둠 속을 걷다가, 들키면 펄쩍 뛰고 얼었다가, 제자리로 달려갑니다.
  ElevenCharacterPose _sneaking(int seat, _Moment now) {
    final t = now.t;
    final caught = ElevenIntroMotion.caught[seat];
    final free = caught + ElevenIntroMotion.freeze;
    final cheer = ElevenIntroMotion.lightsOn + .02 + seat * .05;
    final walking = t < caught;
    final frozen = t >= caught && t < free;
    final back = ElevenEase.smooth(
      now.seg(free, free + ElevenIntroMotion.runHome),
    );
    final running = back > 0 && back < 1;
    final away =
        ElevenEase.mix(
          ElevenDeskLayout.introSneakFrom,
          ElevenDeskLayout.introCaughtAt,
          now.seg(0, caught),
        ) *
        (1 - back);
    final step = walking
        ? 5 * math.sin(t * 11).abs()
        : running
        ? 9 * math.sin((t - free) * 16).abs()
        : 0.0;
    return ElevenCharacterPose(
      foot: _seat(seat, _homeFoot - Offset(away, 0)),
      height: ElevenDeskLayout.characterHeight,
      up: _up(seat, 0),
      hop:
          step +
          30 * ElevenEase.hump(now.seg(caught + .02, caught + .32)) +
          (seat == 0 ? 21 : 14) * ElevenEase.hump(now.seg(cheer, cheer + .42)),
      squash:
          .14 * ElevenEase.hump(now.seg(caught + .32, caught + .52)) +
          .1 * ElevenEase.hump(now.seg(cheer + .42, cheer + .62)),
      lean: walking
          ? .12 * math.sin(t * 11)
          : running
          ? -.16
          : 0,
      blink: frozen
          ? t > caught + ElevenIntroMotion.gulpFrom &&
                t < caught + ElevenIntroMotion.gulpTo
          : null,
    );
  }

  // ---- 선공 뽑기 ----
  void _pickedCard(
    Canvas canvas,
    ElevenDeskState state,
    int seat, {
    double flip = 1,
    bool? face,
    double lift = 0,
    double slide = 0,
    double opacity = 1,
  }) {
    if (state.picks[seat] == null) return;
    final center = _seat(seat, Offset(597, ElevenDeskLayout.pickedY + slide));
    final value = state.values[seat];
    final open = (face ?? true) && value != null;
    ElevenTileArt.paint(
      canvas,
      center: center,
      size: ElevenDeskLayout.pickedTile * (1 + lift * .12),
      color: open ? ElevenTileColor.of(value) : null,
      value: open ? value : null,
      valueUpsideDown: seat == 1,
      side: _side(center),
      flip: flip,
      lift: lift,
      opacity: opacity,
    );
  }

  void _orderStamp(
    Canvas canvas,
    ElevenDeskState state,
    int seat,
    double press, {
    double opacity = 1,
  }) {
    final first = state.drawWinner == seat;
    ElevenStampArt.paint(
      canvas,
      text: first ? ElevenScreenCopy.firstMark : ElevenScreenCopy.secondMark,
      center: _seat(seat, ElevenDeskLayout.orderStamp),
      size: ElevenDeskLayout.orderStampSize,
      ink: .61,
      color: first
          ? ElevenDeskColors.stampDeepRed
          : ElevenDeskColors.stampCream,
      rotation: _turn(seat) - .1,
      press: press,
      opacity: opacity,
    );
  }

  void _pick(Canvas canvas, _Moment now) {
    final beat = now.beat!;
    final seat = beat.seat, other = 1 - seat;
    final slot = beat.after.picks[seat]!;
    _pickedCard(canvas, now.state!, other);
    // 카드를 가지러 간 동안 빈자리에 원이 남아 있다가 돌아오면 걷힌다.
    paintElevenRedCircle(
      canvas,
      _seat(seat, ElevenDeskLayout.seatRing),
      ElevenDeskLayout.seatRingRadius,
      opacity:
          1 - now.seg(ElevenDeskMotion.pickBack, ElevenDeskMotion.pickSettle),
    );
    _home(
      canvas,
      other,
      ring:
          beat.after.light.lights(other) &&
          beat.length > ElevenDeskMotion.pickSettle,
      ringProgress: now.seg(
        ElevenDeskMotion.pickSettle + .3,
        ElevenDeskMotion.pickTurn,
      ),
    );

    // 좌석 기준 좌표: 카드 → 자기 땅 가운데.
    final deck = _seat(seat, elevenDeckCenter(slot));
    const place = Offset(597, ElevenDeskLayout.pickedY);
    final grab = Offset(deck.dx, deck.dy + 118);
    final carry = ElevenEase.smooth(
      now.seg(ElevenDeskMotion.pickGrab, ElevenDeskMotion.pickBack),
    );
    final pull = ElevenEase.hump(
      now.seg(ElevenDeskMotion.pickRun, ElevenDeskMotion.pickGrab),
    );
    final cardAt = Offset.lerp(deck, place, carry)! - Offset(0, pull * 7);
    final size = Size.lerp(
      ElevenDeskLayout.deckTile,
      ElevenDeskLayout.pickedTile,
      carry,
    )!;
    final lift = now.t < ElevenDeskMotion.pickRun
        ? 0.0
        : ElevenEase.hump(
                now.seg(ElevenDeskMotion.pickRun, ElevenDeskMotion.pickBack),
              ) *
              .8;
    final center = _seat(seat, cardAt);
    paintElevenDust(
      canvas,
      center,
      now.seg(ElevenDeskMotion.pickBack, ElevenDeskMotion.pickBack + .5),
      spread: 125,
      size: 15,
    );
    ElevenTileArt.paint(
      canvas,
      center: center,
      size: size * (1 + lift * .08),
      side: _side(center),
      lift: lift,
      rotation: math.sin(carry * math.pi * 3) * .06 * (1 - carry),
    );
    final ElevenCharacterPose pose;
    if (now.t < ElevenDeskMotion.pickRun) {
      pose = _hopping(
        seat,
        _homeFoot,
        grab,
        now.seg(0, ElevenDeskMotion.pickRun),
        turnFrom: 0,
        turnTo: 1,
        hops: 3,
      );
    } else if (now.t < ElevenDeskMotion.pickBack) {
      final foot = Offset(cardAt.dx, cardAt.dy + size.height / 2 + 58);
      final edge = cardAt.dy + size.height / 2 - 4;
      pose = ElevenCharacterPose(
        foot: _seat(seat, foot),
        height: ElevenDeskLayout.characterHeight,
        up: _up(seat, 1),
        act: ElevenCharacterAct.push,
        strain: pull * .8,
        hop: 10 * math.sin(carry * math.pi * 4).abs(),
        hands: [
          _seat(seat, Offset(cardAt.dx - size.width * .34, edge)),
          _seat(seat, Offset(cardAt.dx + size.width * .34, edge)),
        ],
      );
    } else {
      pose = _hopping(
        seat,
        Offset(597, ElevenDeskLayout.pickedY + size.height / 2 + 58),
        _homeFoot,
        now.seg(ElevenDeskMotion.pickBack, ElevenDeskMotion.pickSettle),
        turnFrom: 1,
        turnTo: 0,
        hops: 1,
      );
    }
    _character(canvas, seat, pose);
  }

  void _reveal(Canvas canvas, _Moment now) {
    final after = now.beat!.after;
    final spin =
        ElevenEase.smooth(
          now.seg(
            ElevenDeskMotion.revealFlipAt,
            ElevenDeskMotion.revealFlipEnd,
          ),
        ) *
        math.pi *
        3;
    final face = math.cos(spin) < 0;
    final lift = ElevenEase.hump(
      now.seg(ElevenDeskMotion.revealFlipAt, ElevenDeskMotion.revealFlipEnd),
    );
    final press = ElevenEase.inCubic(
      now.seg(ElevenDeskMotion.revealStamp - .16, ElevenDeskMotion.revealStamp),
    );
    for (var seat = 0; seat < 2; seat++) {
      _pickedCard(
        canvas,
        after,
        seat,
        flip: math.max(.03, math.cos(spin).abs()),
        face: face,
        lift: lift,
      );
      _orderStamp(canvas, after, seat, press);
      final first = after.drawWinner == seat;
      final settled = now.t > ElevenDeskMotion.revealStamp;
      _home(
        canvas,
        seat,
        ring: first && settled,
        ringProgress: now.seg(
          ElevenDeskMotion.revealStamp + .4,
          ElevenDeskMotion.revealStamp + 1,
        ),
        act: first && settled
            ? ElevenCharacterAct.win
            : ElevenCharacterAct.idle,
      );
    }
  }

  void _toBoard(Canvas canvas, _Moment now) {
    final before = now.state!;
    final gone = now.seg(0, ElevenDeskMotion.toBoardClear);
    for (var seat = 0; seat < 2; seat++) {
      if (gone < 1) {
        _pickedCard(
          canvas,
          before,
          seat,
          slide: ElevenEase.inCubic(gone) * 90,
          opacity: 1 - gone,
        );
        _orderStamp(canvas, before, seat, 1, opacity: 1 - gone);
      }
      if (now.beat!.after.away == seat) {
        _leave(canvas, seat, now.seg(1.1, 1.8));
      } else {
        _home(canvas, seat);
      }
    }
  }

  // ---- 라운드 ----
  void _bigCard(
    Canvas canvas,
    ElevenDeskState state,
    int seat, {
    double? round,
    Offset shift = Offset.zero,
    double scale = 1,
    double rotation = 0,
    double lift = 0,
    double opacity = 1,
    double? stampPress,
  }) {
    final color = state.colors[seat];
    if (color == null) return;
    final at = round ?? state.round.toDouble();
    final big = _bigness(state.round, at);
    final center =
        Offset(elevenColumnX(state.round, at), _rowY(seat, big)) + shift;
    final size =
        Size.lerp(ElevenDeskLayout.smallTile, ElevenDeskLayout.bigTile, big)! *
        scale;
    ElevenTileArt.paint(
      canvas,
      center: center,
      size: size,
      color: color,
      side: _side(center),
      rotation: rotation,
      lift: lift,
      opacity: opacity,
    );
    final press = stampPress ?? (state.resultShown ? 1 : 0);
    if (press > 0) {
      final tie = state.resultSeat == null;
      final won = state.resultSeat == seat;
      final toward = seat == 0 ? -1.0 : 1.0;
      ElevenStampArt.paint(
        canvas,
        text: tie
            ? ElevenScreenCopy.resultDraw
            : won
            ? ElevenScreenCopy.resultWin
            : ElevenScreenCopy.resultLose,
        stencil: true,
        center: center + Offset(0, toward * size.height * .2),
        size: Size(size.width * 1.04, size.width * .5),
        color: won
            ? ElevenDeskColors.stampRed
            : color == ElevenTileColor.black
            ? ElevenDeskColors.stampCream
            : ElevenDeskColors.stampInk,
        rotation: _turn(seat) + rotation - .13,
        press: press,
        opacity: opacity,
      );
    }
  }

  void _push(Canvas canvas, _Moment now) {
    final beat = now.beat!;
    final before = now.state!;
    final seat = beat.seat, other = 1 - seat;
    _bigCard(canvas, before, other);
    // 상대 캐릭터: 차례가 넘어가면 휴대폰으로 건너간다.
    if (before.away != other) {
      if (beat.after.away == other) {
        _leave(canvas, other, now.seg(beat.length - .8, beat.length - .1));
      } else {
        _home(canvas, other);
      }
    }
    final q = now.t - beat.lead;
    if (q <= 0) return;
    final span = beat.slamAt - beat.lead;
    final x = elevenColumnX(before.round, before.round.toDouble());
    final column = seat == 0 ? x : ElevenDeskLayout.size.width - x;
    final start = ElevenDeskLayout.size.height + _spread + 120;
    const target = ElevenDeskLayout.bigY;
    double seg(double a, double b) => ElevenEase.seg(q, a, b);

    // 카드가 간 거리(0–1)와 힘주는 정도.
    double path, strain, gather = 0;
    if (beat.auto) {
      path = ElevenEase.inCubic(seg(0, span)) * .45 + seg(0, span) * .55;
      strain = seg(0, .2);
    } else {
      gather = ElevenEase.smooth(seg(1.3, 2.05)) * (1 - seg(2.1, 2.16));
      path =
          .4 * ElevenEase.outCubic(seg(0, .55)) +
          .2 * ElevenEase.outCubic(seg(.72, 1.22)) +
          .4 * ElevenEase.inCubic(seg(2.12, span)) -
          .025 * gather;
      strain = math.max(
        gather,
        math.max(ElevenEase.hump(seg(0, .55)), ElevenEase.hump(seg(.72, 1.22))),
      );
    }
    final landed = q >= span;
    final rest = q - span;
    final shiver = landed ? 0.0 : strain * math.sin(show.clock * 44) * 1.3;
    final y = ElevenEase.mix(start, target, landed ? 1 : path);
    final cardAt = Offset(column + shiver, y);
    final scale = landed
        ? 1 + .05 * ElevenEase.hump(ElevenEase.seg(rest, 0, .22))
        : 1.03;
    final center = _seat(seat, cardAt);
    paintElevenDust(
      canvas,
      center,
      ElevenEase.seg(rest, 0, .7),
      spread: 165,
      size: 21,
    );
    ElevenTileArt.paint(
      canvas,
      center: center,
      size: ElevenDeskLayout.bigTile * scale,
      color: beat.after.colors[seat],
      side: _side(center),
      lift: landed ? 0 : .35,
      rotation: landed ? 0 : math.sin(q * 5) * .035 * (1 - gather),
    );
    final reach = ElevenDeskLayout.bigTile.height / 2;
    final foot = Offset(column, y + reach + _pushStep + gather * 13);
    // 마지막으로 낸 사람은 자리로 돌아가지 않고 카드 옆에서 부딪치기를 기다린다.
    final stays = beat.after.standing == seat;
    final settle = stays
        ? 1 - ElevenEase.smooth(ElevenEase.seg(rest, 0, .3))
        : 1.0;
    if (stays || rest < .16) {
      _character(
        canvas,
        seat,
        ElevenCharacterPose(
          foot: _seat(seat, foot),
          height: ElevenDeskLayout.characterHeight,
          up: _up(seat, 1),
          act: ElevenCharacterAct.push,
          turn: 1,
          strain: landed ? 0 : strain,
          squash: (.16 * strain - .05) * settle,
          lean: math.sin(q * 6) * .07 * (1 - gather) * settle,
          hands: [
            _seat(seat, cardAt + Offset(-_pushGrip.dx, reach - _pushGrip.dy)),
            _seat(seat, cardAt + Offset(_pushGrip.dx, reach - _pushGrip.dy)),
          ],
        ),
      );
    } else {
      final away = (column - 597).abs();
      _character(
        canvas,
        seat,
        _hopping(
          seat,
          Offset(column, target + reach + _pushStep),
          _homeFoot,
          ElevenEase.seg(rest, .16, ElevenDeskMotion.pushRest + away / 1400),
          turnFrom: 1,
          turnTo: 0,
          backFrom: 1,
          hops: 1 + away ~/ 170,
        ),
      );
    }
  }

  void _bump(Canvas canvas, _Moment now) {
    final after = now.beat!.after;
    final winner = after.resultSeat;
    final t = now.t;
    const hit = ElevenDeskMotion.bumpHit;
    final end = winner == null
        ? ElevenDeskMotion.bumpTieEnd
        : ElevenDeskMotion.bumpShoveEnd;
    final wind = ElevenEase.smooth(now.seg(.85, 1.18));
    final dash = ElevenEase.inCubic(now.seg(1.2, hit));
    final back = ElevenEase.smooth(
      now.seg(ElevenDeskMotion.bumpReturnAt, ElevenDeskMotion.bumpReturnEnd),
    );
    final home = now.seg(
      ElevenDeskMotion.bumpReturnEnd,
      ElevenDeskMotion.bumpHomeEnd,
    );
    final shove =
        .5 * ElevenEase.outCubic(now.seg(hit, hit + .28)) +
        .5 * ElevenEase.outCubic(now.seg(hit + .32, end));
    final stampAt = elevenBumpStampAt(after);
    final press = ElevenEase.inCubic(now.seg(stampAt - .14, stampAt));
    final x = elevenColumnX(after.round, after.round.toDouble());
    // 먼지는 카드 밑에서 양옆으로 퍼진다.
    paintElevenDust(
      canvas,
      Offset(x, 417),
      now.seg(hit, hit + .8),
      spread: 185,
      size: 24,
    );
    paintElevenDust(
      canvas,
      Offset(x, 417),
      now.seg(stampAt, stampAt + .6),
      spread: 160,
      size: 20,
      seed: 3,
    );
    // 이긴 카드가 위에 보이도록 나중에 그린다.
    for (final seat in winner == 0 ? [1, 0] : [0, 1]) {
      const touch = 417 + 179 / 2 + 1 - ElevenDeskLayout.bigY; // 두 카드가 맞닿는 만큼
      var y = 24 * wind * (1 - dash) + touch * dash;
      var tilt = 0.0;
      if (t > hit) {
        if (winner == null) {
          y += 34 * ElevenEase.hump(now.seg(hit, end));
        } else if (winner == seat) {
          y -= 44 * shove;
        } else {
          y += 44 * shove;
          tilt = -.1 * shove;
        }
      }
      y *= 1 - back;
      tilt *= 1 - back;
      final toward = seat == 0 ? 1.0 : -1.0;
      _bigCard(
        canvas,
        after,
        seat,
        shift: Offset(0, y * toward),
        rotation: tilt,
        lift: back > 0 && back < 1 ? ElevenEase.hump(back) * .5 : 0,
        stampPress: press,
      );
      final column = seat == 0 ? x : ElevenDeskLayout.size.width - x;
      final cardY = ElevenDeskLayout.bigY + y;
      const reach = 179 / 2;
      final hold = Offset(column, cardY + reach + _holdStep);
      final ElevenCharacterPose pose;
      final won = winner == seat;
      if (t < .82 && now.state!.standing == seat) {
        // 방금 카드를 낸 사람은 이미 카드 옆에 있다. 상대가 오는 동안 한 걸음 다가선다.
        pose = _standing(
          after,
          seat,
          ready: ElevenEase.smooth(now.seg(.15, .82)),
        );
      } else if (t < .82) {
        pose = _hopping(
          seat,
          _homeFoot,
          hold,
          now.seg(.15, .82),
          turnFrom: 0,
          turnTo: 1,
          backTo: 1,
          hops: 1 + (column - 597).abs() ~/ 170,
        );
      } else if (home <= 0) {
        final working = t < end;
        pose = ElevenCharacterPose(
          foot: _seat(seat, hold),
          height: ElevenDeskLayout.characterHeight,
          up: _up(seat, 1),
          turn: 1,
          act: working || winner == null || back > 0
              ? ElevenCharacterAct.push
              : won
              ? ElevenCharacterAct.win
              : ElevenCharacterAct.lose,
          strain: working ? math.max(wind * .7, t > hit ? 1 : 0) : 0,
          squash: .12 * wind * (1 - dash) + (won ? 0 : .1 * shove * (1 - back)),
          lean: tilt,
          hands: [
            for (final side in const [-1, 1])
              _seat(
                seat,
                Offset(
                  column + side * _holdGrip.dx,
                  cardY + reach - _holdGrip.dy,
                ),
              ),
          ],
        );
      } else {
        pose = _hopping(
          seat,
          Offset(column, ElevenDeskLayout.bigY + reach + _holdStep),
          _homeFoot,
          home,
          turnFrom: 1,
          turnTo: 0,
          backFrom: 1,
          hops: 1 + (column - 597).abs() ~/ 170,
        );
      }
      _character(canvas, seat, pose);
    }
  }

  void _nextRound(Canvas canvas, _Moment now) {
    final before = now.state!;
    final entry = before.history[before.round];
    for (var seat = 0; seat < 2; seat++) {
      _bigCard(
        canvas,
        before.colors[seat] == null && entry != null
            ? before.copyWith(colors: entry.colors)
            : before,
        seat,
        round: now.round,
        lift: ElevenEase.hump(now.seg(0, ElevenDeskMotion.nextRoundMove)) * .3,
        stampPress: before.resultShown && now.t < .3 ? 1 - now.t / .3 : 0,
      );
      if (now.beat!.after.away == seat) {
        _leave(canvas, seat, now.seg(.75, ElevenDeskMotion.nextRound - .1));
      } else {
        _home(canvas, seat);
      }
    }
  }

  // ---- 종료 ----
  void _end(
    Canvas canvas,
    ElevenDeskState before,
    double time,
    double swept,
    ElevenDeskState after,
  ) {
    double seg(double from, double to) =>
        time.isInfinite ? 1 : ElevenEase.seg(time, from, to);
    const hold = ElevenDeskMotion.endHold;
    if (before.mode == ElevenDeskMode.board && swept < 1) {
      final x = elevenColumnX(before.round, before.round.toDouble());
      final (shift, fade) = _swept(x, swept, _spread);
      for (var seat = 0; seat < 2; seat++) {
        _bigCard(
          canvas,
          before,
          seat,
          shift: Offset(shift, 0),
          rotation: shift * .0014,
          opacity: fade,
        );
      }
    }
    final label = seg(hold + 1.1, hold + 1.5);
    final roll = seg(
      hold + ElevenDeskMotion.endRollAt - ElevenDeskMotion.endRollLead,
      hold + ElevenDeskMotion.endReveal - .15,
    );
    final press = ElevenEase.inCubic(
      seg(
        hold + ElevenDeskMotion.endReveal - .14,
        hold + ElevenDeskMotion.endReveal,
      ),
    );
    final open = press >= 1;
    final party = seg(
      hold + ElevenDeskMotion.endReveal,
      hold + ElevenDeskMotion.endReveal + 1.1,
    );
    final walk = seg(hold + .2, hold + 1.1);
    // 글자는 지나가는 물결을 따라 나무 색에 맞는 색으로 바뀐다.
    final cream = _Moment(show).light.area(_spread);
    final outside = _outside(
      cream,
      bleed.inflateRect(Offset.zero & ElevenDeskLayout.size),
    );
    for (final (clip, ink) in [
      (cream, ElevenDeskColors.inkOnCream),
      (outside, ElevenDeskColors.inkOnBrown),
    ]) {
      canvas
        ..save()
        ..clipPath(clip);
      for (var seat = 0; seat < 2; seat++) {
        canvas
          ..save()
          ..translate(597, 417)
          ..rotate(_turn(seat))
          ..translate(-597, -417);
        ElevenInk.text(
          canvas,
          after.earlyEnd
              ? ElevenScreenCopy.finalScoreEarly
              : ElevenScreenCopy.finalScoreLabel,
          const Offset(597, ElevenDeskLayout.endLabelY),
          ElevenNoirText.body(19, weight: FontWeight.w700, color: ink),
          opacity: label * .82,
        );
        _score(canvas, after, seat, ink, roll, label);
        canvas.restore();
      }
      canvas.restore();
    }
    for (var seat = 0; seat < 2; seat++) {
      final won = after.winnerSeat == seat;
      final draw = after.winnerSeat == null;
      canvas
        ..save()
        ..translate(597, 417)
        ..rotate(_turn(seat))
        ..translate(-597, -417);
      ElevenStampArt.paint(
        canvas,
        text: draw
            ? ElevenScreenCopy.gameDraw
            : won
            ? ElevenScreenCopy.resultBannerWin
            : ElevenScreenCopy.resultBannerLose,
        center: ElevenDeskLayout.endStamp,
        size: draw
            ? ElevenDeskLayout.endDrawStampSize
            : ElevenDeskLayout.endStampSize,
        color: draw
            ? ElevenDeskColors.stampInk
            : won
            ? ElevenDeskColors.stampDeepRed
            : ElevenDeskColors.stampCream,
        rotation: -.06,
        press: press,
      );
      // 무승부는 두 사람 모두 축하한다.
      if ((won || draw) && open) {
        paintElevenRedCircle(
          canvas,
          ElevenDeskLayout.endRing,
          ElevenDeskLayout.seatRingRadius,
          progress: party,
        );
        paintElevenConfetti(canvas, ElevenDeskLayout.endRing, party);
      }
      canvas.restore();

      const foot = Offset(597, ElevenDeskLayout.endFoot);
      final pose = walk < 1
          ? _hopping(seat, _homeFoot, foot, walk, turnFrom: 0, turnTo: 1)
          : ElevenCharacterPose(
              foot: _seat(seat, foot),
              height: ElevenDeskLayout.characterHeight,
              up: _up(seat, 1),
              act: !open || draw
                  ? ElevenCharacterAct.idle
                  : won
                  ? ElevenCharacterAct.win
                  : ElevenCharacterAct.lose,
            );
      _character(canvas, seat, pose);
      if (won && open && characters[seat] != null) {
        final fall = seg(
          hold + ElevenDeskMotion.endReveal + ElevenDeskMotion.endCrownDelay,
          hold + ElevenDeskMotion.endReveal + .55,
        );
        final bounce = math.sin(fall * math.pi * 1.5).abs() * (1 - fall) * 30;
        final beat = show.clock > 0
            ? math.sin((show.clock + seat * 1.7) % .62 / .62 * math.pi)
            : 0.0;
        paintElevenCrown(
          canvas,
          _seat(
            seat,
            Offset(
              603,
              ElevenDeskLayout.endFoot -
                  ElevenCharacterArt.headTop(
                        characters[seat]!,
                        ElevenDeskLayout.characterHeight,
                      ) *
                      (.95 + .07 * beat) -
                  ElevenDeskLayout.characterHeight * .16 * beat -
                  (1 - ElevenEase.inCubic(fall)) * 130 -
                  bounce,
            ),
          ),
          42,
          rotation: _turn(seat) + .12,
        );
      }
    }
  }

  /// 숫자가 위로 굴러가다 최종 점수에서 멈춥니다. 내 점수가 왼쪽입니다.
  void _score(
    Canvas canvas,
    ElevenDeskState state,
    int seat,
    Color ink,
    double roll,
    double opacity,
  ) {
    if (opacity <= 0) return;
    const y = ElevenDeskLayout.endScoreY;
    TextStyle style(double alpha) => ElevenNoirText.number(
      ElevenDeskLayout.endScoreSize,
      color: ink.withValues(alpha: alpha),
      height: 1,
    );
    for (final dy in const [-1, 1]) {
      canvas.drawCircle(
        Offset(597, y + dy * ElevenDeskLayout.endColonGap),
        ElevenDeskLayout.endColonRadius,
        Paint()..color = ink.withValues(alpha: .5 * opacity),
      );
    }
    for (final (index, own) in const [true, false].indexed) {
      final value = state.scores[own ? seat : 1 - seat];
      final x = 597 + (own ? -1 : 1) * ElevenDeskLayout.endScoreGap.toDouble();
      final alpha = own ? 1.0 : .52;
      if (roll >= 1) {
        ElevenInk.text(canvas, '$value', Offset(x, y), style(alpha));
        continue;
      }
      final position =
          value - (1 - ElevenEase.outCubic(roll)) * (22 + index * 5);
      final base = position.floor();
      const step = 112.0;
      canvas
        ..save()
        ..clipRect(
          Rect.fromCenter(center: Offset(x, y), width: 170, height: 98),
        );
      for (var i = 0; i < 2; i++) {
        ElevenInk.text(
          canvas,
          '${(base + i) % 10}',
          Offset(x, y + (i - (position - base)) * step),
          style(alpha),
          opacity: opacity,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ElevenDeskActorPainter old) =>
      old.show != show ||
      old.bleed != bleed ||
      old.characters[0] != characters[0] ||
      old.characters[1] != characters[1];
}
