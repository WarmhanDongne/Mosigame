import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide_button.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() => runApp(const TabletFirstLaunchGuidePreview());

/// 로비 도움말 버튼에서 실제 태블릿 4단계 안내를 여는 Preview입니다.
class TabletFirstLaunchGuidePreview extends StatelessWidget {
  const TabletFirstLaunchGuidePreview({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PlatformTheme.light(),
    home: Builder(
      builder: (context) {
        final background = context.mosiColor(MosiColors.violet);
        final foreground = context.mosiColor(MosiColors.white);
        return Scaffold(
          backgroundColor: background,
          body: SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: FirstLaunchGuideButton(
                  forTablet: true,
                  foreground: foreground,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
