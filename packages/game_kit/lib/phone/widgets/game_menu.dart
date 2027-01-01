// [game_menu.dart] 는 휴대폰 게임 화면 오른쪽 위의 메뉴 버튼을 그리는 파일이다.
//
// - [Package] : 게임 공통 기반(모든 게임)
// - [Widget] : 흰 동그라미 하나, 누르면 규칙·나가기([PhoneGameMenu])
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/phone/widgets/ripple_dialog.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart' show GameMenuCopy;

export 'package:game_kit/tablet/widgets/game_menu.dart' show GameMenuCopy;

/// 모든 휴대폰 게임이 쓰는 메뉴 버튼입니다.
class PhoneGameMenu extends StatelessWidget {
  const PhoneGameMenu({
    super.key,
    required this.rules,
    required this.onExit,
    this.size = 48,
  });

  /// 규칙 화면입니다. 버튼 자리에서 동그랗게 퍼지며 열립니다.
  final WidgetBuilder rules;

  /// 나가기를 누르면 버튼 가운데 좌표를 넘깁니다.
  final void Function(Offset origin) onExit;

  /// 누르는 자리의 크기입니다. 보이는 동그라미는 4만큼 작습니다.
  final double size;

  static const _width = 176.0;
  static const _edge = 12.0;

  Future<void> _open(BuildContext button) async {
    final box = button.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(
              button,
              rootNavigator: true,
            ).overlay!.context.findRenderObject()!
            as RenderBox;
    // 게임 화면이 줄어 그려져도 실제로 보이는 자리에 맞춥니다.
    final rect = Rect.fromPoints(
      box.localToGlobal(Offset.zero, ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final picked = await showGeneralDialog<GameMenuGlyph>(
      context: button,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(button).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: MosiMotion.of(
        button,
        const Duration(milliseconds: 200),
      ),
      transitionBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          alignment: Alignment.topRight,
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeIn,
          ).drive(Tween(begin: .8, end: 1)),
          child: child,
        ),
      ),
      pageBuilder: (context, _, _) => Stack(
        children: [
          Positioned(
            top: rect.bottom + 6,
            right: math.max(_edge, overlay.size.width - rect.right),
            width: _width,
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: GameMenuStyle.surface,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: GameMenuStyle.raised(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GameMenuItem(
                      glyph: GameMenuGlyph.rules,
                      label: GameMenuCopy.rules,
                      onPressed: () =>
                          Navigator.of(context).pop(GameMenuGlyph.rules),
                    ),
                    GameMenuItem(
                      glyph: GameMenuGlyph.leave,
                      label: GameMenuCopy.leave,
                      color: GameMenuStyle.dangerText,
                      onPressed: () =>
                          Navigator.of(context).pop(GameMenuGlyph.leave),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (picked == null || !button.mounted) return;
    if (picked == GameMenuGlyph.leave) return onExit(rect.center);
    await showPhoneRippleDialog<void>(
      context: button,
      origin: rect.center,
      builder: rules,
    );
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (button) => MosiPressable(
      semanticLabel: GameMenuCopy.open,
      onPressed: () => unawaited(_open(button)),
      builder: (_, pressed) => SizedBox.square(
        dimension: size,
        child: Center(
          child: AnimatedScale(
            scale: pressed ? .92 : 1,
            duration: MosiMotion.press,
            child: Container(
              width: size - 4,
              height: size - 4,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: GameMenuStyle.surface,
                boxShadow: GameMenuStyle.float(.8),
              ),
              child: GameMenuIcon(
                GameMenuGlyph.menu,
                size: size / 2,
                color: GameMenuStyle.primary,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
