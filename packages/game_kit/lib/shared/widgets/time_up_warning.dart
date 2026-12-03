// [time_up_warning.dart] 는 여러 게임이 함께 사용하는 '마지막 5초' 경고 연출을 담당하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 남은 시간이 얼마 없을 때 화면 전체에 빨간 두근두근을 깔아 줌
//
// 즉, 게임마다 다시 만들지 않고 같은 급한 느낌을 주기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

// ============================================================

//=======================마지막 5초 경고==============================
/// 남은 시간이 [MosiTimeUpWarning.threshold] 이하일 때 화면 전체에 깔리는
/// 빨간 경고 연출입니다(확정 2안).
///
/// 가장자리에 진한 비네트가 깔리고 화면 전체가 옅게 붉어졌다 돌아옵니다.
/// 남은 초가 바뀔 때마다 **정확히 한 번** 두근합니다. 같은 초 안에서 반복하지
/// 않으므로 숫자보다 빨리 깜빡이거나 막판에 난잡하게 떨리지 않습니다.
///
/// 붙이는 방법: 각 게임 화면을 고칠 필요가 없습니다. 내 차례 타이머
/// (`GameTurnCountdown`/`GameTurnCountdownFace`)에 `warnsTimeUp: true`만
/// 넘기면, 타이머가 앱 최상위 [Overlay]에 이 연출을 꽂았다 뺍니다. 그래서
/// 게임마다 화면 구조가 달라도 **화면 전체**에 똑같이 깔립니다.
///
/// 조작은 막지 않습니다([IgnorePointer]). 휴대폰에서는 남의 차례를 구경하는
/// 동안 켜지지 않습니다(내 차례 타이머에만 붙이기 때문입니다). 태블릿은
/// 차례인 사람이 분명히 구분되는 게임(ELEVEN)만 예외로 켭니다.
abstract final class MosiTimeUpWarning {
  /// 이 시간 이하로 남으면 경고가 켜집니다.
  static const Duration threshold = Duration(seconds: 5);

  /// 초가 바뀐 직후 한 번 밝아졌다 가라앉는 시간입니다.
  ///
  /// 1초보다 짧게 끝내 다음 초 경고와 겹치지 않게 합니다.
  static const Duration pulseDuration = Duration(milliseconds: 620);

  /// 화면 전체에 옅게 덮이는 빨강입니다.
  static const Color flash = MosiColors.red;

  /// 가장자리 비네트 색입니다.
  static const Color vignette = Color(0xFFA81B2C);
}

/// 경고 연출을 직접 그릴 때 쓰는 모양입니다.
///
/// [secondsLeft]는 화면에 보이는 남은 초(올림)입니다. 초가 바뀔 때마다 새
/// 위젯으로 다시 붙으므로, 돌려준 위젯의 애니메이션은 `initState`에서 한 번만
/// 시작하면 초마다 정확히 한 번 재생됩니다.
typedef TimeUpWarningBuilder =
    Widget Function(BuildContext context, int secondsLeft);

//=======================오버레이 관리==============================
/// 타이머가 들고 있는 경고 연출 손잡이입니다.
///
/// [update]를 남은 시간이 바뀔 때마다 불러 주면 알아서 꽂고 뺍니다.
/// 위젯이 사라질 때 [dispose]를 부르지 않으면 연출이 남의 차례까지 남습니다.
class TimeUpWarningOverlay {
  OverlayEntry? _entry;
  final ValueNotifier<int> _secondsLeft = ValueNotifier<int>(0);
  bool _desiredActive = false;
  int _desiredSeconds = 0;
  bool _secondsUpdateScheduled = false;
  bool _disposed = false;
  int _insertGeneration = 0;
  TimeUpWarningBuilder? _builder;

  /// 켜져 있는지입니다.
  bool get isShowing => _entry != null;

