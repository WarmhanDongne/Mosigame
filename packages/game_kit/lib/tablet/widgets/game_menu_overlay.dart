// [game_menu_overlay.dart] 는 태블릿 게임의 공통 메뉴 오버레이를 구성하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 단계에 따라 메뉴를 숨기거나 보여 주는 틀([TabletGameMenuOverlay])

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';

// ============================================================

/// 전체 화면 연출 중에는 메뉴를 숨기고, 그 밖에는 공통 메뉴를 보여 줍니다.
class TabletGameMenuOverlay extends StatelessWidget {
  const TabletGameMenuOverlay({
    super.key,
    required this.visible,
    required this.rules,
    required this.settings,
  });

  final bool visible;
  final WidgetBuilder rules;
  final WidgetBuilder settings;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: visible ? TabletGameMenu(rules: rules, settings: settings) : null,
  );
}
