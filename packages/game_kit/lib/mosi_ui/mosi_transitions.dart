// [mosi_transitions.dart] 는 앱 전체의 화면 전환 규칙을 한곳에 모은 파일이다.
//
// 통일안(디자인 캔버스 '모시겜 화면 전환 애니메이션 현황 · 통일안')
// - 화면 이동: 대각 와이프. 오른쪽 위 → 왼쪽 아래, 420ms / 뒤로 260ms.
// - 화면 안 전환: 14% 밀림 + 페이드, 280ms.
// - 팝업: 누른 자리에서 원형으로 퍼짐, 420ms / 닫기 260ms.
// - 특수 연출(매트·방 만들기 QR): 모양은 각자, 길이는 1200ms.
// - 책 펼치기: 책이 먼저 중앙에 모이고 화면이 퍼지는 920ms 전용 시간표.
// - 창호문: 닫힘·멈춤·열림 뒤 게임 연출을 시작하는 3000ms 전용 시간표.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_motion.dart';
import 'package:game_kit/mosi_ui/mosi_ui_style.dart';

/// 화면 전환의 시간과 곡선입니다. 새 전환을 만들 때 이 값만 씁니다.
abstract final class MosiTransitions {
  /// 화면 이동·팝업이 들어오는 시간입니다.
  static const enter = MosiMotion.enter;

  /// 화면 이동·팝업이 물러나는 시간입니다.
  static const exit = MosiMotion.exit;

  /// 한 화면 안에서 일부만 바뀌는 시간입니다.
  static const swap = MosiMotion.swap;

  /// 화면 안 전환에서 밀리는 거리(자기 폭 대비)입니다.
  static const swapShift = 0.14;

  /// 특수 연출의 길이입니다.
  static const special = MosiMotion.special;

  /// 책이 중앙에 모인 뒤 다음 화면이 퍼지는 전환의 전체 길이입니다.
  static const bookOpen = Duration(milliseconds: 920);

  /// 게임 화면을 가리는 창호문 입장 전환의 전체 길이입니다.
  static const doorEntry = Duration(milliseconds: 3000);

  /// 창호문이 완전히 닫히는 시점입니다.
  static const doorClose = Duration(milliseconds: 840);

  /// 닫힌 창호문이 다시 열리기 시작하는 시점입니다.
  static const doorOpenAt = Duration(milliseconds: 1920);

  /// 창호문이 화면 밖으로 완전히 열리는 데 걸리는 시간입니다.
  static const doorOpen = Duration(milliseconds: 1080);

  static const Curve enterCurve = Curves.easeOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;

  /// route처럼 들어올 때 0→1, 물러날 때 1→0으로 움직이는 [animation]에 곡선을
  /// 적용합니다. 같은 easeOut 곡선을 값에 걸면 들어올 땐 감속(easeOut),
  /// 되감길 땐 시간상 가속(easeIn)이 됩니다.
  static double curved(Animation<double> animation) =>
      enterCurve.transform(animation.value);
}

//=======================화면 이동: 대각 와이프==============================

/// 새 화면이 오른쪽 위에서 왼쪽 아래로 쓸려 나타납니다. 뒤로 갈 땐 거꾸로
/// 거둬집니다.
class MosiDiagonalWipe extends StatelessWidget {
  const MosiDiagonalWipe({
    super.key,
    required this.animation,
    required this.child,
    this.reverseOnly = false,
  });

  final Animation<double> animation;
  final Widget child;

  /// 참이면 들어올 때는 그대로 보이고 물러날 때만 와이프합니다.
  final bool reverseOnly;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return child;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final active =
            !reverseOnly || animation.status == AnimationStatus.reverse;
        final progress = active ? MosiTransitions.curved(animation) : 1.0;
        // 끝난 뒤에도 같은 위젯 구조를 유지해야 화면 상태가 다시 만들어지지
        // 않습니다. 다 드러나면 자르지 않습니다.
        return ClipPath(
          key: const Key('mosi-page-wipe'),
          clipper: progress >= 1 ? null : _DiagonalWipeClipper(progress),
          clipBehavior: progress >= 1 ? Clip.none : Clip.antiAlias,
          child: child,
        );
      },
    );
  }
}

