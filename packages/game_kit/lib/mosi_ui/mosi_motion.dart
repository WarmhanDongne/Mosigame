// [mosi_motion.dart] 는 로비 화면들이 함께 쓰는 짧은 연출 위젯을 모아 둔 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 등장·선택·흔들림·준비 완료·체크 같은 로비 마이크로 인터랙션
//
// 즉, 로비의 여러 화면이 같은 시간·같은 곡선으로 움직이게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';

// ============================================================

/// 로비 연출 시간표입니다. 화면마다 따로 숫자를 쓰지 않습니다.
///
/// 요소 움직임 통일안(디자인 캔버스 '요소 움직임 · 통일안'):
/// - 누름: 그림자 눌림 [press] 90 / 놓기 [release] 150ms
/// - 선택·켜짐: 색과 위치만 [state] 180ms, 튕김 없음
/// - 등장: 0.92배·8px 아래에서 [appear] 280ms, 사라짐 [disappear] 200ms
/// - 내용 교체: 페이드 [fade] 280ms
/// - 강조(흔들기·들림·굴림·체크): 모양은 각자, [emphasis] 360ms
/// - 로딩: 튀는 점 셋([MosiLoadingDots]) 900ms 반복
abstract final class MosiMotion {
  /// 화면 이동·팝업이 들어오는 시간입니다([MosiTransitions] 참고).
  static const enter = Duration(milliseconds: 420);

  /// 화면 이동·팝업이 물러나는 시간입니다.
  static const exit = Duration(milliseconds: 260);

  /// 버튼이 눌려 가라앉는 시간입니다.
  static const press = Duration(milliseconds: 90);

  /// 손을 떼어 버튼이 올라오는 시간입니다.
  static const release = Duration(milliseconds: 150);

  /// 고르기·켜기처럼 색과 위치가 바뀌는 시간입니다.
  static const state = Duration(milliseconds: 180);

  /// 항목·배지·안내가 나타나는 시간입니다.
  static const appear = Duration(milliseconds: 280);

  /// 항목·배지·안내가 사라지는 시간입니다.
  static const disappear = Duration(milliseconds: 200);

  /// 같은 자리의 글자·내용이 바뀌는 페이드 시간입니다.
  static const fade = Duration(milliseconds: 280);

  /// 화면 안 내용 교체에 사용하는 전환 길이입니다.
  static const swap = fade;

  /// 특수 연출에 사용하는 길이입니다.
  static const special = Duration(milliseconds: 1200);

  /// 방 코드 입력 자판이 닫히는 시간입니다.
  ///
  /// 참여 요청 직후 본문과 다음 상태가 바로 이어지도록 일반 내용 교체보다
  /// 짧게 마무리합니다.
  static const keypadDismiss = Duration(milliseconds: 100);

  /// 흔들기·들림·굴림·체크 같은 강조 반응 시간입니다.
  static const emphasis = Duration(milliseconds: 360);

  /// 나타날 때 시작 크기와 아래에서 떠오르는 거리입니다.
  static const appearScale = 0.92;
  static const appearRise = 8.0;

  /// 요소 움직임의 기본 곡선입니다.
  static const Curve curve = Curves.easeOutCubic;

  /// 남은 항목이 빈자리를 메우는 시간입니다.
  static const settle = appear;

  /// 선택한 것이 표시되는 시간입니다.
  static const select = state;

  /// 잘못된 칸이 흔들리는 시간입니다.
  static const shake = emphasis;

  /// 오류 설명이 펼쳐지는 시간입니다.
  static const reveal = appear;

  /// 버튼이 준비되어 한 번 들리는 시간입니다.
  static const lift = emphasis;

  /// 체크 표시를 그리는 시간입니다.
  static const check = emphasis;

  /// 접근성 설정에서 움직임을 줄이면 0으로 바꿉니다.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true
      ? Duration.zero
      : duration;
}

// ---------------------------------------------------------------------------
// 1. 목록 입장·퇴장
// ---------------------------------------------------------------------------
/// 세로 목록에서 새 항목은 작게 나타나 안착하고, 빠지는 항목은 흐려진 뒤
/// 자리를 접어 아래 항목들이 미끄러지듯 빈자리를 메웁니다.
///
/// 처음 그릴 때 이미 있던 항목은 움직이지 않고 그대로 보입니다.
class MosiAnimatedItems<T> extends StatefulWidget {
  const MosiAnimatedItems({
    super.key,
    required this.items,
    required this.keyOf,
    required this.itemBuilder,
    this.spacing = 0,
  });

  final List<T> items;
  final Object Function(T item) keyOf;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// 항목 사이 간격입니다. 빠질 때 간격도 함께 접힙니다.
  final double spacing;

