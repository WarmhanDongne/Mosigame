import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/preview/christmas_lights_motion_preview.dart';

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

  testWidgets('three real light motion options render without overflow', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1194, 834);
    addTearDown(tester.view.reset);

    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: const ChristmasLightsMotionPreview(),
      ),
    );
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/images/seasonal/winter_lobby_bg_b54233cc.jpg'),
        capture.currentContext!,
      );
    });
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();

    expect(tester.takeException(), isNull);
    for (final motion in SeasonalLightMotion.values.where(
      (value) => value != SeasonalLightMotion.current,
    )) {
      expect(
        find.byKey(ValueKey('lights-motion-${motion.name}')),
        findsOneWidget,
      );
    }

    final folder = Platform.environment['MOSIGAME_LIGHTS_CAPTURE'];
    if (folder != null) {
      Directory(folder).createSync(recursive: true);
      await tester.runAsync(() async {
        final bytes = await _capture(capture);
        await File(
          '$folder/christmas-lights-motion-3-options.png',
        ).writeAsBytes(bytes);
      });
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 200));
        await tester.runAsync(() async {
          final bytes = await _capture(capture);
          await File(
            '$folder/christmas-lights-frame-${frame.toString().padLeft(2, '0')}.png',
          ).writeAsBytes(bytes);
        });
      }
    }
  });

  testWidgets('pause control freezes every light option', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 700);
    addTearDown(tester.view.reset);

    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: const ChristmasLightsMotionPreview(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const ValueKey('lights-motion-toggle')));
    await tester.pump();

    final before = await tester.runAsync(() => _capture(capture));
    await tester.pump(const Duration(seconds: 2));
    final after = await tester.runAsync(() => _capture(capture));

    expect(after, before);
    expect(find.byTooltip('세 안 재생'), findsOneWidget);
  });

  testWidgets('production Christmas scene uses festive sparkle only', (
    tester,
  ) async {
    final season = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: season,
        child: const MaterialApp(
          home: SeasonalScene(scene: 'lobby', child: SizedBox.expand()),
        ),
      ),
    );

    final lights = tester.widget<SeasonalStringLights>(
      find.byType(SeasonalStringLights),
    );
    expect(lights.motion, SeasonalLightMotion.festiveSparkle);
    expect(
      const SeasonalStringLights.production(themeId: 'halloween').motion,
      SeasonalLightMotion.current,
    );
    expect(
      const SeasonalStringLights.production(themeId: 'new-year').motion,
      SeasonalLightMotion.current,
    );
  });

  testWidgets('new lobby can keep the seasonal background without lights', (
    tester,
  ) async {
    final season = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: season,
        child: const MaterialApp(
          home: SeasonalScene(
            scene: 'lobby',
            showStringLights: false,
            child: SizedBox.expand(),
          ),
        ),
      ),
    );

    expect(find.byType(SeasonalScene), findsOneWidget);
    expect(find.byType(SeasonalStringLights), findsNothing);
  });
}

Future<Uint8List> _capture(GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}
