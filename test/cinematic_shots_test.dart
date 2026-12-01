// 로비 게임 상세의 1인칭 규칙 연출을 몇 장면 PNG로 떠서 눈으로 확인합니다.
// 실행: flutter test test/cinematic_shots_test.dart → build/cinematic_shots/*.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/tablet/widgets/detail/game_cinematic.dart';

Future<void> _loadFonts() async {
  const files = <String, List<String>>{
    'IBMPlexSansKR': [
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Regular.ttf',
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Bold.ttf',
    ],
    'SpaceGrotesk': ['packages/game_kit/assets/fonts/SpaceGrotesk-Bold.ttf'],
    // ELEVEN 본문 글꼴(Noto Sans KR)은 번들되지 않아 테스트에서는 같은 한글 글꼴로 대신합니다.
    'Noto Sans KR': [
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Regular.ttf',
      'packages/game_kit/assets/fonts/IBMPlexSansKR-Bold.ttf',
    ],
    'DoHyeon': ['packages/game_kit/assets/fonts/DoHyeon-Regular.ttf'],
  };
  for (final entry in files.entries) {
    for (final family in [entry.key, 'packages/game_kit/${entry.key}']) {
      final loader = FontLoader(family);
      for (final path in entry.value) {
        final file = File(path);
        if (file.existsSync()) {
          loader.addFont(
            Future.value(ByteData.view(file.readAsBytesSync().buffer)),
          );
        }
      }
      await loader.load();
    }
  }
  // ELEVEN 숫자 글꼴입니다.
  final stencil = File('assets/fonts/StardosStencil-Bold.ttf');
  if (stencil.existsSync()) {
    await (FontLoader('StardosStencil')..addFont(
          Future.value(ByteData.view(stencil.readAsBytesSync().buffer)),
        ))
        .load();
  }
  final bodoni = File('assets/fonts/BodoniModa-Variable.ttf');
  if (bodoni.existsSync()) {
    await (FontLoader('BodoniModa')..addFont(
          Future.value(ByteData.view(bodoni.readAsBytesSync().buffer)),
        ))
        .load();
  }
}

void main() {
  setUpAll(_loadFonts);
  const cases = <String, List<double>>{
    'liars_poker': [1, 5, 9, 13, 16.5, 19],
    'final_call': [1, 5, 9, 14, 20, 28],
    'russian_roulette': [1, 6, 12, 16, 18.5, 26],
    // ELEVEN 스토리보드 장면 1–9.
    'eleven': [1, 4.2, 6.6, 8.1, 11.8, 14.2, 17.8, 21, 26, 30],
  };
  for (final MapEntry(key: id, value: times) in cases.entries) {
    testWidgets('$id 연출', (tester) async {
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(726, 480) * 2;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Material(
            child: RepaintBoundary(key: key, child: buildGameCinematic(id)!),
          ),
        ),
      );
      var now = 0.0;
      for (final t in times) {
        // 그림을 풀 시간을 주고, 연출 시계를 원하는 시각까지 보냅니다.
        while (now < t) {
          final step = (t - now).clamp(0.0, .1);
          await tester.pump(Duration(microseconds: (step * 1e6).round()));
          now += step;
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await tester.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('build/cinematic_shots')
            ..createSync(recursive: true);
          File(
            '${dir.path}/${id}_${t.toString().replaceAll('.', '_')}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