  @override
  State<MosiAnimatedItems<T>> createState() => _MosiAnimatedItemsState<T>();
}

class _ItemEntry<T> {
  _ItemEntry(this.key, this.item, {this.entering = false});

  final Object key;
  T item;
  bool entering;
  bool removing = false;
}

class _MosiAnimatedItemsState<T> extends State<MosiAnimatedItems<T>> {
  late List<_ItemEntry<T>> _entries = [
    for (final item in widget.items) _ItemEntry(widget.keyOf(item), item),
  ];

  @override
  void didUpdateWidget(covariant MosiAnimatedItems<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = <Object, T>{
      for (final item in widget.items) widget.keyOf(item): item,
    };
    final byKey = {for (final entry in _entries) entry.key: entry};
    final merged = <_ItemEntry<T>>[];
    for (final item in widget.items) {
      final key = widget.keyOf(item);
      final existing = byKey[key];
      if (existing != null && !existing.removing) {
        existing.item = item;
        merged.add(existing);
      } else {
        merged.add(_ItemEntry(key, item, entering: true));
      }
    }
    // 빠지는 항목은 원래 자리 근처에 남겨 접히는 모습을 보여 줍니다.
    for (var index = 0; index < _entries.length; index++) {
      final entry = _entries[index];
      if (next.containsKey(entry.key) && !entry.removing) continue;
      if (next.containsKey(entry.key)) continue;
      entry.removing = true;
      merged.insert(math.min(index, merged.length), entry);
    }
    _entries = merged;
  }

  void _removeEntry(Object key) {
    if (!mounted) return;
    setState(() => _entries.removeWhere((e) => e.key == key && e.removing));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, entry) in _entries.indexed)
          _MosiAnimatedItem(
            key: ValueKey(entry.key),
            entering: entry.entering,
            removing: entry.removing,
            onRemoved: () => _removeEntry(entry.key),
            child: Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : widget.spacing),
              child: widget.itemBuilder(context, entry.item),
            ),
          ),
      ],
    );
  }
}

class _MosiAnimatedItem extends StatefulWidget {
  const _MosiAnimatedItem({
    super.key,
    required this.entering,
    required this.removing,
    required this.onRemoved,
    required this.child,
  });

  final bool entering;
  final bool removing;
  final VoidCallback onRemoved;
  final Widget child;

  @override
  State<_MosiAnimatedItem> createState() => _MosiAnimatedItemState();
}

