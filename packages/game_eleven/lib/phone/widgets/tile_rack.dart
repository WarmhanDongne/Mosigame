// [tile_rack.dart] 는 ELEVEN 휴대폰 트레이 위 내 타일 11장 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 고르기(누르기), 들어 보기(길게 누르기), 순서 바꾸기(끌기)
//
// 내 타일만 읽는다. 이미 낸 타일은 낸 라운드 번호가 붙은 흐린 자리로 남는다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/desk_art.dart';

// ============================================================

/// “흑 4”처럼 색과 숫자를 함께 읽는 타일 이름입니다.
String elevenTileLabel(int value) => ElevenScreenCopy.tileName(
  ElevenTileColor.of(value) == ElevenTileColor.black
      ? ElevenScreenCopy.black
      : ElevenScreenCopy.white,
  value,
);

class ElevenTileRack extends StatefulWidget {
  const ElevenTileRack({
    super.key,
    required this.remaining,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    this.order = const ElevenHandOrder(),
    this.onReorder,
    this.playOrderOf,
  });

  final List<int> remaining;
  final int? selected;

  /// 타일을 고를 수 있는지. 순서 바꾸기는 [onReorder]가 있으면 언제나 된다.
  final bool enabled;

  /// 고른 타일. 고른 것을 다시 누르면 null이 온다.
  final ValueChanged<int?> onSelect;
  final ElevenHandOrder order;
  final ValueChanged<ElevenHandOrder>? onReorder;

  /// 몇 번째 라운드에 낸 타일인지(1부터). 안 냈으면 null.
  final int? Function(int tile)? playOrderOf;

  @override
  State<ElevenTileRack> createState() => _ElevenTileRackState();
}

class _ElevenTileRackState extends State<ElevenTileRack> {
  /// 끌기로 볼 만큼 움직인 거리와 끄는 동안의 범위(시안 값).
  static const _slop = 6.0;
  static const _dragMinX = 66.0;
  static const _dragMaxX = 778.0;
  static const _dragUp = -40.0;
  static const _dragDown = 8.0;

  int? _pointer;
  int? _held;
  Offset _downAt = Offset.zero;
  double _downX = 0;
  bool _moved = false;
  Timer? _peekTimer;
  int? _peek;

  /// 끄는 동안의 임시 순서와 손가락 자리.
  List<int>? _draft;
  Offset? _drag;

  @override
  void dispose() {
    _peekTimer?.cancel();
    super.dispose();
  }

  List<int> get _tiles => _draft ?? widget.order.tiles;

  bool get _grouped =>
      _draft == null && widget.order.sort == ElevenHandSort.color;

  double _centerX(int tile) {
    if (_drag != null && tile == _held) return _drag!.dx;
    final tiles = _tiles;
    final index = tiles.indexOf(tile);
    final base = ElevenHandOrder.centerX(index, grouped: _grouped);
    final peek = _peek == null ? null : tiles.indexOf(_peek!);
    if (peek == null) return base;
    return base + (index == peek - 1 ? -3 : (index == peek + 1 ? 3 : 0));
  }

  void _down(int tile, PointerDownEvent event) {
    if (_pointer != null || (!widget.enabled && widget.onReorder == null)) {
      return;
    }
    _pointer = event.pointer;
    _held = tile;
    _downAt = event.localPosition;
    _downX = _centerX(tile);
    _moved = false;
    _peekTimer = Timer(ElevenRoomMotion.peekDelay, () {
      if (mounted && _held == tile && !_moved) setState(() => _peek = tile);
    });
  }

  void _move(PointerMoveEvent event) {
    // 끄는 중에 판이 끝나면 화면에서 사라진 뒤에도 손가락 신호가 온다.
    if (!mounted || event.pointer != _pointer || widget.onReorder == null) {
      return;
    }
    final delta = event.localPosition - _downAt;
    if (!_moved) {
      if (delta.distance < _slop) return;
      _moved = true;
      _peekTimer?.cancel();
      HapticFeedback.selectionClick();
    }
    final x = (_downX + delta.dx).clamp(_dragMinX, _dragMaxX);
    final slot = ElevenHandOrder.slotAt(x);
    setState(() {
      _peek = null;
      _drag = Offset(x, delta.dy.clamp(_dragUp, _dragDown));
      final tiles = _tiles;
      _draft = tiles.indexOf(_held!) == slot
          ? tiles
          : ElevenHandOrder.moved(tiles, _held!, slot);
    });
  }

