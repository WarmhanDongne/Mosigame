import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/widgets/player_layout_editor.dart';

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: MosiFonts.bodyFamily(const Locale('ko')),
      fontFamilyFallback: MosiFonts.fallbacks(const Locale('ko')),
    ),
    title: '자리 이동 안내 2안 · 승인 전 시안',
    home: const _Options(),
  ),
);

/// 실제 편집기에 포인터를 전달해 카드 교환을 시연합니다.
/// 이 파일은 앱에서 import하지 않으며 Firebase와 연결하지 않습니다.
class _Options extends StatefulWidget {
  const _Options();
  @override
  State<_Options> createState() => _OptionsState();
}

class _OptionsState extends State<_Options>
    with SingleTickerProviderStateMixin {
  final _stage = GlobalKey();
  late final AnimationController _clock;
  int _variant = 0;
  int _revision = 0;
  int _count = 4;
  Offset? _from;
  Offset? _to;
  bool _down = false;
  Offset? _lastPointerPosition;
  static const _pointer = 991;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addListener(_tick);
  }

  Offset? _center(String uid) {
    Offset? result;
    void visit(Element element) {
      if (element.widget.key == ValueKey(uid)) {
        final box = element.findRenderObject();
        if (box is RenderBox && box.hasSize) {
          result = box.localToGlobal(box.size.center(Offset.zero));
        }
      }
      element.visitChildren(visit);
    }

    final context = _stage.currentContext;
    if (context is Element) visit(context);
    return result;
  }

  Offset _point(double t) {
    final from = _from!;
    final to = _to!;
    final delta = to - from;
    final normal = delta.distance == 0
        ? Offset.zero
        : Offset(-delta.dy, delta.dx) / delta.distance;
    return Offset.lerp(from, to, t)! +
        normal * (_variant == 0 ? 0 : math.sin(t * math.pi) * 65);
  }

  void _release() {
    if (!_down) return;
    GestureBinding.instance.handlePointerEvent(
      PointerUpEvent(pointer: _pointer, position: _point(1)),
    );
    _down = false;
  }

  void _tick() {
    if (_from == null || _to == null) return;
    final progress = ((_clock.value - .2) / .65).clamp(0.0, 1.0);
    if (_clock.value >= .2 && !_down && _clock.value < .85) {
      _down = true;
      _lastPointerPosition = _from;
      GestureBinding.instance.handlePointerEvent(
        PointerDownEvent(pointer: _pointer, position: _from!),
      );
    }
    if (_down) {
      final position = _point(Curves.easeInOut.transform(progress));
      GestureBinding.instance.handlePointerEvent(
        PointerMoveEvent(
          pointer: _pointer,
          position: position,
          delta: position - _lastPointerPosition!,
        ),
      );
      _lastPointerPosition = position;
      if (_clock.value >= .85) _release();
    }
    setState(() {});
  }

  void _play() {
    _clock.stop();
    _release();
    _from = _center('seat-a');
    _to = _center('seat-b');
    if (_from != null && _to != null) _clock.forward(from: 0);
  }

  @override
  void dispose() {
    _release();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        SafeArea(
          bottom: false,
          child: Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < 2; i++)
                ChoiceChip(
                  label: Text(i == 0 ? '1안 · 직선 화살표' : '2안 · 곡선 화살표'),
                  selected: _variant == i,
                  onSelected: _clock.isAnimating
                      ? null
                      : (_) => setState(() {
                          _variant = i;
                        }),
                ),
              DropdownButton<int>(
                value: _count,
                items: [2, 4, 6]
                    .map((n) => DropdownMenuItem(value: n, child: Text('$n명')))
                    .toList(),
                onChanged: _clock.isAnimating
                    ? null
                    : (n) => setState(() {
                        _count = n!;
                        _revision++;
                        _from = null;
                      }),
              ),
              FilledButton(
                onPressed: _clock.isAnimating ? null : _play,
                child: const Text('이동 안내 재생'),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('카드를 상대 자리로 끌면 서로 바뀌어요 · 직접 드래그도 가능'),
        ),
        Expanded(
          child: Stack(
            key: _stage,
            children: [
              PlayerLayoutEditor(
                key: ValueKey('editor-$_revision'),
                initialLayout: PlayerLayoutModel(
                  players: List.generate(
                    _count,
                    (i) => PlayerLayoutPlayer(
                      uid: i == 0
                          ? 'seat-a'
                          : i == 1
                          ? 'seat-b'
                          : 'seat-$i',
                      nickname: ['물안경', '양동이', '팝콘', '전등', '후드', '주사위'][i],
                      characterId: [
                        'kindbear',
                        'whale',
                        'frog',
                        'bee',
                        'hedgehog',
                        'dice',
                      ][i],
                      seatIndex: i,
                    ),
                  ),
                ),
                tableColor: MosiSeatTheme.finalCall.table,
                seatTheme: MosiSeatTheme.finalCall,
                zoomHandoff: false,
                onPrepare: (_) async => true,
                onComplete: (_) => setState(() {
                  _revision++;
                  _from = null;
                }),
                onCancel: () async => false,
              ),
              if (_clock.isAnimating && _from != null && _to != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _Arrow(
                        from:
                            (_stage.currentContext!.findRenderObject()
                                    as RenderBox)
                                .globalToLocal(_from!),
                        to:
                            (_stage.currentContext!.findRenderObject()
                                    as RenderBox)
                                .globalToLocal(_to!),
                        curved: _variant == 1,
                        color: MosiSeatTheme.finalCall.button,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Arrow extends CustomPainter {
  const _Arrow({
    required this.from,
    required this.to,
    required this.curved,
    required this.color,
  });
  final Offset from;
  final Offset to;
  final bool curved;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final delta = to - from;
    if (delta.distance < 1) return;
    final unit = delta / delta.distance;
    final normal = Offset(-unit.dy, unit.dx);
    final start = from + unit * 45 - const Offset(0, 85);
    final end = to - unit * 45 - const Offset(0, 85);
    final midpoint = (start + end) / 2;
    final inside = midpoint + normal * 100;
    final outside = midpoint - normal * 100;
    final boardCenter = size.center(Offset.zero);
    final control = !curved
        ? midpoint
        : (outside - boardCenter).distance >= (inside - boardCenter).distance
        ? outside
        : inside;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy),
      paint,
    );
    final tangent = (end - control) / (end - control).distance;
    final side = Offset(-tangent.dy, tangent.dx);
    canvas.drawPath(
      Path()
        ..moveTo(
          (end - tangent * 18 + side * 10).dx,
          (end - tangent * 18 + side * 10).dy,
        )
        ..lineTo(end.dx, end.dy)
        ..lineTo(
          (end - tangent * 18 - side * 10).dx,
          (end - tangent * 18 - side * 10).dy,
        ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _Arrow oldDelegate) =>
      oldDelegate.from != from ||
      oldDelegate.to != to ||
      oldDelegate.curved != curved ||
      oldDelegate.color != color;
}
