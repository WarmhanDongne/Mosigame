import 'package:project00/platform/theme/platform_paints.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

/// Keeps verification on the app background without showing login or lobby UI.
class AppStartupSurface extends StatelessWidget {
  const AppStartupSurface({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PlatformPaints.resolve(
      MosiColorTheme.of(context),
      MosiColors.violet,
    ),
    body: SafeArea(
      child: Center(
        child:
            child ??
            MosiLoadingDots(
              size: 10,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                Colors.white,
              ),
            ),
      ),
    ),
  );
}