  void _up(PointerUpEvent event) {
    if (!mounted || event.pointer != _pointer) return;
    final tile = _held!;
    final draft = _draft;
    final moved = _moved;
    _release();
    if (!moved) {
      _pick(tile);
    } else if (draft != null) {
      widget.onReorder?.call(widget.order.dropped(draft));
    }
  }

  void _cancel(PointerCancelEvent event) {
    if (mounted && event.pointer == _pointer) _release();
  }

  void _release() {
    _peekTimer?.cancel();
    setState(() {
      _pointer = null;
      _held = null;
      _peek = null;
      _drag = null;
      _draft = null;
    });
  }

  void _pick(int tile) {
    if (!widget.enabled || !widget.remaining.contains(tile)) return;
    HapticFeedback.selectionClick();
    widget.onSelect(widget.selected == tile ? null : tile);
  }

  @override
  Widget build(BuildContext context) {
    // 들고 있는 타일이 맨 위에 오도록 마지막에 그린다.
    final front = _drag != null ? _held : _peek;
    final tiles = [
      for (final tile in ElevenHandOrder.byColor)
        if (tile != front) tile,
      ?front,
    ];
    return SizedBox(
      width: ElevenRoomLayout.hand.width,
      height: ElevenRoomLayout.hand.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [for (final tile in tiles) _tile(tile)],
      ),
    );
  }

  Widget _tile(int tile) {
    final used = !widget.remaining.contains(tile);
    final dragging = _drag != null && tile == _held;
    final peeking = tile == _peek;
    final selected = !used && widget.selected == tile;
    final round = used ? widget.playOrderOf?.call(tile) : null;
    final name = elevenTileLabel(tile);
    final (lift, scale) = switch ((selected, peeking, dragging)) {
      (_, _, true) => (-14.0, 1.12),
      (true, true, _) => (-19.0, 1.09),
      (true, _, _) => (-15.0, 1.06),
      (_, true, _) => (-7.0, 1.06),
      _ => (0.0, 1.0),
    };
    final still = MediaQuery.disableAnimationsOf(context);
    return _HandTile(
      key: ValueKey('eleven-tile-slot-$tile'),
      duration: dragging || still ? Duration.zero : ElevenRoomMotion.tileMove,
      center: Offset(_centerX(tile), dragging ? _drag!.dy : 0),
      lift: Offset(lift, scale),
      builder: (x, lift, scale) => Semantics(
        button: widget.enabled && !used,
        selected: selected,
        enabled: widget.enabled && !used,
        label: round == null ? name : ElevenScreenCopy.playedTile(name, round),
        onTap: widget.enabled && !used ? () => _pick(tile) : null,
        child: Listener(
          key: ValueKey('eleven-tile-$tile'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) => _down(tile, event),
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: _cancel,
          child: CustomPaint(
            size: ElevenRoomLayout.tileTouch,
            painter: ElevenHandTilePainter(
              value: tile,
              bend:
                  (x - ElevenRoomLayout.size.width / 2) /
                  (ElevenRoomLayout.tilePitch * 5.1),
              used: used,
              selected: selected,
              raised: dragging || peeking,
              lift: lift,
              scale: scale,
              round: round,
            ),
          ),
        ),
      ),
    );
  }
}

/// 자리와 들림이 부드럽게 바뀌는 타일 한 칸입니다.
class _HandTile extends ImplicitlyAnimatedWidget {
  const _HandTile({
    super.key,
    required super.duration,
    required this.center,
    required this.lift,
    required this.builder,
  }) : super(curve: ElevenRoomMotion.tileCurve);

  /// 가운데 x와 끌어 올린 y.
  final Offset center;

  /// 들린 높이와 배율을 한 값으로 묶은 것.
  final Offset lift;
  final Widget Function(double x, double lift, double scale) builder;

  @override
  AnimatedWidgetBaseState<_HandTile> createState() => _HandTileState();
}

class _HandTileState extends AnimatedWidgetBaseState<_HandTile> {
  Tween<Offset>? _center;
  Tween<Offset>? _lift;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _center =
        visitor(
              _center,
              widget.center,
              (value) => Tween<Offset>(begin: value as Offset),
            )
            as Tween<Offset>?;
    _lift =
        visitor(
              _lift,
              widget.lift,
              (value) => Tween<Offset>(begin: value as Offset),
            )
            as Tween<Offset>?;
  }

  @override
  Widget build(BuildContext context) {
    final center = _center!.evaluate(animation);
    final lift = _lift!.evaluate(animation);
    const touch = ElevenRoomLayout.tileTouch;
    return Positioned(
      left: center.dx - touch.width / 2,
      top:
          ElevenRoomLayout.tileY -
          ElevenRoomLayout.hand.top -
          touch.height / 2 +
          center.dy,
      width: touch.width,
      height: touch.height,
      child: widget.builder(center.dx, lift.dx, lift.dy),
    );
  }
}

