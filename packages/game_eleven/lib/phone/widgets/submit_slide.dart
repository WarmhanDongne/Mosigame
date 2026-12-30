// [submit_slide.dart] 는 ELEVEN 휴대폰의 “밀어서 제출” 손잡이 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 끝까지(85%) 밀어야 제출, 덜 밀면 제자리로, 그냥 누르면 미는 버튼임을 알려 준다
//
// 화면 읽기 사용자는 두 번 탭으로 바로 제출할 수 있다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

// ============================================================

class ElevenSubmitSlide extends StatefulWidget {
  const ElevenSubmitSlide({
    super.key,
    required this.tileLabel,
    required this.onSubmit,
  });

  /// “백 7”처럼 지금 고른 타일 이름.
  final String tileLabel;
  final VoidCallback onSubmit;

  @override
  State<ElevenSubmitSlide> createState() => _ElevenSubmitSlideState();
}

class _ElevenSubmitSlideState extends State<ElevenSubmitSlide>
    with SingleTickerProviderStateMixin {
  static const _tapLimit = 4.0;
  static const _nudgeReach = 26.0;

  late final AnimationController _motion = AnimationController(vsync: this)
    ..addListener(() => setState(() {}));
  int? _pointer;
  double _downX = 0;
  double _slide = 0;

  /// 손을 뗀 자리. null이면 알려 주기(살짝 움직임) 중이다.
  double? _from;

  @override
  void didUpdateWidget(ElevenSubmitSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tileLabel != widget.tileLabel && _pointer == null) {
      _motion.stop();
      _slide = 0;
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  double get _offset {
    if (!_motion.isAnimating) return _slide;
    final t = _motion.value;
    final from = _from;
    return from == null
        ? _nudgeReach * ElevenEase.hump(ElevenEase.outCubic(t))
        : from * (1 - ElevenEase.outCubic(t));
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _motion.stop();
    _pointer = event.pointer;
    _downX = event.localPosition.dx;
  }

  void _move(PointerMoveEvent event) {
    // 끄는 중에 차례가 끝나면 화면에서 사라진 뒤에도 손가락 신호가 온다.
    if (!mounted || event.pointer != _pointer) return;
    final before = _slide;
    setState(() {
      _slide = (event.localPosition.dx - _downX).clamp(
        0.0,
        ElevenRoomMotion.slideTravel,
      );
    });
    const commit = ElevenRoomMotion.slideTravel * ElevenRoomMotion.slideCommit;
    if (before <= commit && _slide > commit) HapticFeedback.selectionClick();
  }

  void _up(PointerUpEvent event) {
    if (!mounted || event.pointer != _pointer) return;
    _pointer = null;
    if (_slide > ElevenRoomMotion.slideTravel * ElevenRoomMotion.slideCommit) {
      _submit();
      return;
    }
    _return(nudge: _slide < _tapLimit);
  }

  void _cancel(PointerCancelEvent event) {
    if (!mounted || event.pointer != _pointer) return;
    _pointer = null;
    _return(nudge: false);
  }

  void _return({required bool nudge}) {
    final still = MediaQuery.disableAnimationsOf(context);
    _from = nudge ? null : _slide;
    setState(() => _slide = 0);
    if (still) return;
    _motion
      ..duration = nudge ? ElevenRoomMotion.nudge : ElevenRoomMotion.slideBack
      ..forward(from: 0);
  }

  void _submit() {
    HapticFeedback.mediumImpact();
    setState(() => _slide = 0);
    widget.onSubmit();
  }

  @override
  Widget build(BuildContext context) {
    const rect = ElevenRoomLayout.slide;
    const knob = ElevenRoomLayout.slideKnob;
    final offset = _offset;
    return Semantics(
      container: true,
      button: true,
      label: ElevenScreenCopy.slideSemantics(widget.tileLabel),
      onTap: _submit,
      child: ExcludeSemantics(
        child: Container(
          width: rect.width,
          height: rect.height,
          decoration: BoxDecoration(
            color: ElevenRoomColors.button,
            borderRadius: BorderRadius.circular(ElevenRoomLayout.slideRadius),
            border: Border.all(
              color: ElevenRoomColors.buttonLine,
              width: ElevenNoirBorder.regular,
            ),
            boxShadow: const [
              BoxShadow(
                color: ElevenRoomColors.buttonLine,
                offset: Offset(0, ElevenRoomLayout.buttonDepth),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                left: 3,
                top: 3,
                width: knob.width + offset,
                height: knob.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: offset > 0
                        ? ElevenRoomColors.slideFill
                        : ElevenRoomColors.button,
                    borderRadius: BorderRadius.circular(
                      ElevenRoomLayout.slideKnobRadius,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                left: knob.width + 8,
                right: 8,
                child: Opacity(
                  opacity: (1 - offset / 110).clamp(0.0, 1.0),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        ElevenScreenCopy.slideToSubmit(widget.tileLabel),
                        maxLines: 1,
                        style: ElevenNoirText.body(
                          18,
                          weight: FontWeight.w900,
                          color: ElevenRoomColors.whiteText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 3 + offset,
                top: 3,
                width: knob.width,
                height: knob.height,
                child: Listener(
                  key: const ValueKey('eleven-phone-submit'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerMove: _move,
                  onPointerUp: _up,
                  onPointerCancel: _cancel,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ElevenRoomColors.slideKnob,
                      borderRadius: BorderRadius.circular(
                        ElevenRoomLayout.slideKnobRadius,
                      ),
                    ),
                    child: const CustomPaint(painter: _ChevronPainter()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 오른쪽을 가리키는 꺾쇠 두 개.
class _ChevronPainter extends CustomPainter {
  const _ChevronPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ElevenRoomColors.white;
    final center = size.center(Offset.zero);
    for (final x in const [-9.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(center.dx + x, center.dy - 8)
          ..relativeLineTo(8, 8)
          ..relativeLineTo(-8, 8),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ChevronPainter oldDelegate) => false;
}
