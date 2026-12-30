import 'package:flutter/material.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformFirstLaunchThemePreview());
Widget buildPlatformFirstLaunchThemePreview() =>
    PalettePreviewApp(title: '첫 실행 안내', builder: (_) => const _Guide());

class _Guide extends StatefulWidget {
  const _Guide();
  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  bool tablet = false;
  int revision = 0;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SwitchListTile(
        title: const Text('태블릿 안내'),
        value: tablet,
        onChanged: (v) => setState(() {
          tablet = v;
          revision++;
        }),
      ),
      Expanded(
        child: FirstLaunchGuide(
          key: ValueKey(revision),
          forTablet: tablet,
          onFinished: () => setState(() => revision++),
        ),
      ),
    ],
  );
}