/// 트레이에 비스듬히 기대 선 타일 한 장. [bend]는 화면 가운데 0, 양 끝 ±1쯤입니다.
class ElevenHandTilePainter extends CustomPainter {
  const ElevenHandTilePainter({
    required this.value,
    this.bend = 0,
    this.used = false,
    this.selected = false,
    this.raised = false,
    this.lift = 0,
    this.scale = 1,
    this.round,
  });

  final int value;
  final double bend;
  final bool used;
  final bool selected;
  final bool raised;
  final double lift;
  final double scale;
  final int? round;

  static const _skew = 3.9 * math.pi / 180;

  /// 이미 낸 타일은 점과 선도 숫자처럼 흐리게 남긴다.
  static const _usedMarks = .45;

  @override
  void paint(Canvas canvas, Size size) {
    const tile = ElevenRoomLayout.tile;
    final black = ElevenTileColor.of(value) == ElevenTileColor.black;
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: tile.width - 1,
      height: tile.height,
    );
    final back = RRect.fromRectAndRadius(
      box,
      const Radius.circular(ElevenRoomLayout.tileBackRadius),
    );
    canvas
      ..save()
      ..translate(size.width / 2 + bend, size.height / 2)
      ..skew(math.tan(bend * _skew), 0)
      ..translate(0, lift)
      ..scale(scale);
    if (raised) {
      canvas.drawRRect(
        back.shift(const Offset(0, 10)),
        Paint()
          ..color = ElevenRoomColors.tileShadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    } else if (!used) {
      canvas.drawRRect(
        back.shift(const Offset(0, 2)),
        Paint()
          ..color = ElevenRoomColors.tileShadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    if (selected || (used && raised)) {
      canvas.drawRRect(
        back.inflate(selected ? 3.4 : 1.5),
        Paint()
          ..color = selected
              ? ElevenRoomColors.selected
              : ElevenRoomColors.ghostRing,
      );
    }
    final edge = Paint();
    if (used) {
      edge.color = black
          ? ElevenRoomColors.usedBlackEdge
          : ElevenRoomColors.usedWhiteEdge;
    } else if (black) {
      edge.shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: ElevenRoomColors.blackEdge,
      ).createShader(box);
    } else {
      edge.color = ElevenRoomColors.whiteEdge;
    }
    canvas.drawRRect(back, edge);
    final front = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        box.left + 1.2 + bend * 2.6,
        box.top + 2.4,
        box.width - 2.4,
        73.6,
      ),
      const Radius.circular(ElevenRoomLayout.tileFaceRadius),
    );
    canvas.drawRRect(
      front,
      Paint()
        ..color = switch ((used, black)) {
          (true, true) => ElevenRoomColors.usedBlackFace,
          (true, false) => ElevenRoomColors.usedWhiteFace,
          (false, true) => ElevenRoomColors.blackFace,
          (false, false) => ElevenRoomColors.whiteFace,
        },
    );
    canvas
      ..save()
      ..translate(front.center.dx, front.center.dy);
    ElevenTileArt.paintMarks(
      canvas,
      box.size,
      ElevenTileColor.of(value),
      opacity: used ? _usedMarks : 1,
    );
    canvas.restore();
    ElevenInk.text(
      canvas,
      '$value',
      front.center.translate(bend * 2.2, 2),
      ElevenNoirText.number(
        36,
        height: 1,
        color: switch ((used, black)) {
          (true, true) => ElevenRoomColors.usedBlackText,
          (true, false) => ElevenRoomColors.usedWhiteText,
          (false, true) => ElevenRoomColors.blackText,
          (false, false) => ElevenRoomColors.whiteText,
        },
      ),
    );
    if (round != null) {
      final badge = Rect.fromLTWH(box.right - 20, box.top - 6, 22, 22);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          badge,
          const Radius.circular(ElevenRoomLayout.tileOrderRadius),
        ),
        Paint()..color = ElevenRoomColors.barHot,
      );
      ElevenInk.text(
        canvas,
        '$round',
        badge.center,
        ElevenNoirText.body(
          15,
          weight: FontWeight.w700,
          color: ElevenRoomColors.white,
          height: 1.2,
        ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ElevenHandTilePainter old) =>
      old.value != value ||
      old.bend != bend ||
      old.used != used ||
      old.selected != selected ||
      old.raised != raised ||
      old.lift != lift ||
      old.scale != scale ||
      old.round != round;
}
