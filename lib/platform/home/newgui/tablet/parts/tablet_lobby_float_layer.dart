import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_painter.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 입장한 사람의 캐릭터가 떠다니는 층입니다.
///
/// 톡 치면 밀려나고, 누르고 있으면 잡혀서 옮길 수 있습니다. 캐릭터가 없는
/// 곳의 터치는 아래의 구가 그대로 받습니다.
class TabletLobbyFloatLayer extends StatefulWidget {
  const TabletLobbyFloatLayer({
    super.key,
    required this.field,
    required this.images,
    required this.visible,
    required this.obstacles,
    this.onRemovePlayer,
  });

  final LobbyFloatField field;
  final LobbyFloatImages images;

  /// 게임 선택·입장 화면에서만 참입니다. 거짓이면 사라진 뒤 계산도 멈춥니다.
  final bool visible;

  /// 비켜 갈 자리입니다(시안 px).
  final List<Rect> Function(Size size) obstacles;

  /// 있으면 이름표에 내보내기 단추를 붙입니다.
  final ValueChanged<LobbyPlayerView>? onRemovePlayer;

  @override
  State<TabletLobbyFloatLayer> createState() => _TabletLobbyFloatLayerState();
}

class _TabletLobbyFloatLayerState extends State<TabletLobbyFloatLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;
  Timer? _holdTimer;
  int? _pointer;
  LobbyFloater? _pressed;
  Offset _pressedAt = Offset.zero;
  Duration _movedAt = Duration.zero;

  LobbyFloatField get _field => widget.field;

  @override
  void initState() {
    super.initState();
    _field.addListener(_syncTicker);
    _syncTicker();
  }

  @override
  void didUpdateWidget(TabletLobbyFloatLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.field, _field)) {
      oldWidget.field.removeListener(_syncTicker);
      _field.addListener(_syncTicker);
    }
    if (!widget.visible) _cancelPress();
    _syncTicker();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _field.removeListener(_syncTicker);
    _ticker.dispose();
    super.dispose();
  }

  /// 보이고 사람이 있을 때만 시간을 흘립니다.
  void _syncTicker() {
    if (!widget.visible) _field.dropLeaving();
    final run = widget.visible && _field.floaters.isNotEmpty;
    if (run && !_ticker.isActive) {
      _last = Duration.zero;
      unawaited(_ticker.start());
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final delta = elapsed - _last;
    _last = elapsed;
    _field.advance(delta.inMicroseconds / Duration.microsecondsPerSecond);
  }

  Offset _toField(Offset global) {
    final box = context.findRenderObject()! as RenderBox;
    return box.globalToLocal(global) / LobbyMetrics.of(context).scale;
  }

  void _onDown(LobbyFloater floater, PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _pressed = floater;
    _pressedAt = _toField(event.position);
    _movedAt = event.timeStamp;
    _holdTimer = Timer(LobbyFloatSpec.hold, _grab);
  }

  void _grab() {
    _holdTimer?.cancel();
    final floater = _pressed;
    if (floater == null || floater.held) return;
    _field.grab(floater, _pressedAt);
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final point = _toField(event.position);
    if (!_field.isHolding &&
        (point - _pressedAt).distance > LobbyFloatSpec.holdSlop) {
      _grab();
    }
    final elapsed = event.timeStamp - _movedAt;
    _movedAt = event.timeStamp;
    _field.drag(point, elapsed.inMicroseconds / Duration.microsecondsPerSecond);
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final floater = _pressed;
    if (_field.isHolding) {
      _field.release();
    } else if (floater != null) {
      _field.poke(floater, _pressedAt);
    }
    _cancelPress();
  }

  void _cancelPress() {
    _holdTimer?.cancel();
    if (_field.isHolding) _field.release();
    _pointer = null;
    _pressed = null;
  }

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final size = m.size / m.scale;
    _field.configure(size: size, obstacles: widget.obstacles(size));
    return IgnorePointer(
      ignoring: !widget.visible,
      child: AnimatedOpacity(
        opacity: widget.visible ? 1 : 0,
        duration: LobbyFloatSpec.fade,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: LobbyFloatPainter(
                      field: _field,
                      images: widget.images,
                      scale: m.scale,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomMultiChildLayout(
                delegate: _FloatLayout(field: _field, scale: m.scale),
                children: <Widget>[
                  for (final floater in _field.present) ...<Widget>[
                    LayoutId(
                      key: ValueKey<String>('body-${floater.player.id}'),
                      id: _BodySlot(floater.player.id),
                      child: Listener(
                        key: ValueKey<String>(
                          'lobby-float-${floater.player.id}',
                        ),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) => _onDown(floater, event),
                        onPointerMove: _onMove,
                        onPointerUp: _onUp,
                        onPointerCancel: (event) {
                          if (event.pointer == _pointer) _cancelPress();
                        },
                      ),
                    ),
                    LayoutId(
                      key: ValueKey<String>('tag-${floater.player.id}'),
                      id: _TagSlot(floater.player.id),
                      child: _NameTag(
                        floater: floater,
                        animate: !_field.reduceMotion,
                        onRemove: floater.player.canRemove
                            ? widget.onRemovePlayer
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 손에 잡힌 캐릭터를 버튼·판보다 위에 그리는 층입니다. 터치는 받지 않습니다.
class TabletLobbyFloatHeldLayer extends StatelessWidget {
  const TabletLobbyFloatHeldLayer({
    super.key,
    required this.field,
    required this.images,
  });

  final LobbyFloatField field;
  final LobbyFloatImages images;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: LobbyFloatPainter(
          field: field,
          images: images,
          scale: LobbyMetrics.of(context).scale,
          heldOnly: true,
        ),
      ),
    ),
  );
}

@immutable
class _BodySlot {
  const _BodySlot(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is _BodySlot && other.id == id;

  @override
  int get hashCode => Object.hash(_BodySlot, id);
}

@immutable
class _TagSlot {
  const _TagSlot(this.id);

  final String id;

  @override
  bool operator ==(Object other) => other is _TagSlot && other.id == id;

  @override
  int get hashCode => Object.hash(_TagSlot, id);
}

/// 캐릭터를 따라 손 닿는 곳과 이름표를 놓습니다. 이름표는 화면 밖으로 잘리지
/// 않게 가장자리에서 멈춥니다.
class _FloatLayout extends MultiChildLayoutDelegate {
  _FloatLayout({required this.field, required this.scale})
    : super(relayout: field);

  final LobbyFloatField field;
  final double scale;

  @override
  void performLayout(Size size) {
    for (final floater in field.present) {
      final center = floater.position * scale;
      final body = _BodySlot(floater.player.id);
      if (hasChild(body)) {
        final radius = LobbyFloatSpec.radius * scale;
        layoutChild(body, BoxConstraints.tight(Size.square(radius * 2)));
        positionChild(body, center - Offset(radius, radius));
      }
      final tag = _TagSlot(floater.player.id);
      if (hasChild(tag)) {
        final tagSize = layoutChild(tag, BoxConstraints.loose(size));
        final edge = LobbyFloatSpec.tagEdge * scale;
        final last = size.width - edge - tagSize.width;
        final left = center.dx - tagSize.width / 2;
        positionChild(
          tag,
          Offset(
            last < edge ? edge : left.clamp(edge, last),
            center.dy + LobbyFloatSpec.tagTop * scale,
          ),
        );
      }
    }
    // 목록이 막 바뀐 프레임에 아직 남아 있는 자식은 없습니다. 층이 목록과 함께
    // 다시 그려지므로 자식과 [field]의 사람 수는 늘 같습니다.
  }

  @override
  bool shouldRelayout(_FloatLayout oldDelegate) =>
      oldDelegate.scale != scale || !identical(oldDelegate.field, field);
}

/// 캐릭터 아래에 붙는 이름표입니다.
class _NameTag extends StatelessWidget {
  const _NameTag({
    required this.floater,
    required this.animate,
    required this.onRemove,
  });

  final LobbyFloater floater;
  final bool animate;
  final ValueChanged<LobbyPlayerView>? onRemove;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final player = floater.player;
    final gray = floater.isGray;
    final remove = onRemove;
    final tag = Container(
      height: m.px(LobbyFloatSpec.tagHeight),
      padding: EdgeInsets.only(
        left: m.px(LobbyFloatSpec.tagPadding),
        right: remove == null ? m.px(LobbyFloatSpec.tagPadding) : 0,
      ),
      decoration: LobbyProtoStyle.glass(
        m.scale,
        radius: LobbyFloatSpec.tagHeight / 2,
        opacity: .94,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ConstrainedBox(
            constraints: BoxConstraints(
              // '연결 끊김'이 붙으면 옆 사람 이름표와 닿지 않게 이름을 줄입니다.
              maxWidth: m.px(LobbyFloatSpec.nameMaxWidth) * (gray ? .6 : 1),
            ),
            child: MosiFitText(
              player.name,
              style: LobbyProtoStyle.text(
                m.px(LobbyFloatSpec.nameFont),
                weight: FontWeight.w700,
                color: gray ? LobbyProtoStyle.textSubtle : LobbyProtoStyle.ink,
                locale: locale,
              ),
            ),
          ),
          if (gray) ...<Widget>[
            SizedBox(width: m.px(LobbyFloatSpec.tagGap)),
            MosiText(
              TabletLobbyText.offline,
              style: LobbyProtoStyle.text(
                m.px(LobbyFloatSpec.noteFont),
                color: LobbyProtoStyle.textSubtle,
                locale: locale,
              ),
            ),
          ] else if (player.isNew) ...<Widget>[
            SizedBox(width: m.px(LobbyFloatSpec.tagGap)),
            MosiText(
              'NEW',
              style: LobbyProtoStyle.text(
                m.px(LobbyFloatSpec.newFont),
                weight: FontWeight.w900,
                color: LobbyProtoStyle.fresh,
              ),
            ),
          ],
          if (remove != null)
            MosiPressable(
              onPressed: () => remove(player),
              semanticLabel: TabletLobbyText.kickLabel(player.name),
              haptic: true,
              builder: (context, pressed) => SizedBox(
                width: m.px(LobbyFloatSpec.kickTouch),
                height: m.px(LobbyFloatSpec.tagHeight),
                child: Center(
                  child: Container(
                    width: m.px(LobbyFloatSpec.kickIcon),
                    height: m.px(LobbyFloatSpec.kickIcon),
                    decoration: BoxDecoration(
                      color: pressed
                          ? LobbyProtoStyle.primarySoft
                          : LobbyProtoStyle.inkA(.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: m.px(LobbyFloatSpec.nameFont),
                      color: LobbyProtoStyle.textBody,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (!animate) return tag;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: LobbyFloatSpec.tagIn,
      curve: LobbyFloatSpec.tagCurve,
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: tag,
    );
  }
}
