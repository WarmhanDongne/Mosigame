import 'package:flutter/material.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/penalty/roulette.dart';
import 'support/palette_preview_app.dart';

void main() => runApp(buildPreview());
Widget buildPreview() =>
    PalettePreviewApp(title: '벌칙 룰렛', builder: (_) => const _Penalty());

class _Penalty extends StatefulWidget {
  const _Penalty();
  @override
  State<_Penalty> createState() => _PenaltyState();
}

class _PenaltyState extends State<_Penalty> {
  int attempt = 1, restart = 0;
  bool eliminated = false;
  String result = '원판을 돌려보세요';
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        children: [
          for (var n = 1; n <= 3; n++)
            TextButton(
              onPressed: () => setState(() {
                attempt = n;
                restart++;
              }),
              child: Text('$n차'),
            ),
          TextButton(
            onPressed: () => setState(() => eliminated = !eliminated),
            child: Text(eliminated ? '탈락 결과' : '생존 결과'),
          ),
          TextButton(
            onPressed: () => setState(() {
              DeviceLayout.readArguments(
                DeviceLayout.isTv ? const [] : const ['--tv'],
              );
              restart++;
            }),
            child: Text(DeviceLayout.isTv ? '태블릿으로 보기' : 'TV로 보기'),
          ),
          TextButton(
            onPressed: () => setState(() => restart++),
            child: const Text('다시'),
          ),
        ],
      ),
      Text(result),
      Expanded(
        child: PenaltyRoulette(
          key: ValueKey(restart),
          attemptCount: attempt,
          onPrepareResult: () async =>
              eliminated ? RouletteResult.eliminated : RouletteResult.safe,
          onResult: (value) => setState(() => result = value.name),
        ),
      ),
    ],
  );
}
