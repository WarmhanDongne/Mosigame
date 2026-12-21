import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/store_purchase_flow_preview.dart';

void main() {
  setUpAll(() async {
    for (final family in ['IBMPlexSansKR', 'DoHyeon', 'SpaceGrotesk']) {
      final suffix = family == 'DoHyeon' ? 'Regular' : 'Bold';
      for (final name in [family, 'packages/game_kit/$family']) {
        await (FontLoader(name)..addFont(
              rootBundle.load(
                'packages/game_kit/assets/fonts/$family-$suffix.ttf',
              ),
            ))
            .load();
      }
    }
  });

  testWidgets('purchase preview shows confirm, paying, done and retry states', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 768);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: capture, child: const StorePurchaseFlowPreview()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('이 게임을 구매할까요?'), findsOneWidget);
    expect(tester.takeException(), isNull);

    Future<void> save(String state) async {
      final folder = Platform.environment['MOSIGAME_SEASONAL_CAPTURE'];
      if (folder == null) return;
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$folder/purchase-$state.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      });
    }

    await save('confirm');
    await tester.tap(find.text('₩4,130 결제하기'));
    await tester.pump();
    expect(find.text('결제 중…'), findsOneWidget);
    await save('paying');
    await tester.pump(const Duration(milliseconds: 901));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('구매 완료!'), findsOneWidget);
    await save('done');

    await tester.tap(find.byKey(const ValueKey('purchase-preview-menu')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('결제 실패 보기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('₩4,130 결제하기'));
    await tester.pump(const Duration(milliseconds: 901));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('결제를 완료하지 못했어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(709, 420), const Size(600, 960)]) {
    testWidgets('purchase preview fits ${size.width}x${size.height}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(const StorePurchaseFlowPreview());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('이 게임을 구매할까요?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
