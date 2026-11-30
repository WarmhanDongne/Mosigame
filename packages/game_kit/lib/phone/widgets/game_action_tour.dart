// [game_action_tour.dart] 게임이 시작되기 전에 한 번만 도는 조작 안내 투어이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 조작할 자리만 밝히고 나머지를 어둡게 덮는 안내 레이어
//
// 즉, 튜토리얼을 보지 않고 바로 들어온 사람에게 어디를 눌러야 하는지 한 번만
// 알려 주기 위해 필요한 파일이다.
//
// 디자인: Claude Design '모시겜 조작 안내 모션 · 화면이 스스로'.
// 튜토리얼과는 별개입니다. 규칙을 가르치지 않고 '어디를 누르는지'만 짚습니다.

// ========================[ import ]==========================
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================

/// 투어의 한 칸입니다. [rect]만 밝히고 나머지는 어둡게 덮습니다.
class GameTourStep {
  const GameTourStep({
    required this.rect,
    required this.caption,
    this.radius = 22,
    this.captionTop,
    this.hold = const Duration(milliseconds: 1500),
  });

  /// 밝힐 자리입니다(화면 기준 좌표).
  final Rect rect;

  /// 어두워진 쪽에 두는 한 줄 설명입니다.
  final String caption;

  /// 밝힐 자리의 둥근 모서리입니다.
  final double radius;

  /// 설명을 둘 y좌표입니다. 비우면 위·아래 중 넓은 쪽 가운데에 둡니다.
  final double? captionTop;

  /// 이 칸을 보여 주는 시간입니다.
  final Duration hold;
}

/// 조작 안내 투어입니다. 칸을 차례로 돌고, 다 돌면 [onFinished]를 부릅니다.
///
/// 화면에 손을 대면 즉시 멈추고 같은 콜백을 부릅니다(손가락은 아래 화면까지
/// 그대로 전달됩니다). 밝힌 자리 안에는 아무것도 그리지 않아 실제 화면이
/// 그대로 보이고, 테두리 불빛과 빛 스윕만 그 자리를 가리킵니다.
///
/// 모션 줄이기 설정에서는 빛이 흐르지 않고 어둠과 설명만 남습니다.
class GameActionTour extends StatefulWidget {
  const GameActionTour({
    super.key,
    required this.steps,
    required this.onFinished,
    this.shade = const Color(0xC20A0618),
    this.glow = const Color(0xFFC9A25B),
    this.captionColor = const Color(0xFFF2EADB),
    this.captionSize = 18,
    this.startDelay = const Duration(milliseconds: 1200),
  });

  /// 차례로 밝힐 자리들입니다. 비어 있으면 아무것도 하지 않습니다.
  final List<GameTourStep> steps;

  /// 투어가 끝났을 때(또는 손을 대어 멈췄을 때) 호출됩니다.
  final VoidCallback onFinished;

  /// 조작할 곳이 아닌 영역을 덮는 색입니다.
  final Color shade;

  /// 밝힌 자리 테두리 불빛입니다. 게임 강조색을 넣어 주세요.
  final Color glow;

  final Color captionColor;
  final double captionSize;

  /// 화면이 자리를 잡을 시간입니다. 이만큼 기다렸다가 시작합니다.
  final Duration startDelay;

  @override
  State<GameActionTour> createState() => _GameActionTourState();
}

