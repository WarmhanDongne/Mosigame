// [game_menu.dart] 는 태블릿 게임 화면 가장자리의 메뉴 버튼을 그리는 파일이다.
//
// - [Package] : 게임 공통 기반(모든 게임)
// - [Widget] : 평소에는 화면 위에 붙은 '메뉴' 하나, 누르면 규칙·설정([TabletGameMenu])
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 모든 태블릿 게임이 쓰는 메뉴입니다. 게임 화면 전체를 덮는 자리에 놓습니다.
///
/// 닫혀 있을 때는 '메뉴' 버튼 자리만 누름을 받습니다. 열어 두면 4초 뒤 스스로
/// 접히고, 바깥을 눌러도 접힙니다.
class TabletGameMenu extends StatefulWidget {
  const TabletGameMenu({
    super.key,
    required this.rules,
    required this.settings,
    this.at = right,
    this.fromBottom = false,
  });

  /// 위쪽 가운데 안내와 모서리 자리를 피한 기본 위치입니다.
  static const right = .752;

  /// 그 자리에 다른 안내가 있을 때 쓰는 반대쪽 위치입니다.
  static const left = 1 - right;

  /// 위쪽 자리가 넓게 찼을 때 쓰는 왼쪽 끝 위치입니다.
  static const farLeft = .12;

  static const openFor = Duration(seconds: 4);

  final WidgetBuilder rules;
  final WidgetBuilder settings;

  /// 메뉴 가운데의 가로 위치(0~1)입니다.
  final double at;

  /// 위쪽이 자리로 가득 찬 배치에서는 아래 가장자리에 붙입니다.
  final bool fromBottom;

  @override
  State<TabletGameMenu> createState() => _TabletGameMenuState();
}

class _TabletGameMenuState extends State<TabletGameMenu> {
  bool _open = false;

  double get _outward => widget.fromBottom ? 1 : -1;
  Alignment get _edge => Alignment(0, _outward);

  /// 가장자리 쪽 여백은 [edge], 게임판 쪽 여백은 [board]로 둡니다.
  EdgeInsets _insets(double side, double edge, double board) =>
      EdgeInsets.fromLTRB(
        side,
        widget.fromBottom ? board : edge,
        side,
        widget.fromBottom ? edge : board,
      );
  Timer? _timer;
  final _first = FocusNode(debugLabel: 'game-menu-first');

  @override
  void dispose() {
    _first.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _set(bool open) {
    _timer?.cancel();
    if (open) _timer = Timer(TabletGameMenu.openFor, () => _set(false));
    if (mounted) setState(() => _open = open);
    if (!open || !MosiRemoteControl.active) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _first.requestFocus();
    });
  }

  void _show(BuildContext button, WidgetBuilder builder) {
    final origin = mosiOriginOf(button);
    _set(false);
    unawaited(
      showMosiDialog<void>(context: context, origin: origin, builder: builder),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final scale = GameMenuStyle.tabletScale(size);
      return Stack(
        children: [
          if (_open)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () => _set(false),
              ),
            ),
          Positioned(
            top: widget.fromBottom ? null : 0,
            bottom: widget.fromBottom ? 0 : null,
            left: size.width * widget.at,
            child: FractionalTranslation(
              translation: const Offset(-.5, 0),
              child: AnimatedSwitcher(
                duration: MosiMotion.of(
                  context,
                  const Duration(milliseconds: 240),
                ),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => SlideTransition(
                  position: animation.drive(
                    Tween(begin: Offset(0, _outward), end: Offset.zero),
                  ),
                  child: child,
                ),
                layoutBuilder: (current, previous) =>
                    Stack(alignment: _edge, children: [...previous, ?current]),
                child: _open ? _panel(scale) : _tab(scale),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _tab(double scale) => MosiPressable(
    key: const ValueKey('game-menu-tab'),
    semanticLabel: GameMenuCopy.open,
    onPressed: () => _set(true),
    builder: (_, pressed) => Padding(
      padding: _insets(12 * scale, 0, 14 * scale),
      child: AnimatedScale(
        scale: pressed ? .96 : 1,
        alignment: _edge,
        duration: MosiMotion.press,
        child: Container(
          height: 46 * scale,
          padding: EdgeInsets.only(left: 16 * scale, right: 20 * scale),
          decoration: BoxDecoration(
            color: GameMenuStyle.surface,
            borderRadius: widget.fromBottom
                ? BorderRadius.vertical(top: Radius.circular(23 * scale))
                : BorderRadius.vertical(bottom: Radius.circular(23 * scale)),
            boxShadow: GameMenuStyle.float(scale),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameMenuIcon(
                GameMenuGlyph.menu,
                size: 22 * scale,
                color: GameMenuStyle.primary,
              ),
              SizedBox(width: 7 * scale),
              MosiText(
                GameMenuCopy.menu,
                style: GameMenuStyle.text(17 * scale, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _panel(double scale) => Padding(
    key: const ValueKey('game-menu-panel'),
    padding: _insets(24 * scale, 14 * scale, 34 * scale),
    child: Container(
      padding: EdgeInsets.all(4 * scale),
      decoration: BoxDecoration(
        color: GameMenuStyle.surface,
        borderRadius: BorderRadius.circular(30 * scale),
        boxShadow: GameMenuStyle.raised(scale),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (glyph, label, builder) in [
            (GameMenuGlyph.rules, GameMenuCopy.rules, widget.rules),
            (GameMenuGlyph.settings, GameMenuCopy.settings, widget.settings),
          ])
            Builder(
              builder: (button) => GameMenuItem(
                glyph: glyph,
                label: label,
                height: 52,
                gap: 9,
                scale: scale,
                focusNode: glyph == GameMenuGlyph.rules ? _first : null,
                onPressed: () => _show(button, builder),
              ),
            ),
        ],
      ),
    ),
  );
}

/// 메뉴에 적는 말입니다. 태블릿과 휴대폰이 함께 씁니다.
abstract final class GameMenuCopy {
  static String get menu =>
      GameLocale.select(ko: '메뉴', en: 'Menu', zhHans: '菜单', zhHant: '選單');
  static String get open => GameLocale.select(
    ko: '게임 메뉴 열기',
    en: 'Open game menu',
    zhHans: '打开游戏菜单',
    zhHant: '開啟遊戲選單',
  );
  static String get rules =>
      GameLocale.select(ko: '규칙', en: 'Rules', zhHans: '规则', zhHant: '規則');
  static String get settings =>
      GameLocale.select(ko: '설정', en: 'Settings', zhHans: '设置', zhHant: '設定');
  static String get leave =>
      GameLocale.select(ko: '나가기', en: 'Leave', zhHans: '退出', zhHant: '離開');
  static String get resume => GameLocale.select(
    ko: '계속하기',
    en: 'Keep playing',
    zhHans: '继续游戏',
    zhHant: '繼續遊戲',
  );
  static String get roomCode => GameLocale.select(
    ko: '방 코드',
    en: 'Room code',
    zhHans: '房间码',
    zhHant: '房間碼',
  );
}
