// [top_bar.dart] 휴대폰 상단에 내 프로필과 상태, 메뉴 버튼을 표시하는 상단바 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/phone/animations/control_entry_animation.dart';
import 'package:game_kit/phone/widgets/game_menu.dart';

// ============================================================

/// 라이어스 휴대폰의 상단 바입니다. 메뉴는 모든 게임이 쓰는 [PhoneGameMenu]입니다.
class PhoneGameTopBar extends StatelessWidget {
  const PhoneGameTopBar({
    super.key,
    required this.isLandscape,
    required this.rules,
    required this.onExit,
    this.leadingWidget,
    this.centerWidget,
    this.entryAnimation,
  });

  final bool isLandscape;
  final Widget? leadingWidget;
  final Widget? centerWidget;
  final Animation<double>? entryAnimation;
  final WidgetBuilder rules;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: isLandscape ? 48 : 50,
    child: Row(
      children: [
        if (leadingWidget case final leading?) _entry(0, .76, leading),
        Expanded(
          child: centerWidget == null
              ? const SizedBox()
              : Center(child: _entry(0, .76, centerWidget!)),
        ),
        _entry(.12, .9, PhoneGameMenu(rules: rules, onExit: (_) => onExit())),
      ],
    ),
  );

  Widget _entry(double begin, double end, Widget child) {
    final animation = entryAnimation;
    if (animation == null || isLandscape) return child;
    return ControlEntryAnimation(
      animation: animation,
      style: ControlEntryStyle.header,
      begin: begin,
      end: end,
      child: child,
    );
  }
}
