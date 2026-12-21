import 'package:flutter/material.dart';
import 'package:game_final_call/tablet/widgets/result_overlay.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() =>
    PalettePreviewApp(title: '파이널콜 결과·팀 색상', builder: (_) => const _Result());

class _Result extends StatefulWidget {
  const _Result();
  @override
  State<_Result> createState() => _ResultState();
}

class _ResultState extends State<_Result> {
  FinalCallTeam team = FinalCallTeam.blue;
  bool draw = false;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        spacing: 12,
        children: [
          for (final value in FinalCallTeam.values)
            TextButton(
              onPressed: () => setState(() {
                team = value;
                draw = false;
              }),
              child: Text(value.name),
            ),
          TextButton(
            onPressed: () => setState(() => draw = !draw),
            child: const Text('무승부 전환'),
          ),
        ],
      ),
      Expanded(
        child: FinalCallResultOverlay(
          winners: const [],
          winningTeam: team,
          isDraw: draw,
          onRestart: () {},
          onHome: () {},
        ),
      ),
    ],
  );
}
