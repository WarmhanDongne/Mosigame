import 'package:flutter/material.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_presentation.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() => PalettePreviewApp(
  title: '게임 상세 표시 등록부',
  builder: (_) => const _Presentation(),
);

class _Presentation extends StatefulWidget {
  const _Presentation();
  @override
  State<_Presentation> createState() => _PresentationState();
}

class _PresentationState extends State<_Presentation> {
  String game = 'liars_poker';
  int mode = 0;
  @override
  Widget build(BuildContext context) {
    final entry = GamePresentationCatalog.find(game)!;
    return Column(
      children: [
        Wrap(
          spacing: 12,
          children: [
            DropdownButton<String>(
              value: game,
              items: [
                for (final id in [
                  'liars_poker',
                  'final_call',
                  'russian_roulette',
                  'eleven',
                  'mafia',
                ])
                  DropdownMenuItem(value: id, child: Text(id)),
              ],
              onChanged: (v) => setState(() => game = v!),
            ),
            for (var i = 0; i < 3; i++)
              TextButton(
                onPressed: () => setState(() => mode = i),
                child: Text(['플레이', '구성품', '시네마틱'][i]),
              ),
          ],
        ),
        Expanded(
          child: switch (mode) {
            0 => entry.preview(),
            1 => entry.parts(4),
            _ =>
              buildGameCinematic(game) ??
                  const Center(child: Text('등록된 연출 없음')),
          },
        ),
      ],
    );
  }
}
