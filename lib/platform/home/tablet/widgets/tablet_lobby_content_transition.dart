import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

/// 머리줄·방 패널을 움직이지 않고 왼쪽 로비 요소만 화면 바깥으로 퇴장시킵니다.
class TabletLobbyContentTransition extends StatelessWidget {
  const TabletLobbyContentTransition({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: MosiMotion.of(context, MosiTransitions.swap),
      switchInCurve: MosiTransitions.enterCurve,
      switchOutCurve: MosiTransitions.exitCurve,
      // 통일안 화면 안 전환: 선반은 왼쪽, 상세는 오른쪽에서 14% 밀려 옵니다.
      transitionBuilder: (child, animation) => mosiSwapTransition(
        animation,
        child,
        shift: child.key == const ValueKey('lobby-shelf') ? -1 : 1,
      ),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [
          for (final child in previous)
            ExcludeFocus(
              child: ExcludeSemantics(child: IgnorePointer(child: child)),
            ),
          ?current,
        ],
      ),
      child: child,
    ),
  );
}
