import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:project00/platform/home/tablet/widgets/seasonal_seat_layout.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/preview/seasonal_seat_layout_preview.dart';

void main() {
  testWidgets('자리 배치 시즌 배경은 켜진 경우에만 표시된다', (tester) async {
    Widget build(SpecialDayThemeData theme) => SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: SeasonalSeatLayout(
          seatTheme: MosiSeatTheme.finalCall,
          builder: (seatTheme) => Scaffold(
            backgroundColor: seatTheme.ground,
            body: const Center(child: Text('좌석')),
          ),
        ),
      ),
    );

    await tester.pumpWidget(build(SpecialDayThemeData.none));
    expect(find.byType(SeasonalScene), findsNothing);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      MosiSeatTheme.finalCall.ground,
    );

    final halloween = SpecialDayThemeData.fromMap({
      'id': 'halloween',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['halloween'],
    });
    await tester.pumpWidget(build(halloween));
    expect(find.byType(SeasonalScene), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.transparent,
    );
    expect(find.text('좌석'), findsOneWidget);
  });

  testWidgets('태블릿 자리 배치 Preview는 계절 전환 후에도 그려진다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final capture = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: capture, child: const SeasonalSeatLayoutPreview()),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(PlayerLayoutEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('새해').last);
    await tester.runAsync(() async {
      await precacheImage(
        AssetImage(SeasonalThemeArt.asset('new-year', 'seat')!),
        capture.currentContext!,
      );
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(PlayerLayoutEditor), findsOneWidget);
    expect(tester.takeException(), isNull);
    final folder = Platform.environment['MOSIGAME_SEASONAL_CAPTURE'];
    if (folder != null) {
      await tester.runAsync(() async {
        final boundary =
            capture.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$folder/seat-new-year.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      });
    }
  });
}