  /// 남은 시간을 반영합니다. [enabled]가 꺼져 있거나 [threshold]보다 많이
  /// 남았으면 연출을 뺍니다.
  ///
  /// [threshold]의 기본값은 [MosiTimeUpWarning.threshold](5초)입니다. 게임
  /// 디자인이 다른 시점을 정한 경우에만 바꿉니다(예: ELEVEN 10초).
  /// [builder]를 넘기면 공용 연출 대신 그 위젯을 그립니다.
  ///
  /// **빌드 도중 불러도 됩니다.** 오버레이를 건드리는 일은 이 프레임 뒤로
  /// 미룹니다.
  void update(
    BuildContext context,
    Duration? remaining, {
    required bool enabled,
    Duration threshold = MosiTimeUpWarning.threshold,
    TimeUpWarningBuilder? builder,
  }) {
    if (_disposed) return;
    _builder = builder;
    final seconds = remaining == null
        ? null
        : (remaining.inMilliseconds / 1000).ceil();
    final active =
        enabled &&
        seconds != null &&
        seconds >= 1 &&
        seconds <= threshold.inSeconds;
    if (!active) {
      _desiredActive = false;
      _insertGeneration += 1;
      _scheduleRemove();
      return;
    }
    _desiredActive = true;
    _desiredSeconds = seconds;
    _scheduleSecondsUpdate();
    if (_entry != null) return;
    final generation = ++_insertGeneration;
    // 빌드 중일 수 있어 삽입을 다음 프레임으로 미룹니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed ||
          !_desiredActive ||
          generation != _insertGeneration ||
          _entry != null ||
          !context.mounted) {
        return;
      }
      // 게임 화면이 어떤 구조든 화면 전체를 덮도록 최상위 오버레이를 씁니다.
      final overlay = Overlay.maybeOf(context, rootOverlay: true);
      if (overlay == null) return;
      final entry = OverlayEntry(
        builder: (_) => ValueListenableBuilder<int>(
          valueListenable: _secondsLeft,
          builder: (context, seconds, _) {
            final custom = _builder;
            if (custom == null) return _TimeUpFlash(key: ValueKey(seconds));
            // 초마다 새 위젯으로 붙여 연출이 정확히 한 번 다시 시작되게 합니다.
            return KeyedSubtree(
              key: ValueKey(seconds),
              child: IgnorePointer(child: custom(context, seconds)),
            );
          },
        ),
      );
      _entry = entry;
      overlay.insert(entry);
    });
  }

  void _scheduleSecondsUpdate() {
    if (_secondsUpdateScheduled) return;
    _secondsUpdateScheduled = true;
    // update는 타이머의 build에서 호출됩니다. 여기서 곧바로 notifier를
    // 바꾸면 연출 위젯이 build 도중 다시 그려져 예외가 나므로 프레임 뒤에
    // 가장 마지막 초 값만 한 번 전달합니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _secondsUpdateScheduled = false;
      if (_disposed || !_desiredActive) return;
      _secondsLeft.value = _desiredSeconds;
    });
  }

  void _scheduleRemove() {
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (entry.mounted) entry.remove();
    });
  }

  /// 타이머가 사라질 때 부릅니다.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _desiredActive = false;
    _insertGeneration += 1;
    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) entry.remove();
    _secondsLeft.dispose();
  }
}

//=======================연출 본체==============================
class _TimeUpFlash extends StatefulWidget {
  const _TimeUpFlash({super.key});

  @override
  State<_TimeUpFlash> createState() => _TimeUpFlashState();
}

class _TimeUpFlashState extends State<_TimeUpFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MosiTimeUpWarning.pulseDuration,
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
    // 기기에서 '동작 줄이기'를 켠 사람에게는 깜빡이지 않고 고정으로 보여 줍니다.
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      if (_controller.isAnimating) _controller.stop();
      return IgnorePointer(child: _layers(0.62));
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          // 빠르게 밝아지고 천천히 가라앉습니다(심장 박동 느낌).
          final raw = t < 0.4 ? t / 0.4 : 1 - (t - 0.4) / 0.6;
          return _layers(Curves.easeInOut.transform(raw.clamp(0.0, 1.0)));
        },
      ),
    );
  }

  /// [beat]은 0(가라앉음)~1(가장 밝음)입니다.
  Widget _layers(double beat) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 화면 전체가 옅게 붉어집니다.
        Opacity(
          opacity: 0.04 + 0.22 * beat,
          child: const ColoredBox(color: MosiTimeUpWarning.flash),
        ),
        // 가장자리 비네트입니다.
        Opacity(
          opacity: 0.35 + 0.65 * beat,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.15,
                stops: [0.45, 1],
                colors: [Color(0x00A81B2C), Color(0xD9A81B2C)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