class _MosiAnimatedItemState extends State<_MosiAnimatedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.entering ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.entering) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.animateTo(
          1,
          duration: MosiMotion.of(context, MosiMotion.appear),
        );
      });
    }
    if (widget.removing) _leave();
  }

  @override
  void didUpdateWidget(covariant _MosiAnimatedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.removing && !oldWidget.removing) _leave();
  }

  Future<void> _leave() async {
    await _controller
        .animateBack(
          0,
          duration: MosiMotion.of(
            context,
            MosiMotion.disappear + MosiMotion.settle,
          ),
        )
        .orCancel
        .catchError((_) {});
    if (mounted) widget.onRemoved();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final leaving = widget.removing;
        // 빠질 때: 앞부분에서 흐려지고, 뒷부분에서 자리가 접힙니다.
        final exitSplit =
            MosiMotion.disappear.inMilliseconds /
            (MosiMotion.disappear + MosiMotion.settle).inMilliseconds;
        final double size;
        final double opacity;
        final double rise;
        if (leaving) {
          // 먼저 흐려지며 내려앉고, 그다음 자리가 접힙니다.
          final fade = ((t - (1 - exitSplit)) / exitSplit).clamp(0.0, 1.0);
          size = Curves.easeInOutCubic.transform(
            (t / (1 - exitSplit)).clamp(0.0, 1.0),
          );
          opacity = fade;
          rise = MosiMotion.curve.transform(fade);
        } else {
          // 0.92배·8px 아래에서 떠오르며 나타납니다.
          size = MosiMotion.curve.transform(t);
          opacity = MosiMotion.curve.transform(t);
          rise = MosiMotion.curve.transform(t);
        }
        final scale =
            MosiMotion.appearScale + (1 - MosiMotion.appearScale) * rise;
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: size,
            child: Opacity(
              opacity: opacity,
              child: Transform.translate(
                offset: Offset(0, MosiMotion.appearRise * (1 - rise)),
                child: Transform.scale(scale: scale, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 2. 선택하면 커졌다 안착
// ---------------------------------------------------------------------------
/// [selected]가 새로 켜질 때 한 번 커졌다가 제자리에 안착합니다.
class MosiSelectPop extends StatefulWidget {
  const MosiSelectPop({
    super.key,
    required this.selected,
    required this.child,
    this.peak = 1.06,
  });

  final bool selected;
  final Widget child;
  final double peak;

  @override
  State<MosiSelectPop> createState() => _MosiSelectPopState();
}

class _MosiSelectPopState extends State<MosiSelectPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(covariant MosiSelectPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      _controller.duration = MosiMotion.of(context, MosiMotion.select);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      // 통일안 선택 규칙: 튕김 없이 살짝 커졌다 제자리로 돌아옵니다.
      final t = _controller.value;
      final rise = t < 0.4
          ? MosiMotion.curve.transform(t / 0.4)
          : 1 - MosiMotion.curve.transform((t - 0.4) / 0.6);
      return Transform.scale(scale: 1 + (widget.peak - 1) * rise, child: child);
    },
  );
}

/// 보일 때 톡 튀어나오는 작은 표식입니다(선택 체크 등).
class MosiPopBadge extends StatelessWidget {
  const MosiPopBadge({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    // 통일안 등장 규칙: 0.92배에서 커지며 나타납니다.
    opacity: visible ? 1 : 0,
    duration: MosiMotion.of(
      context,
      visible ? MosiMotion.appear : MosiMotion.disappear,
    ),
    curve: MosiMotion.curve,
    child: AnimatedScale(
      scale: visible ? 1 : MosiMotion.appearScale,
      duration: MosiMotion.of(
        context,
        visible ? MosiMotion.appear : MosiMotion.disappear,
      ),
      curve: MosiMotion.curve,
      child: child,
    ),
  );
}

// ---------------------------------------------------------------------------
// 3·10. 흔들림과 펼쳐지는 안내
// ---------------------------------------------------------------------------
/// [trigger]가 바뀔 때마다 좌우로 짧게 흔들립니다. null이면 흔들지 않습니다.
///
/// 잘못된 칸만 감쌉니다. 화면 전체를 흔들지 않습니다.
class MosiShake extends StatefulWidget {
  const MosiShake({super.key, required this.trigger, required this.child});

  final Object? trigger;
  final Widget child;

  @override
  State<MosiShake> createState() => _MosiShakeState();
}

class _MosiShakeState extends State<MosiShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(covariant MosiShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != null && widget.trigger != oldWidget.trigger) {
      _controller.duration = MosiMotion.of(context, MosiMotion.shake);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = _controller.value;
      // 점점 줄어드는 사인파: 6px → 0.
      final dx = math.sin(t * math.pi * 4) * 6 * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}

/// 보일 때 자리를 부드럽게 펼치며 나타나고, 사라질 때 접히는 안내입니다.
class MosiReveal extends StatelessWidget {
  const MosiReveal({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = MosiMotion.of(context, MosiMotion.reveal);
    return AnimatedSize(
      duration: duration,
      curve: MosiMotion.curve,
      alignment: Alignment.topCenter,
      child: visible
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: duration,
              builder: (context, value, child) =>
                  Opacity(opacity: value, child: child),
              child: child,
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. 준비되면 한 번 들림
// ---------------------------------------------------------------------------
/// [ready]가 새로 켜지는 순간 위로 살짝 들렸다 내려옵니다. 한 번만 움직이고
/// 계속 깜빡이지 않습니다.
class MosiReadyLift extends StatefulWidget {
  const MosiReadyLift({super.key, required this.ready, required this.child});

  final bool ready;
  final Widget child;

  @override
  State<MosiReadyLift> createState() => _MosiReadyLiftState();
}

class _MosiReadyLiftState extends State<MosiReadyLift>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void didUpdateWidget(covariant MosiReadyLift oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready) {
      _controller.duration = MosiMotion.of(context, MosiMotion.lift);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = _controller.value;
      final up = t < 0.4
          ? Curves.easeOut.transform(t / 0.4)
          : 1 - Curves.easeOutBack.transform((t - 0.4) / 0.6);
      return Transform.translate(
        offset: Offset(0, -7 * up.clamp(-0.4, 1.0)),
        child: child,
      );
    },
  );
}

// ---------------------------------------------------------------------------
// 3·9. 버튼 안 진행 점과 성공 체크
// ---------------------------------------------------------------------------
/// 버튼 안에서 통통 튀는 점 세 개입니다. 입력 영역은 그대로 두고 버튼만
/// 바뀌어 "누른 것이 진행 중"임을 알립니다.
class MosiLoadingDots extends StatefulWidget {
  const MosiLoadingDots({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  State<MosiLoadingDots> createState() => _MosiLoadingDotsState();
}

class _MosiLoadingDotsState extends State<MosiLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '진행 중'.localized,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < 3; index++)
            Builder(
              builder: (context) {
                final phase = (_controller.value - index * 0.16) % 1.0;
                final bounce = phase < 0.4
                    ? math.sin(phase / 0.4 * math.pi)
                    : 0.0;
                return Container(
                  width: widget.size,
                  height: widget.size,
                  margin: EdgeInsets.symmetric(horizontal: widget.size * 0.3),
                  transform: Matrix4.translationValues(
                    0,
                    -widget.size * 0.6 * bounce,
                    0,
                  ),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.35 + 0.65 * bounce),
                    shape: BoxShape.circle,
                  ),
                );
              },
            ),
        ],
      ),
    ),
  );
}

