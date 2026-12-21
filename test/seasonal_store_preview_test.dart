import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/preview/seasonal_store_preview.dart';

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

  testWidgets(
    'seasonal store comparison and full screen work without overflow',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1194, 834);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: capture, child: const SeasonalStorePreview()),
      );
      await tester.runAsync(() async {
        for (final file in [
          'halloween_store_off.jpg',
          'halloween_store_on.jpg',
          'newyear_store_off.jpg',
          'newyear_store_on.jpg',
          'winter_sleigh_store.jpg',
        ]) {
          await precacheImage(
            AssetImage('assets/images/seasonal/$file'),
            capture.currentContext!,
          );
        }
      });
      await tester.pump(const Duration(seconds: 8));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull);
      for (final id in ['none', 'christmas', 'halloween', 'new-year']) {
        expect(find.byKey(ValueKey('preview-tile-$id')), findsOneWidget);
      }

      Future<void> save(String label) async {
        final folder = Platform.environment['MOSIGAME_SEASONAL_CAPTURE'];
        if (folder == null) return;
        await tester.runAsync(() async {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$folder/store-$label.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
      }

      await save('all');
      for (final (label, id) in [
        ('크리스마스', 'christmas'),
        ('할로윈', 'halloween'),
        ('새해', 'new-year'),
        ('기본', 'none'),
      ]) {
        await tester.tap(find.byKey(const ValueKey('preview-view-menu')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.tap(find.text('$label 전체 화면').last);
        await tester.pump();
        await tester.pump(const Duration(seconds: 8));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(tester.takeException(), isNull, reason: label);
        expect(find.byKey(ValueKey('preview-store-$id')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SeasonalStoreBackdrop),
            matching: find.byKey(const ValueKey('seasonal-store-motion')),
          ),
          id == 'christmas' || id == 'halloween'
              ? findsOneWidget
              : findsNothing,
          reason: label,
        );
        if (id != 'none') {
          final asset = SeasonalThemeArt.asset(id, 'store');
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Image &&
                  widget.image is AssetImage &&
                  (widget.image as AssetImage).assetName == asset,
            ),
            findsWidgets,
            reason: label,
          );
          if (id != 'christmas') {
            final onLayer = tester.widgetList<Opacity>(
              find.descendant(
                of: find.byType(SeasonalStoreBackdrop),
                matching: find.byType(Opacity),
              ),
            );
            expect(onLayer.first.opacity, 1, reason: label);
          }
        }
        await save(id);
      }

      await tester.tap(find.byKey(const ValueKey('preview-view-menu')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.tap(find.text('한눈에 보기').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(
        find.byKey(const ValueKey('preview-tile-christmas')),
        findsOneWidget,
      );
    },
  );

  for (final size in [
    const Size(709, 420),
    const Size(800, 600),
    const Size(600, 960),
    const Size(1024, 768),
    const Size(1133, 744),
    const Size(1366, 1024),
  ]) {
    testWidgets('seasonal store fits ${size.width}x${size.height}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final capture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: capture, child: const SeasonalStorePreview()),
      );
      await tester.pump(const Duration(seconds: 8));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('preview-tile-christmas')),
        findsOneWidget,
      );
      Future<void> save(String label) async {
        final folder = Platform.environment['MOSIGAME_SEASONAL_CAPTURE'];
        if (folder == null) return;
        await tester.runAsync(() async {
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$folder/store-$label.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
      }

      final sizeLabel = '${size.width.toInt()}x${size.height.toInt()}';
      await save('all-$sizeLabel');
      await tester.tap(find.byKey(const ValueKey('preview-view-menu')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.tap(find.text('크리스마스 전체 화면').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('preview-store-christmas')),
        findsOneWidget,
      );
      await save('christmas-$sizeLabel');
      for (final (label, id) in [('할로윈', 'halloween'), ('새해', 'new-year')]) {
        await tester.tap(find.byKey(const ValueKey('preview-view-menu')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        await tester.tap(find.text('$label 전체 화면').last);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(tester.takeException(), isNull, reason: '$id $size');
        expect(find.byKey(ValueKey('preview-store-$id')), findsOneWidget);
        await save('$id-$sizeLabel');
      }
    });
  }

  testWidgets('seasonal store lights and controls finish within 800ms', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1194, 834);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const SeasonalStorePreview());
    await tester.pump(const Duration(milliseconds: 800));
    for (final id in ['halloween', 'new-year']) {
      final backdrop = find.descendant(
        of: find.byKey(ValueKey('preview-store-$id')),
        matching: find.byType(SeasonalStoreBackdrop),
      );
      final litImage = tester.widgetList<Opacity>(
        find.descendant(of: backdrop, matching: find.byType(Opacity)),
      );
      expect(litImage.first.opacity, 1, reason: id);
      final controls = tester.widgetList<IgnorePointer>(
        find.descendant(
          of: find.descendant(
            of: find.byKey(ValueKey('preview-store-$id')),
            matching: find.byType(SeasonalStoreReveal),
          ),
          matching: find.byType(IgnorePointer),
        ),
      );
      expect(controls, isNotEmpty, reason: id);
      expect(
        controls.every((control) => !control.ignoring),
        isTrue,
        reason: id,
      );
    }
  });

  testWidgets('seasonal background covers tablet safe areas', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    addTearDown(tester.view.reset);
    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: const SeasonalStorePreview(
          initialSelectedId: 'christmas',
          showMenu: false,
          removeSafeAreaPadding: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
    final background = find.descendant(
      of: find.byKey(const ValueKey('preview-store-christmas')),
      matching: find.byType(ImageFiltered),
    );
    expect(background, findsWidgets);
    final folder = Platform.environment['MOSIGAME_SEASONAL_CAPTURE'];
    if (folder != null) {
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$folder/store-safe-areas.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      });
    }
  });
}
