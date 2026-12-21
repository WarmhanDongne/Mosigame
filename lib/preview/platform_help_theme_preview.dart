import 'package:flutter/material.dart';
import 'package:project00/platform/home/howtoplay/screens/how_to_play_screen.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformHelpThemePreview());

Widget buildPlatformHelpThemePreview() => PalettePreviewApp(
  title: '플랫폼 사용 안내',
  builder: (_) => const HowToPlayScreen(),
);
