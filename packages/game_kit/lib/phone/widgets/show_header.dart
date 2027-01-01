// [show_header.dart] 는 새 디자인 게임 휴대폰의 머리줄을 그리는 파일이다.
//
// - [Package] : 공용(러시안 룰렛·파이널콜·윷놀이)
// - [Widget] : 내 얼굴과 '나' 표시, 닉네임, 남은 시간 고리, 메뉴 버튼
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/game_menu.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown_face.dart';
import 'package:game_kit/shared/widgets/time_up_warning.dart';

/// 머리줄의 색입니다. 게임 바탕에 맞춰 바꿔 씁니다.
class ShowPhoneHeaderStyle {
  const ShowPhoneHeaderStyle({
    required this.foreground,
    this.ring = const Color(0xFFFFD24D),
    this.urgent = const Color(0xFFF0323C),
  });

  final Color foreground;
  final Color ring;
  final Color urgent;

  static const badge = Color(0xFFFFC93C);
  static const badgeText = Color(0xFF1B1530);
  static const faceFill = Color(0xFFE9E4FF);
}

class ShowPhoneHeader extends StatelessWidget {
  const ShowPhoneHeader({
    super.key,
    required this.characterId,
    required this.nickname,
    required this.style,
    this.expiresAt,
    this.totalSeconds = 30,
    this.showTimer = false,
    this.warnsTimeUp = false,
    this.rules,
    this.onExit,
    this.ring,
    this.below,
  });

  static const height = 58.0;

  final String? characterId;
  final String nickname;
  final ShowPhoneHeaderStyle style;

  /// 마감 시각(서버 기준 ms)입니다. [showTimer]일 때만 고리를 그립니다.
  final int? expiresAt;
  final int totalSeconds;
  final bool showTimer;
  final bool warnsTimeUp;

  /// 얼굴 테두리 색입니다. 없으면 글자색을 씁니다.
  final Color? ring;

  /// 닉네임 아래 한 줄입니다(예: 윷놀이의 나온 말).
  final Widget? below;

  /// 메뉴에서 여는 규칙 화면입니다.
  final WidgetBuilder? rules;

  /// 메뉴에서 '나가기'를 누르면 부릅니다. null이면 메뉴가 없습니다.
  final void Function(Offset origin)? onExit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      children: [
        ShowPhoneFace(
          characterId: characterId,
          size: height,
          ring: ring ?? style.foreground,
          ringWidth: 4,
          me: true,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: MosiText(
                  nickname,
                  maxLines: 1,
                  style: MosiFonts.sans(
                    size: 21,
                    weight: FontWeight.w900,
                    color: style.foreground,
                  ),
                ),
              ),
              if (below case final line?)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: line,
                ),
            ],
          ),
        ),
        if (showTimer) ...[
          const SizedBox(width: 8),
          ShowPhoneTimer(
            expiresAt: expiresAt,
            totalSeconds: totalSeconds,
            warnsTimeUp: warnsTimeUp,
            style: style,
          ),
        ],
        if ((rules, onExit) case (final rules?, final onExit?)) ...[
          const SizedBox(width: 8),
          PhoneGameMenu(rules: rules, onExit: onExit),
        ],
      ],
    ),
  );
}

/// 남은 시간을 줄어드는 고리와 숫자로 보여 줍니다.
///
/// [warnsTimeUp]은 내 차례에만 켭니다. 마지막 10초의 화면 경고와 5초의 초읽기 소리가 붙습니다.
class ShowPhoneTimer extends StatelessWidget {
  const ShowPhoneTimer({
    super.key,
    required this.expiresAt,
    required this.style,
    this.totalSeconds = 30,
    this.warnsTimeUp = false,
  });

  final int? expiresAt;
  final int totalSeconds;
  final bool warnsTimeUp;
  final ShowPhoneHeaderStyle style;

  @override
  Widget build(BuildContext context) {
    Widget ring(BuildContext _, Duration? remaining) => _TimerRing(
      seconds: remaining == null
          ? totalSeconds
          : (remaining.inMilliseconds / 1000).ceil().clamp(0, totalSeconds),
      total: totalSeconds,
      style: style,
    );
    return warnsTimeUp
        ? GameTurnCountdownFace(
            expiresAt: expiresAt,
            warnsTimeUp: true,
            builder: ring,
          )
        : GameTurnCountdown(expiresAt: expiresAt, builder: ring);
  }
}

/// 동그란 캐릭터 얼굴입니다. [me]면 노란 '나' 표시를 붙입니다.
class ShowPhoneFace extends StatelessWidget {
  const ShowPhoneFace({
    super.key,
    required this.characterId,
    required this.size,
    required this.ring,
    this.ringWidth = 6,
    this.me = false,
  });

  final String? characterId;
  final double size;
  final Color ring;
  final double ringWidth;
  final bool me;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: size,
          height: size,
          padding: EdgeInsets.all(ringWidth),
          decoration: BoxDecoration(shape: BoxShape.circle, color: ring),
          child: ClipOval(
            child: ColoredBox(
              color: ShowPhoneHeaderStyle.faceFill,
              child: MosiFace(
                characterId: characterId,
                size: size - ringWidth * 2,
              ),
            ),
          ),
        ),
        if (me)
          Positioned(
            right: -5,
            bottom: -4,
            child: Container(
              height: 24,
              constraints: const BoxConstraints(minWidth: 24),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ShowPhoneHeaderStyle.badge,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: MosiText(
                GameLocale.select(ko: '나', en: 'Me', zhHans: '我', zhHant: '我'),
                style: MosiFonts.sans(
                  size: 13,
                  weight: FontWeight.w900,
                  color: ShowPhoneHeaderStyle.badgeText,
                  height: 1.2,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.seconds,
    required this.total,
    required this.style,
  });

  final int seconds;
  final int total;
  final ShowPhoneHeaderStyle style;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 52,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: seconds / math.max(1, total)),
      duration: const Duration(seconds: 1),
      builder: (_, value, child) => CustomPaint(
        painter: _RingPainter(
          value,
          style.foreground.withValues(alpha: .2),
          seconds <= MosiTimeUpWarning.threshold.inSeconds
              ? style.urgent
              : style.ring,
        ),
        child: child,
      ),
      child: Center(
        child: MosiText(
          '$seconds',
          style: MosiFonts.sans(
            size: 20,
            weight: FontWeight.w900,
            color: style.foreground,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.back, this.front);
  final double value;
  final Color back;
  final Color front;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 22, paint..color = back);
    if (value <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: 22),
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      paint..color = front,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.front != front;
}

/// 기다리는 동안 차례로 튀는 점 세 개입니다.
class ShowPhoneDots extends StatefulWidget {
  const ShowPhoneDots({super.key, required this.color});
  final Color color;

  @override
  State<ShowPhoneDots> createState() => _ShowPhoneDotsState();
}

class _ShowPhoneDotsState extends State<ShowPhoneDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
    } else {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(
                0,
                -6 *
                    math.max(
                      0,
                      math.sin((_controller.value * 2 - i * .28) * math.pi),
                    ),
              ),
              child: Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 4.5),
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
