import 'package:project00/platform/localization/locale_settings_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide_button.dart';
import 'package:project00/platform/home/phone/widgets/phone_profile.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

/// 휴대폰 홈 머리: 보라 띠 위 로고 + 플레이 방법 + 내 프로필.
class PhoneHeader extends StatelessWidget {
  const PhoneHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final violet = context.mosiColor(MosiColors.violet);
    final seasonal = SpecialDayThemeScope.of(context).enabled;
    final white = context.mosiColor(MosiColors.white);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          18,
          MediaQuery.paddingOf(context).top + 12,
          14,
          16,
        ),
        decoration: BoxDecoration(
          color: seasonal ? Colors.transparent : violet,
        ),
        child: Row(
          children: [
            const Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MosiLogo(markSize: 26),
                ),
              ),
            ),
            const SizedBox(width: 4),
            // 그룹 참여 버튼은 화면 하단 고정 바(PhoneHome)로 옮겼습니다.
            FirstLaunchGuideButton(
              forTablet: false,
              foreground: white,
              diameter: PlatformUiDimensions.lobbyHeaderCircleDiameter,
            ),
            const SizedBox(width: 4),
            // 지구 아이콘은 테두리 원 없이 그대로 둡니다.
            const LocaleSettingsButton(
              diameter: PlatformUiDimensions.lobbyHeaderCircleDiameter,
              iconSize: PlatformUiDimensions.lobbyHeaderIconSize,
            ),
            const SizedBox(width: 6),
            const PhoneProfile(),
          ],
        ),
      ),
    );
  }
}