/// 선을 그리듯 나타나는 체크 표시입니다(입장 성공·저장 완료).
class MosiDrawnCheck extends StatelessWidget {
  const MosiDrawnCheck({super.key, required this.color, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MosiMotion.of(context, MosiMotion.check),
    curve: Curves.easeOut,
    builder: (context, progress, _) => CustomPaint(
      size: Size.square(size),
      painter: _CheckPainter(color: color, progress: progress),
    ),
  );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.53)
      ..lineTo(size.width * 0.4, size.height * 0.74)
      ..lineTo(size.width * 0.83, size.height * 0.27);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// 6. 글자가 차례로 나타남
// ---------------------------------------------------------------------------
/// 글자가 앞에서부터 한 자씩 또렷해집니다(방 코드).
///
/// 글자 수만큼 위젯을 쪼개지 않고 한 줄 [Text.rich]로 그려, 복사·찾기·화면
/// 읽기에는 원래 문자열 그대로 보입니다. [text]가 바뀔 때마다 다시 재생합니다.
class MosiStaggeredText extends StatefulWidget {
  const MosiStaggeredText({
    super.key,
    required this.text,
    required this.style,
    this.step = const Duration(milliseconds: 80),
    this.charDuration = const Duration(milliseconds: 260),
    this.delay = Duration.zero,
  });

  final String text;
  final TextStyle style;
  final Duration step;
  final Duration charDuration;
  final Duration delay;

  @override
  State<MosiStaggeredText> createState() => _MosiStaggeredTextState();
}

class _MosiStaggeredTextState extends State<MosiStaggeredText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void didUpdateWidget(covariant MosiStaggeredText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _play();
  }

  void _play() {
    if (!mounted) return;
    final total =
        widget.step * math.max(0, widget.text.length - 1) + widget.charDuration;
    final duration = MosiMotion.of(context, total);
    if (duration == Duration.zero) {
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = duration
      ..value = 0;
    _delay?.cancel();
    _delay = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final totalMs = (_controller.duration ?? Duration.zero).inMilliseconds;
      final elapsed = _controller.value * totalMs;
      final color = widget.style.color ?? const Color(0xFF000000);
      final chars = widget.text.characters.toList();
      return Text.rich(
        TextSpan(
          children: [
            for (var index = 0; index < chars.length; index++)
              TextSpan(
                text: chars[index],
                style: TextStyle(
                  color: color.withValues(
                    alpha:
                        color.a *
                        (totalMs == 0
                            ? 1
                            : Curves.easeOut.transform(
                                ((elapsed -
                                            widget.step.inMilliseconds *
                                                index) /
                                        widget.charDuration.inMilliseconds)
                                    .clamp(0.0, 1.0),
                              )),
                  ),
                ),
              ),
          ],
        ),
        style: widget.style,
      );
    },
  );
}

// ---------------------------------------------------------------------------
// 8. 누른 자리에서 펼쳐지는 모달
// ---------------------------------------------------------------------------
/// 위젯이 화면에서 차지하는 영역입니다. 모달을 그 자리에서 펼칠 때 씁니다.
Rect? mosiOriginOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  final topLeft = box.localToGlobal(Offset.zero);
  return topLeft & box.size;
}

/// 그림자가 없는 글자·아이콘 버튼도 공용 버튼처럼 누르는 순간 가라앉게 합니다.
///
/// 통일안 누름 규칙(눌림 [MosiMotion.press] · 놓기 [MosiMotion.release])을
/// 머티리얼 버튼에 입힐 때 감쌉니다. 탭 처리는 안쪽 버튼이 그대로 맡습니다.
class MosiPressSink extends StatefulWidget {
  const MosiPressSink({super.key, required this.child, this.depth = 2});

  final Widget child;

  /// 가라앉는 거리(오른쪽 아래)입니다.
  final double depth;

  @override
  State<MosiPressSink> createState() => _MosiPressSinkState();
}

class _MosiPressSinkState extends State<MosiPressSink> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: _down ? 1 : 0),
      duration: MosiMotion.of(
        context,
        _down ? MosiMotion.press : MosiMotion.release,
      ),
      curve: MosiMotion.curve,
      child: widget.child,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(widget.depth * t, widget.depth * t),
        child: child,
      ),
    ),
  );
}
