import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';

/// 게임에서 나갈 때도 앱의 기본 화면 이동(대각 와이프)을 씁니다.
const gameExitTransitionDuration = MosiTransitions.exit;

/// 게임 화면 route입니다. 들어오고 나갈 때 기본 화면 이동을 씁니다.
class GameExitMaterialPageRoute<T> extends MosiPageRoute<T> {
  GameExitMaterialPageRoute({required super.builder, super.settings});

  /// 게임은 서버 퇴장 처리를 거치는 명시적 종료 동작으로만 닫습니다.
  ///
  /// iOS의 왼쪽 가장자리 뒤로가기 제스처가 라우트를 직접 pop하면 게임 세션
  /// 정리와 퇴장 확인을 건너뛸 수 있으므로 interactive pop만 차단합니다.
  /// `Navigator.pop`을 사용하는 기존 종료 흐름은 그대로 동작합니다.
  @override
  bool get popGestureEnabled => false;

  /// Android 시스템 뒤로가기와 `Navigator.maybePop`은 게임의 명시적 종료
  /// 절차를 건너뛰므로 막습니다. 게임 안의 종료 버튼이 사용하는
  /// `Navigator.pop`은 [popDisposition]과 무관하게 그대로 동작합니다.
  @override
  RoutePopDisposition get popDisposition => RoutePopDisposition.doNotPop;
}

/// 자리 배치에서 화면을 다 덮은 게임 표지를 이어받아, 표지가 걷히며 게임이
/// 드러납니다. 나갈 때는 기본 화면 이동을 씁니다.
class GameCoverEntryPageRoute<T> extends PageRouteBuilder<T> {
  /// [cover]는 자리 배치 연출의 마지막 모습과 같은 전체 화면 그림입니다.
  GameCoverEntryPageRoute({
    required super.pageBuilder,
    required WidgetBuilder cover,
  }) : super(
         transitionDuration: MosiTransitions.coverLift,
         reverseTransitionDuration: gameExitTransitionDuration,
         transitionsBuilder: (context, animation, _, child) => MosiDiagonalWipe(
           animation: animation,
           reverseOnly: true,
           child: _CoverLift(animation: animation, cover: cover, child: child),
         ),
       );

  @override
  bool get popGestureEnabled => false;

  @override
  RoutePopDisposition get popDisposition => RoutePopDisposition.doNotPop;
}

class _CoverLift extends StatelessWidget {
  const _CoverLift({
    required this.animation,
    required this.cover,
    required this.child,
  });

  final Animation<double> animation;
  final WidgetBuilder cover;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        // 표지가 사라져도 게임은 같은 자리에 있어 다시 만들어지지 않습니다.
        child!,
        if (animation.status == AnimationStatus.forward)
          // 다 걷히기 전에는 게임을 누를 수 없습니다.
          AbsorbPointer(
            child: Opacity(
              opacity:
                  1 - MosiTransitions.enterCurve.transform(animation.value),
              child: cover(context),
            ),
          ),
      ],
    ),
  );
}
