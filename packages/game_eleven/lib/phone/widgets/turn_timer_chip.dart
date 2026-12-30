// [turn_timer_chip.dart] 는 ELEVEN 휴대폰 상단 상태 칩 안의 '내 차례 남은 시간' 칩 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 남은 시간 m:ss 칩 + P05-W 10초 남음 경고(칩 맥박·화면 번쩍임)
// - [Design] : 'ELEVEN - 12/3 최신' NoirPhoneTimeWarn(P05-W · 10초 남음 경고)
//
// 즉, 휴대폰 칩·태블릿 링·화면 번쩍임이 같은 10초([ElevenV2TimeWarnMotion.isWarning])에
// 켜지도록 휴대폰 쪽 타이머를 한곳에 모으기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

//=======================내 차례 남은 시간 칩==============================
/// 휴대폰 상단 상태 칩 오른쪽의 `m:ss` 남은 시간 칩입니다.
///
/// - 남은 시간이 [ElevenV2RingMotion.warnFrom](10초) 이하가 되면 칩이 1초마다 빨갛게
///   맥박치고, 화면 전체에 P05-W 번쩍임이 깔립니다(조작은 막지 않음).
/// - [visible]이 false거나 [turnDeadlineAt]이 없으면 아무것도 그리지 않습니다.
///   **내가 낼 차례(`canSubmit`)에만 true로 넘깁니다.** 남의 차례에 깜빡이면 자기
///   차례로 착각합니다.
/// - 0:00 이후 자동 제출(P06)은 서버·화면 상태가 처리하므로 이 칩은 시간만 보여 줍니다.
class ElevenPhoneTurnTimerChip extends StatelessWidget {
  const ElevenPhoneTurnTimerChip({
    super.key,
    required this.turnDeadlineAt,
    required this.visible,
    this.nowMillis,
  });

  /// 내 차례 마감 시각(서버 기준 밀리초)입니다.
  final int? turnDeadlineAt;

  /// 칩을 그릴지입니다. 내가 낼 차례일 때만 true입니다.
  final bool visible;

  /// 시험·Preview용 시각 주입 지점입니다. 기본값은 서버 보정 시계입니다.
  final int Function()? nowMillis;

  @override
  Widget build(BuildContext context) {
    if (!visible || turnDeadlineAt == null) return const SizedBox.shrink();
    return GameTurnCountdown(
      expiresAt: turnDeadlineAt,
      nowMillis: nowMillis,
      warnsTimeUp: true,
      warnThreshold: ElevenV2RingMotion.warnFrom,
      warningBuilder: ElevenTimeWarningFlash.builder,
      builder: (context, remaining) {
        final seconds = ((remaining?.inMilliseconds ?? 0) + 999) ~/ 1000;
        final label =
            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
        if (!ElevenV2TimeWarnMotion.isWarning(remaining)) {
          return _TimerFace(label: label, pulse: 1);
        }
        // 초가 바뀔 때마다 새 맥박을 한 번 시작합니다.
        return _PulsingTimerFace(key: ValueKey(seconds), label: label);
      },
    );
  }
}

/// 경고 구간의 칩. 붙는 순간 맥박을 한 번 재생합니다.
class _PulsingTimerFace extends StatefulWidget {
  const _PulsingTimerFace({super.key, required this.label});

  final String label;

  @override
  State<_PulsingTimerFace> createState() => _PulsingTimerFaceState();
}

class _PulsingTimerFaceState extends State<_PulsingTimerFace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: ElevenV2TimeWarnMotion.period,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      // 움직이지 않고 경고 색(빨강 바탕·잉크 글자)으로 고정합니다.
      if (_controller.isAnimating) _controller.stop();
      return _TimerFace(label: widget.label, pulse: 0, scale: false);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = (_controller.value / ElevenV2TimeWarnMotion.chipSettleAt)
            .clamp(0.0, 1.0);
        return _TimerFace(
          label: widget.label,
          pulse: ElevenV2TimeWarnMotion.chipCurve.transform(t),
        );
      },
    );
  }
}

/// 칩 모양. [pulse] 0 = 맥박 꼭대기(빨강·1.12배), 1 = 평소(잉크·크림·1배).
class _TimerFace extends StatelessWidget {
  const _TimerFace({
    required this.label,
    required this.pulse,
    this.scale = true,
  });

  final String label;
  final double pulse;
  final bool scale;

  @override
  Widget build(BuildContext context) {
    final background = Color.lerp(
      ElevenNoirColors.accentRed,
      ElevenNoirColors.ink,
      pulse,
    )!;
    final foreground = Color.lerp(
      ElevenNoirColors.ink,
      ElevenNoirColors.cream,
      pulse,
    )!;
    final factor = scale
        ? ElevenV2TimeWarnMotion.chipPeakScale +
              (1 - ElevenV2TimeWarnMotion.chipPeakScale) * pulse
        : 1.0;
    return Transform.scale(
      scale: factor,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(ElevenNoirRadius.timer),
        ),
        child: MosiText(label, style: ElevenNoirText.topBar(color: foreground)),
      ),
    );
  }
}
