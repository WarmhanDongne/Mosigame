import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_liars_poker/shared/widgets/pressable_button.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() =>
    PalettePreviewApp(title: '공용 버튼', builder: (_) => const _Buttons());

class _Buttons extends StatefulWidget {
  const _Buttons();
  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  var enabled = true;
  var loading = false;
  var count = 0;
  double width = 220;
  void countTap() => setState(() => count++);
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      SwitchListTile(
        title: const Text('활성'),
        value: enabled,
        onChanged: (v) => setState(() => enabled = v),
      ),
      SwitchListTile(
        title: const Text('로딩'),
        value: loading,
        onChanged: (v) => setState(() => loading = v),
      ),
      Slider(
        value: width,
        min: 140,
        max: 300,
        onChanged: (v) => setState(() => width = v),
      ),
      Text('클릭 횟수: $count'),
      const SizedBox(height: 16),
      Center(
        child: SizedBox(
          width: width,
          child: MosiButton(
            label: '공용 버튼',
            loading: loading,
            onPressed: enabled ? countTap : null,
            expand: true,
          ),
        ),
      ),
      const SizedBox(height: 24),
      Center(
        child: FinalCallPopButton(
          width: width,
          semanticLabel: '파이널콜 버튼',
          onPressed: enabled && !loading ? countTap : null,
          child: const Text('파이널콜'),
        ),
      ),
      const SizedBox(height: 24),
      Center(
        child: MosiSurfaceButton(
          width: width,
          height: 64,
          radius: 8,
          background: MosiColorTheme.of(context).primary,
          borderColor: MosiColorTheme.of(context).border,
          shadowColor: MosiPressShadow.color,
          onPressed: enabled && !loading ? countTap : null,
          child: Text(
            '색상·길이 전달',
            style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
          ),
        ),
      ),
      const SizedBox(height: 24),
      Center(
        child: MosiPressable(
          onPressed: enabled && !loading ? countTap : null,
          semanticLabel: '라이어스 버튼',
          builder: (_, pressed) => LiarsPokerArcadeButtonSurface(
            label: 'Liar',
            width: width,
            height: 120,
            pressed: pressed,
            enabled: enabled && !loading,
          ),
        ),
      ),
    ],
  );
}
