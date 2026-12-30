import 'package:flutter/material.dart';
import 'package:project00/platform/widgets/platform_components.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPlatformControlsThemePreview());
Widget buildPlatformControlsThemePreview() =>
    PalettePreviewApp(title: '플랫폼 버튼·패널·안내', builder: (_) => const _Controls());

class _Controls extends StatefulWidget {
  const _Controls();
  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool enabled = true, busy = false;
  int taps = 0;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      SwitchListTile(
        title: const Text('활성'),
        value: enabled,
        onChanged: (v) => setState(() => enabled = v),
      ),
      SwitchListTile(
        title: const Text('로딩'),
        value: busy,
        onChanged: (v) => setState(() => busy = v),
      ),
      Text('실행 횟수: $taps'),
      for (final style in PlatformButtonStyle.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PlatformButton(
            label: style.name,
            style: style,
            loading: busy,
            onPressed: enabled ? () => setState(() => taps++) : null,
          ),
        ),
      const PlatformPanel(child: PlatformSectionTitle(title: '공용 패널')),
      for (final style in PlatformNoticeStyle.values)
        PlatformNotice(message: '상태 안내 ${style.name}', style: style),
      const PlatformTag(label: '선택된 항목', highlighted: true),
    ],
  );
}
