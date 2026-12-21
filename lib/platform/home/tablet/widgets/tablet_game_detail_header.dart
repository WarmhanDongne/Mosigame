import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

/// 태블릿 게임 상세의 상단 탐색줄입니다.
///
/// 상세 콘텐츠 위에는 선반 복귀 동작만 남기고, 로비 브랜드 로고는 반복해서
/// 표시하지 않습니다.
class TabletGameDetailHeader extends StatelessWidget {
  const TabletGameDetailHeader({
    super.key,
    required this.theme,
    required this.onBack,
  });

  final MosiShelfTheme theme;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const ValueKey('tablet-game-detail-header'),
      height: 48,
      child: Align(
        alignment: Alignment.centerLeft,
        child: MosiButton(
          key: const ValueKey('tablet-game-detail-back'),
          label: context.l10n.shelf,
          variant: MosiButtonVariant.outline,
          foreground: theme.fg,
          height: PlatformUiDimensions.buttonHeight44,
          fontSize: PlatformUiDimensions.buttonFontSize15,
          radius: PlatformUiDimensions.buttonRadius6,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.chevron_left_rounded),
          onPressed: onBack,
        ),
      ),
    );
  }
}
