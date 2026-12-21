import 'package:project00/preview/platform_help_theme_preview.dart' as help;
import 'package:project00/preview/platform_analytics_theme_preview.dart'
    as analytics;
import 'package:project00/preview/tablet_room_panel_preview.dart' as room;
import 'package:project00/preview/app_start_animation_preview.dart' as startup;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:project00/preview/platform_controls_theme_preview.dart'
    as controls;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/platform_profile_theme_preview.dart'
    as profile;
import 'package:project00/preview/platform_first_launch_theme_preview.dart'
    as guide;
import 'package:project00/preview/platform_auth_theme_preview.dart' as auth;
import 'package:project00/preview/platform_announcement_theme_preview.dart'
    as announcement;
import 'package:project00/preview/platform_store_theme_preview.dart' as store;
import 'package:project00/preview/platform_room_code_theme_preview.dart'
    as code;
import 'package:project00/preview/platform_kick_theme_preview.dart' as kick;

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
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
    'controls': controls.buildPlatformControlsThemePreview,
    'profile': profile.buildPlatformProfileThemePreview,
    'guide': guide.buildPlatformFirstLaunchThemePreview,
    'auth': auth.buildPlatformAuthThemePreview,
    'announcement': announcement.buildPlatformAnnouncementThemePreview,
    'store': store.buildPlatformStoreThemePreview,
    'code': code.buildPlatformRoomCodeThemePreview,
    'kick': kick.buildPlatformKickThemePreview,
    'help': help.buildPlatformHelpThemePreview,
    'analytics': analytics.buildPlatformAnalyticsThemePreview,
    'room': room.buildTabletRoomPanelPreview,
    'startup': startup.buildAppStartAnimationPreview,
  };
  for (final entry in entries.entries) {
    for (final size in [const Size(390, 844), const Size(1194, 834)]) {
      if (entry.key == 'room' && size.width < 600) continue;
      testWidgets(
        '${entry.key} $size changes palette and dimensions without Firebase',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final captureKey = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(key: captureKey, child: entry.value()),
          );
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
          tester
              .widget<DropdownButton<int>>(
                find.byType(DropdownButton<int>).first,
              )
              .onChanged!(1);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(find.byTooltip('공용 버튼 크기·그림자 전환'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          if (entry.key == 'announcement' || entry.key == 'analytics') {
            await tester.tap(
              find.text(entry.key == 'announcement' ? '공지 열기' : '통계 동의 열기'),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull);
          }
          final output = Platform.environment['MOSIGAME_PALETTE_CAPTURE'];
          if (output != null) {
            await tester.runAsync(() async {
              final boundary =
                  captureKey.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              image.dispose();
              Directory(output).createSync(recursive: true);
              File(
                '$output/${entry.key}_${size.width.toInt()}.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
            });
          }

          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        },
      );
    }
  }
}
