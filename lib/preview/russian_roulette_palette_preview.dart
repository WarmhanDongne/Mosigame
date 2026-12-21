import 'package:flutter/material.dart';
import 'package:game_russian_roulette/ui.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() =>
    PalettePreviewApp(title: '러시안 룰렛 단계·팔레트', builder: (_) => const _Stage());

class _Stage extends StatefulWidget {
  const _Stage();
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  double time = 0;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Slider(
        value: time,
        min: 0,
        max: 9999,
        onChanged: (v) => setState(() => time = v),
      ),
      Expanded(child: RouletteStage(model: roulettePreviewModel(time.round()))),
    ],
  );
}
