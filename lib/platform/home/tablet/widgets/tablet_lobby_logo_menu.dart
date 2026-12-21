import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide_button.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/localization/locale_settings_button.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

// [tablet_lobby_logo_menu.dart] 는 태블릿 로비 왼쪽 위의 모시겜 로고 메뉴다.
//
// 로고(□모시겜 ⌄)를 누르면 아래로 글자 목록이 하나씩 떨어집니다:
// 게임 상점 → 게임 방법 → 언어. 바깥을 누르거나 상점·게임 방법을 고르면 닫힙니다.
// 언어는 누른 줄 옆에서 말풍선 창(showPlatformPopover)을 열고, 로고 메뉴는
// 언어를 고른 뒤에도 열린 상태를 유지합니다.
// 디자인: Claude Design '태블릿 로비 상단 재배치' B · 로비 + 메뉴 1(글자 목록).

/// 태블릿 로비 왼쪽 위 로고 메뉴입니다.
class TabletLobbyLogoMenu extends StatefulWidget {
  const TabletLobbyLogoMenu({
    super.key,
    required this.foreground,
    required this.onOpenStore,
    this.storeEnabled = true,
  });

  /// 로비 바탕 위 로고·글자 색입니다(선반 테마의 fg).
  final Color foreground;
  final VoidCallback onOpenStore;

  /// 상점 출시 전에는 항목을 남겨 두되 눌리지 않는 상태로 표시합니다.
  final bool storeEnabled;

  @override
  State<TabletLobbyLogoMenu> createState() => _TabletLobbyLogoMenuState();
}

class _TabletLobbyLogoMenuState extends State<TabletLobbyLogoMenu>
    with SingleTickerProviderStateMixin {
  static const _itemCount = 3;

  final _portal = OverlayPortalController();
  final _link = LayerLink();
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration:
        MosiMotion.appear +
        PlatformUiDimensions.tabletLogoMenuStagger * (_itemCount - 1),
  );

  bool get _open => _portal.isShowing;

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  void _toggle() => _open ? _close() : _show();

  void _show() {
    setState(_portal.show);
    _drop.forward(from: 0);
  }

  void _close() {
    if (!_open) return;
    setState(_portal.hide);
    _drop.value = 0;
  }

  /// 상점·게임 방법 동작을 먼저 실행한 다음 메뉴를 닫습니다. 창은 누른 줄의
  /// 위치를 바로 읽어 가므로, 닫기 전에 열어야 그 자리에서 펼쳐집니다.
  void _run(VoidCallback action) {
    action();
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final fg = MosiColors.resolve(context, widget.foreground);
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (overlayContext) => Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('tablet-logo-menu-barrier'),
                behavior: HitTestBehavior.translucent,
                onTap: _close,
              ),
            ),
            CompositedTransformFollower(
              link: _link,
              targetAnchor: Alignment.bottomLeft,
              child: Align(alignment: Alignment.topLeft, child: _items(fg)),
            ),
          ],
        ),
        child: Semantics(
          button: true,
          expanded: _open,
          label: GameLocale.select(
            ko: '모시겜 메뉴',
            en: 'MosiGame menu',
            zhHans: '摩西游戏菜单',
            zhHant: '摩西遊戲選單',
          ),
          excludeSemantics: true,
          child: MosiPressSink(
            child: GestureDetector(
              key: const ValueKey('tablet-logo-menu'),
              behavior: HitTestBehavior.opaque,
              onTap: _toggle,
              child: SizedBox(
                height: PlatformUiDimensions.tabletLogoMenuHeight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MosiLogo(color: fg),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: MosiMotion.state,
                      curve: MosiMotion.curve,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: PlatformUiDimensions.tabletLogoMenuCaretSize,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _items(Color fg) {
    final settings = LocaleSettingsScope.maybeOf(context);
    final entries = <Widget>[
      _LogoMenuItem(
        key: const ValueKey('tablet-logo-menu-store'),
        icon: Icon(Icons.shopping_bag_outlined, color: fg),
        label: context.l10n.gameStore,
        color: fg,
        onTap: widget.storeEnabled ? () => _run(widget.onOpenStore) : null,
      ),
      Builder(
        builder: (itemContext) => _LogoMenuItem(
          key: const ValueKey('tablet-logo-menu-guide'),
          icon: Icon(Icons.help_outline_rounded, color: fg),
          label: context.l10n.howToPlay,
          color: fg,
          onTap: () =>
              _run(() => openFirstLaunchGuide(itemContext, forTablet: true)),
        ),
      ),
      Builder(
        builder: (itemContext) => _LogoMenuItem(
          key: const ValueKey('tablet-logo-menu-language'),
          icon: Icon(Icons.language, color: fg),
          label: context.l10n.language,
          color: fg,
          // 언어 말풍선은 로고 메뉴와 함께 남겨 두어, 언어를 바꿔도
          // 사용자가 같은 메뉴에서 다른 항목을 계속 선택할 수 있습니다.
          onTap: settings?.ready == true
              ? () => showLocaleSettingsDialog(itemContext, settings!)
              : null,
        ),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.only(
        top: PlatformUiDimensions.tabletLogoMenuItemGap,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < entries.length; i++)
              _DropIn(
                animation: _drop,
                index: i,
                count: entries.length,
                child: entries[i],
              ),
          ],
        ),
      ),
    );
  }
}

/// 목록 한 줄: 아이콘 칸 + 글자. 바탕 없이 로비 위에 바로 놓입니다.
class _LogoMenuItem extends StatelessWidget {
  const _LogoMenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Widget icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: MosiPressSink(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? .5 : 1,
            child: SizedBox(
              height: PlatformUiDimensions.tabletLogoMenuItemHeight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: PlatformUiDimensions.tabletLogoMenuIconSlot,
                    child: Center(
                      child: IconTheme.merge(
                        data: const IconThemeData(
                          size: PlatformUiDimensions.tabletLogoMenuIconSize,
                        ),
                        child: icon,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: PlatformUiDimensions.tabletLogoMenuItemGap,
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    style: MosiFonts.sans(
                      locale: Localizations.maybeLocaleOf(context),
                      size: PlatformUiDimensions.tabletLogoMenuTextSize,
                      weight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 항목이 위에서 하나씩 떨어지며 나타납니다(통일안 등장 + 차례 지연).
class _DropIn extends StatelessWidget {
  const _DropIn({
    required this.animation,
    required this.index,
    required this.count,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total =
        MosiMotion.appear +
        PlatformUiDimensions.tabletLogoMenuStagger * (count - 1);
    final start =
        (PlatformUiDimensions.tabletLogoMenuStagger * index).inMicroseconds /
        total.inMicroseconds;
    final end = math.min(
      1.0,
      start + MosiMotion.appear.inMicroseconds / total.inMicroseconds,
    );
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: MosiMotion.curve),
    );
    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final t = curved.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              0,
              -PlatformUiDimensions.tabletLogoMenuDrop * (1 - t),
            ),
            child: Transform.scale(
              scale: MosiMotion.appearScale + (1 - MosiMotion.appearScale) * t,
              alignment: Alignment.topLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
