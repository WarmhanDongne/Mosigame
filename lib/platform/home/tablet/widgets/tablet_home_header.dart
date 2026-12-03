import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/locale_settings_button.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/profile/widgets/tablet_profile.dart';

/// 태블릿 로비 맨 위 줄입니다: 상점/선반 버튼, 로고, 언어 버튼, 내 프로필.
class TabletHomeHeader extends StatelessWidget {
  // 상점 공개 전까지 로비의 진입 버튼을 숨깁니다.
  static const _showGameStore = false;

  const TabletHomeHeader({
    super.key,
    required this.theme,
    required this.onOpenStore,
    this.onBack,
    this.profile,
  });

  final MosiShelfTheme theme;
  final VoidCallback onOpenStore;
  final VoidCallback? onBack;

  /// 오른쪽 프로필 자리입니다. null이면 로그인한 사용자의 [Profile]을 씁니다.
  /// Preview처럼 Firebase 없이 띄울 때만 대신 넣습니다.
  final Widget? profile;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Visibility(
                visible: _showGameStore || onBack != null,
                child: MosiButton(
                  label: onBack == null
                      ? context.l10n.gameStore
                      : context.l10n.shelf,
                  variant: MosiButtonVariant.outline,
                  foreground: theme.fg,
                  height: 44,
                  fontSize: 15,
                  radius: 6,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: Icon(
                    onBack == null
                        ? Icons.shopping_bag_outlined
                        : Icons.chevron_left_rounded,
                  ),
                  onPressed: onBack ?? onOpenStore,
                ),
              ),
            ),
          ),
          MosiLogo(color: theme.fg),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LocaleSettingsButton(
                    darkBackground: theme.fg == MosiColors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: profile ?? Profile(foreground: theme.fg)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
