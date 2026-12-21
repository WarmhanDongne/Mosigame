import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide_button.dart';
import 'package:project00/platform/localization/locale_settings_button.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

/// 태블릿 로비 왼쪽 세로 줄입니다.
///
/// 화면 왼쪽 끝에 위아래로 꽉 찬 판을 깔고(바탕보다 조금 어두운 색, 본문
/// 쪽 잉크 테두리), 맨 위에 로고, 맨 아래에 상점 → 도움말 → 언어를
/// 세웁니다. 언어는 누른 버튼 오른쪽 옆에 말풍선 창을 엽니다.
class TabletLobbyRail extends StatelessWidget {
  const TabletLobbyRail({
    super.key,
    required this.onOpenStore,
    this.compact = false,
    this.inset = 32,
  });

  final VoidCallback onOpenStore;

  /// 작은 태블릿에서는 프로필 고리를 줄입니다.
  final bool compact;

  /// 판 안 위아래 여백입니다. 본문 바깥 여백과 같게 두어 로고·프로필이
  /// 방 패널의 위·아래 끝과 나란해집니다.
  final double inset;

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    final panel = colors.navigationSurface;
    final fg = colors.onNavigationSurface;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    const iconGap = SizedBox(
      height: PlatformUiDimensions.tabletLobbyRailIconGap,
    );
    return AnimatedContainer(
      key: const ValueKey('tablet-lobby-rail'),
      duration: MosiMotion.fade,
      curve: MosiMotion.curve,
      padding: EdgeInsets.fromLTRB(
        PlatformUiDimensions.tabletLobbyRailSidePadding,
        inset,
        PlatformUiDimensions.tabletLobbyRailSidePadding,
        inset + safeBottom,
      ),
      decoration: BoxDecoration(
        color: panel,
        border: Border(
          right: BorderSide(
            color: colors.border,
            width: PlatformUiDimensions.tabletLobbyRailBorderWidth,
          ),
        ),
      ),
      child: Column(
        children: [
          Semantics(
            label: '모시겜',
            excludeSemantics: true,
            child: MosiLogo(
              color: fg,
              showText: false,
              markSize: PlatformUiDimensions.tabletLobbyRailLogoSize,
            ),
          ),
          const Spacer(),
          MosiIconButton(
            key: const ValueKey('tablet-lobby-store-button'),
            icon: Icons.shopping_bag_outlined,
            tooltip: context.l10n.gameStore,
            color: fg,
            size: PlatformUiDimensions.tabletLobbyRailIconSize,
            iconSize: PlatformUiDimensions.text22,
            borderWidth: PlatformUiDimensions.tabletLobbyRailIconBorderWidth,
            onPressed: onOpenStore,
          ),
          iconGap,
          FirstLaunchGuideButton(
            forTablet: true,
            foreground: fg,
            diameter: PlatformUiDimensions.tabletLobbyRailIconSize,
            borderWidth: PlatformUiDimensions.tabletLobbyRailIconBorderWidth,
          ),
          iconGap,
          LocaleSettingsButton(darkBackground: panel.computeLuminance() < .45),
        ],
      ),
    );
  }
}