class _GameActionTourState extends State<GameActionTour>
    with TickerProviderStateMixin {
  static const _fadeDuration = Duration(milliseconds: 260);
  static const _exitDuration = Duration(milliseconds: 200);

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: _fadeDuration,
    reverseDuration: _exitDuration,
  );

  /// 테두리 불빛과 빛 스윕을 함께 움직이는 시계입니다.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  final List<Timer> _timers = [];
  int _step = -1;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    if (widget.steps.isEmpty) {
      // 보여 줄 칸이 없으면 바로 끝냅니다(호출부가 기록까지 처리합니다).
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    _timers.add(Timer(widget.startDelay, _start));
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _fade.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _start() {
    if (!mounted) return;
    setState(() => _step = 0);
    _fade.forward();
    _pulse.repeat();
    _scheduleNext();
  }

  /// 이번 칸을 다 보여 준 뒤 다음 칸으로 넘어갑니다.
  void _scheduleNext() {
    final step = widget.steps[_step];
    _timers.add(
      Timer(step.hold, () {
        if (!mounted || _finished) return;
        if (_step + 1 >= widget.steps.length) {
          _finish();
          return;
        }
        setState(() => _step += 1);
        _scheduleNext();
      }),
    );
  }

  /// 화면에 손이 닿으면 즉시 걷습니다.
  void _handlePointer(PointerDownEvent event) => _finish();

  void _finish() {
    if (_finished) return;
    _finished = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    if (!mounted) {
      widget.onFinished();
      return;
    }
    _pulse.stop();
    _fade.reverse().whenComplete(() {
      if (mounted) setState(() {});
      widget.onFinished();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_step < 0 || (_finished && _fade.value == 0)) {
      return const SizedBox.shrink();
    }
    final step = widget.steps[_step];
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Positioned.fill(
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _handlePointer,
        child: AnimatedBuilder(
          animation: Listenable.merge([_fade, _pulse]),
          builder: (context, _) {
            final fade = Curves.easeOut.transform(_fade.value);
            if (fade <= 0) return const SizedBox.shrink();
            return CustomPaint(
              painter: _TourPainter(
                rect: step.rect,
                radius: step.radius,
                shade: widget.shade,
                glow: widget.glow,
                fade: fade,
                pulse: reduceMotion ? 0 : _pulse.value,
                sweep: !reduceMotion,
              ),
              child: Stack(children: [_caption(context, step, fade)]),
            );
          },
        ),
      ),
    );
  }

  /// 어두워진 쪽 가운데에 한 줄 설명을 둡니다.
  Widget _caption(BuildContext context, GameTourStep step, double fade) {
    final size = MediaQuery.sizeOf(context);
    final above = step.rect.top;
    final below = size.height - step.rect.bottom;
    final top =
        step.captionTop ??
        (above >= below ? above / 2 - 16 : step.rect.bottom + below / 2 - 16);
    return Positioned(
      left: 24,
      right: 24,
      top: top.clamp(8.0, size.height - 60),
      child: Opacity(
        opacity: fade,
        child: Text(
          step.caption,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: widget.captionSize,
            fontWeight: FontWeight.w700,
            height: 1.45,
            color: widget.captionColor,
            shadows: const [
              Shadow(
                color: Color(0xE6000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 밝힐 자리만 남기고 덮은 뒤, 그 자리 테두리에 불빛과 빛 스윕을 그립니다.
class _TourPainter extends CustomPainter {
  const _TourPainter({
    required this.rect,
    required this.radius,
    required this.shade,
    required this.glow,
    required this.fade,
    required this.pulse,
    required this.sweep,
  });

  final Rect rect;
  final double radius;
  final Color shade;
  final Color glow;
  final double fade;

  /// 0 → 1 로 반복하는 값입니다. 0이면 움직이지 않습니다.
  final double pulse;
  final bool sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final full = Offset.zero & size;

    // 조작할 곳만 남기고 덮습니다. saveLayer + dstOut은 iOS에서 첫 합성
    // 프레임의 오프스크린 버퍼가 흰색으로 잠깐 보일 수 있어 사용하지 않습니다.
    // evenOdd 경로는 별도 레이어 없이 같은 투명 구멍을 그립니다.
    final shadePath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addRRect(hole);
    canvas.drawPath(
      shadePath,
      Paint()..color = shade.withValues(alpha: shade.a * fade),
    );

    // 테두리 불빛이 숨 쉽니다.
    final breath = pulse == 0 ? 1.0 : .55 + .45 * (1 - (pulse * 2 - 1).abs());
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = glow.withValues(alpha: fade * breath),
    );
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = glow.withValues(alpha: .45 * fade * breath)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // 밝힌 자리를 빛이 한 번 지나갑니다.
    if (!sweep) return;
    canvas.save();
    canvas.clipRRect(hole);
    final band = rect.width * .34;
    final travel = rect.left - band + (rect.width + band * 2) * pulse;
    canvas.drawRect(
      Rect.fromLTWH(travel, rect.top, band, rect.height),
      Paint()
        ..shader = LinearGradient(
          colors: [
            glow.withValues(alpha: 0),
            glow.withValues(alpha: .20 * fade),
            glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(travel, rect.top, band, rect.height)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TourPainter oldDelegate) =>
      oldDelegate.rect != rect ||
      oldDelegate.fade != fade ||
      oldDelegate.pulse != pulse ||
      oldDelegate.radius != radius;
}

//==========[ 본 적 있음 기록 ]==========
/// 조작 안내 투어를 본 적 있는지 기기에 남깁니다.
///
/// 튜토리얼 기록([TutorialSeenStore])과 열쇠를 나눠 둡니다. 튜토리얼을 본
/// 사람에게도 투어는 한 번 돌 수 있고, 반대도 됩니다. 기기 기준이라 다른
/// 기기에서는 한 번 더 보게 되며, 그때도 손을 대면 바로 걷힙니다.
abstract final class GameTourSeenStore {
  static String _key(String uid, String gameId) =>
      'mosigame.actionTourSeen.$uid.$gameId';

  static Future<bool> isSeen(String uid, String gameId) async {
    if (uid.isEmpty) return true;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(uid, gameId)) ?? false;
  }

  static Future<void> markSeen(String uid, String gameId) async {
    if (uid.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(uid, gameId), true);
  }
}
