import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformAnalyticsThemePreview());

Widget buildPlatformAnalyticsThemePreview() => PalettePreviewApp(
  title: '통계 동의',
  builder: (context) => Center(
    child: TextButton(
      onPressed: () => showMosiDialog<bool>(
        context: context,
        builder: (_) => const AnalyticsConsentDialog(),
      ),
      child: const Text('통계 동의 열기'),
    ),
  ),
);
