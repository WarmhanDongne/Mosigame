import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/shared_buttons_preview.dart' as buttons;
import 'package:project00/preview/final_call_result_palette_preview.dart'
    as result;
import 'package:project00/preview/russian_roulette_palette_preview.dart'
    as roulette;
import 'package:project00/preview/eleven_palette_preview.dart' as eleven;
import 'package:project00/preview/liars_palette_preview.dart' as liars;
import 'package:project00/preview/final_call_palette_preview.dart'
    as final_call;
import 'package:project00/preview/game_presentation_preview.dart'
    as presentation;
import 'package:project00/preview/penalty_palette_preview.dart' as penalty;
import 'package:project00/preview/tutorial_end_palette_preview.dart' as end;

void main() {
  setUpAll(() async {
    if (Platform.environment['MOSIGAME_PALETTE_CAPTURE'] == null) return;
    for (final family in ['IBMPlexSansKR', 'DoHyeon', 'SpaceGrotesk']) {
      final suffix = family == 'IBMPlexSansKR' || family == 'SpaceGrotesk'
          ? 'Bold'
          : 'Regular';
      for (final name in [family, 'packages/game_kit/$family']) {
        final loader = FontLoader(name)
          ..addFont(
            rootBundle.load(
              'packages/game_kit/assets/fonts/$family-$suffix.ttf',
            ),
          );
        await loader.load();
      }
    }
  });
  final entries = <String, Widget Function()>{
    'buttons': buttons.buildPreview,
    'result': result.buildPreview,
    'roulette': roulette.buildPreview,
    'eleven': eleven.buildPreview,
    'liars': liars.buildPreview,
    'finalCall': final_call.buildPreview,
    'presentation': presentation.buildPreview,
    'penalty': penalty.buildPreview,
    'end': end.buildPreview,
  };
  for (final entry in entries.entries) {
    testWidgets('${entry.key} renders and switches key color', (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final captureKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: captureKey, child: entry.value()),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull);
      final picker = tester.widget<DropdownButton<int>>(
        find.byType(DropdownButton<int>).first,
      );
      picker.onChanged!(1);
      await tester.pump();
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      final output = Platform.environment['MOSIGAME_PALETTE_CAPTURE'];
      if (output != null) {
        await tester.runAsync(() async {
          final boundary =
              captureKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          Directory(output).createSync(recursive: true);
          File(
            '$output/${entry.key}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
