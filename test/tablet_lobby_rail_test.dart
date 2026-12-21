import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_rail.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() {
  for (final themeId in SeasonalThemeSchedule.ids) {
    testWidgets('$themeId 레일은 배경 계열의 더 짙은 색을 쓴다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final season = SpecialDayThemeData.fromMap({
        'id': themeId,
        'enabled': true,
        'colors': SeasonalThemeSchedule.palette[themeId],
      });

      await tester.pumpWidget(
        SpecialDayThemeScope(
          data: season,
          child: MaterialApp(
            locale: const Locale('ko'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: PlatformTheme.light(specialDayTheme: season),
            home: Builder(
              builder: (context) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(600, 900),
                  padding: EdgeInsets.only(bottom: 34),
                ),
                child: Scaffold(
                  body: SafeArea(
                    bottom: false,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: 120,
                        child: TabletLobbyRail(inset: 16, onOpenStore: () {}),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final railFinder = find.byKey(const ValueKey('tablet-lobby-rail'));
      final rail = tester.widget<AnimatedContainer>(railFinder);
      final decoration = rail.decoration! as BoxDecoration;
      final colors = tester.element(railFinder).platformColors;
      expect(decoration.color, colors.navigationSurface);
      expect(decoration.color, isNot(colors.primary));
      expect(
        decoration.color!.computeLuminance(),
        lessThan(colors.canvas.computeLuminance()),
      );
    });
  }

  testWidgets('레일 판은 하단을 채우고 내용만 안전영역 안에 둔다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(600, 900),
            padding: EdgeInsets.only(bottom: 34),
          ),
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 120,
                  child: TabletLobbyRail(inset: 16, onOpenStore: () {}),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final railFinder = find.byKey(const ValueKey('tablet-lobby-rail'));
    expect(tester.getRect(railFinder).bottom, 900);
    final rail = tester.widget<AnimatedContainer>(railFinder);
    final padding = rail.padding!.resolve(TextDirection.ltr);
    expect(padding.bottom, 50);
  });
}