class _DiagonalWipeClipper extends CustomClipper<Path> {
  const _DiagonalWipeClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    if (progress <= 0) return Path();
    // 오른쪽 위 꼭짓점에서의 거리 (w - x) + y 가 limit 이하인 곳을 보입니다.
    final limit = (size.width + size.height) * progress;
    final corners = <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];
    double value(Offset p) => size.width - p.dx + p.dy - limit;
    final clipped = <Offset>[];
    for (var i = 0; i < corners.length; i++) {
      final start = corners[i];
      final end = corners[(i + 1) % corners.length];
      final a = value(start);
      final b = value(end);
      if (a <= 0) clipped.add(start);
      if ((a < 0 && b > 0) || (a > 0 && b < 0)) {
        clipped.add(Offset.lerp(start, end, a / (a - b))!);
      }
    }
    return Path()..addPolygon(clipped, true);
  }

  @override
  bool shouldReclip(_DiagonalWipeClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// 앱의 기본 화면 이동입니다. [MaterialPageRoute] 대신 씁니다.
class MosiPageRoute<T> extends PageRouteBuilder<T> {
  MosiPageRoute({
    required WidgetBuilder builder,
    super.settings,
    super.fullscreenDialog,
    super.maintainState,
  }) : super(
         transitionDuration: MosiTransitions.enter,
         reverseTransitionDuration: MosiTransitions.exit,
         pageBuilder: (context, _, _) => builder(context),
         transitionsBuilder: (_, animation, _, child) =>
             MosiDiagonalWipe(animation: animation, child: child),
       );
}

//=======================화면 안 전환: 밀림 + 페이드==============================

/// 한 화면 안에서 [child]가 바뀔 때 14% 밀리며 교체합니다.
///
/// [forward]가 참이면 새 내용이 오른쪽에서 들어오고 이전 내용은 왼쪽으로
/// 나갑니다. 거짓이면 반대입니다. [child]의 key가 바뀌어야 교체됩니다.
class MosiSwap extends StatelessWidget {
  const MosiSwap({
    super.key,
    required this.child,
    this.forward = true,
    this.alignment = Alignment.topCenter,
    this.clip = true,
  });

  final Widget child;
  final bool forward;
  final Alignment alignment;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final switcher = AnimatedSwitcher(
      duration: MosiMotion.of(context, MosiTransitions.swap),
      switchInCurve: MosiTransitions.enterCurve,
      switchOutCurve: MosiTransitions.exitCurve,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [
          for (final old in previous)
            ExcludeFocus(
              child: ExcludeSemantics(child: IgnorePointer(child: old)),
            ),
          ?current,
        ],
      ),
      transitionBuilder: (item, animation) {
        final incoming = item.key == child.key;
        // 나가는 쪽은 1 → 0으로 되감기므로 begin이 나가는 방향입니다.
        final sign = incoming == forward ? 1.0 : -1.0;
        return mosiSwapTransition(animation, item, shift: sign);
      },
      child: child,
    );
    return clip ? ClipRect(child: switcher) : switcher;
  }
}

/// [animation] 0→1 동안 [shift] 방향(±1)에서 14% 밀려 들어오며 나타납니다.
Widget mosiSwapTransition(
  Animation<double> animation,
  Widget child, {
  double shift = 1,
}) => SlideTransition(
  position: Tween<Offset>(
    begin: Offset(MosiTransitions.swapShift * shift, 0),
    end: Offset.zero,
  ).animate(animation),
  child: FadeTransition(opacity: animation, child: child),
);

//=======================팝업: 누른 자리에서 원형==============================

/// 팝업을 [origin](화면 전체 좌표)에서 원으로 퍼지게 엽니다.
///
/// 어두운 막도 원 안에서 함께 퍼집니다. [origin]이 없으면 화면 가운데에서
/// 퍼집니다. 바깥을 누르면 닫히는 동작은 [barrierDismissible]을 따릅니다.
Future<T?> showMosiRippleDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Offset? origin,
  Color? barrierColor,
  bool barrierDismissible = true,
  String? barrierLabel,
  bool useRootNavigator = true,
  bool animate = true,
  RouteSettings? settings,
}) {
  final resolvedBarrier = barrierColor ?? MosiModalStyle.of(context).scrim;
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    MosiRippleDialogRoute<T>(
      builder: builder,
      origin: origin,
      barrierColor: resolvedBarrier,
      barrierDismissible: barrierDismissible,
      barrierLabel:
          barrierLabel ??
          MaterialLocalizations.of(context).modalBarrierDismissLabel,
      animate: animate,
      settings: settings,
    ),
  );
}

class MosiRippleDialogRoute<T> extends RawDialogRoute<T> {
  MosiRippleDialogRoute({
    required WidgetBuilder builder,
    Offset? origin,
    required Color barrierColor,
    this.animate = true,
    super.barrierDismissible,
    super.barrierLabel,
    super.settings,
  }) : super(
         // 막은 원 안에서 함께 퍼지도록 기본 barrier는 투명하게 둡니다.
         barrierColor: Colors.transparent,
         transitionDuration: animate ? MosiTransitions.enter : Duration.zero,
         pageBuilder: (context, _, _) => Stack(
           fit: StackFit.expand,
           children: [
             IgnorePointer(child: ColoredBox(color: barrierColor)),
             Builder(builder: builder),
           ],
         ),
         transitionBuilder: animate
             ? (context, animation, _, child) => MosiRippleReveal(
                 animation: animation,
                 origin: origin,
                 child: child,
               )
             : (_, _, _, child) => child,
       );

  final bool animate;

  @override
  Duration get reverseTransitionDuration =>
      animate ? MosiTransitions.exit : Duration.zero;
}

/// [animation]만큼 [origin]에서 원으로 [child]를 드러냅니다.
class MosiRippleReveal extends StatelessWidget {
  const MosiRippleReveal({
    super.key,
    required this.animation,
    required this.child,
    this.origin,
  });

  final Animation<double> animation;
  final Offset? origin;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return child;
    final size = MediaQuery.sizeOf(context);
    final center = origin ?? size.center(Offset.zero);
    final far = math.sqrt(
      math.pow(math.max(center.dx, size.width - center.dx), 2) +
          math.pow(math.max(center.dy, size.height - center.dy), 2),
    );
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final progress = MosiTransitions.curved(animation);
        return ClipPath(
          key: const Key('mosi-ripple-reveal'),
          clipper: progress >= 1
              ? null
              : _CircleClipper(center, (far + 8) * progress),
          clipBehavior: progress >= 1 ? Clip.none : Clip.antiAlias,
          child: child,
        );
      },
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper(this.center, this.radius);

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: center, radius: radius));

  @override
  bool shouldReclip(_CircleClipper oldClipper) =>
      oldClipper.center != center || oldClipper.radius != radius;
}
