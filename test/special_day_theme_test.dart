import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_service.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';

void main() {
  test('annual holiday windows use Korean dates and a seven-day span', () {
    final christmas = SeasonalThemeSchedule.defaultWindow('christmas', 2026);
    expect(christmas.start, DateTime.utc(2026, 12, 21, 15));
    expect(christmas.end, DateTime.utc(2026, 12, 28, 15));
    final newYear = SeasonalThemeSchedule.defaultWindow('new-year', 2027);
    expect(newYear.start, DateTime.utc(2026, 12, 28, 15));
    expect(newYear.end, DateTime.utc(2027, 1, 4, 15));
  });

  test('음력 명절은 그 해의 양력 날짜에 켜지고 표에 없는 해에는 켜지지 않는다', () {
    final chuseok = SeasonalThemeSchedule.defaultWindow('chuseok', 2027);
    expect(chuseok.start, DateTime.utc(2027, 9, 11, 15));
    expect(SeasonalThemeSchedule.windowFor('seollal', 2050, const {}), isNull);
  });

  test('one-year override expires, and multiple active themes fail closed', () {
    final document = <String, dynamic>{
      'themes': {
        'christmas': {
          'enabled': true,
          'override': {
            'year': 2026,
            'startDate': '2026-12-20',
            'endDate': '2026-12-26',
          },
        },
        'new-year': {'enabled': true},
      },
    };
    expect(
      SeasonalThemeSchedule.activeTheme(
        document,
        DateTime.utc(2026, 12, 19, 15),
      ).id,
      'christmas',
    );
    expect(
      SeasonalThemeSchedule.activeTheme(
        document,
        DateTime.utc(2026, 12, 28, 15),
      ).id,
      'new-year',
    );
    expect(
      SeasonalThemeSchedule.activeTheme(
        document,
        DateTime.utc(2027, 12, 21, 15),
      ).id,
      'christmas',
    );
    (document['themes'] as Map)['christmas']['override'] = {
      'year': 2026,
      'startDate': '2026-12-25',
      'endDate': '2027-01-02',
    };
    expect(
      SeasonalThemeSchedule.activeTheme(document, DateTime.utc(2026, 12, 29)),
      SpecialDayThemeData.none,
    );
  });
  test('special-day config parses colors, window and device targets', () {
    final theme = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'startsAt': '2026-12-24T00:00:00Z',
      'endsAt': '2026-12-27T00:00:00Z',
      'renderer': 'palette',
      'targetDevices': ['phone'],
      'colors': {
        'primary': '#C62828',
        'background': '#FFF8E1',
        'foreground': '#3E2723',
      },
    });

    expect(theme.id, 'christmas');
    expect(theme.primary, 0xFFC62828);
    expect(theme.canvas, 0xFFFFF8E1);
    expect(theme.text, 0xFF3E2723);
    expect(
      theme.isActiveAt(DateTime.utc(2026, 12, 25), device: 'phone'),
      isTrue,
    );
    expect(
      theme.isActiveAt(DateTime.utc(2026, 12, 25), device: 'tablet'),
      isFalse,
    );
    expect(
      theme.isActiveAt(DateTime.utc(2026, 12, 27), device: 'phone'),
      isFalse,
    );
  });

  test('invalid or missing config falls back to the normal theme', () {
    expect(SpecialDayThemeData.fromMap(null).enabled, isFalse);
    expect(
      SpecialDayThemeData.fromMap(null).activeAt(DateTime.now()),
      SpecialDayThemeData.none,
    );
  });

  test('service reads one document and filters inactive config', () async {
    final service = SpecialDayThemeService(
      readDocument: () async => {
        'enabled': true,
        'startsAt': '2026-12-01T00:00:00Z',
        'endsAt': '2026-12-31T00:00:00Z',
        'colors': {'primary': '#176B45'},
      },
    );

    final active = await service.load(now: DateTime.utc(2026, 12, 8));
    final inactive = await service.load(now: DateTime.utc(2027, 1, 1));
    expect(active.primary, 0xFF176B45);
    expect(inactive, SpecialDayThemeData.none);
  });

  test('primary derives a palette and explicit values override it', () {
    final theme = SpecialDayThemeData.fromMap({
      'enabled': true,
      'colors': {'primary': '#C62828', 'text': '#3E2723', 'danger': '#8A1020'},
    });
    final materialTheme = PlatformTheme.light(specialDayTheme: theme);
    final colors = materialTheme.extension<PlatformColors>()!;

    expect(colors.primary, const Color(0xFFC62828));
    expect(colors.canvas, isNot(PlatformColors.light.canvas));
    expect(colors.text, const Color(0xFF3E2723));
    expect(colors.danger, const Color(0xFF8A1020));

    final normalTheme = PlatformTheme.light();
    final normalMosiColors = normalTheme.extension<MosiColorTheme>()!;
    expect(normalMosiColors.resolve(MosiColors.lime), MosiColors.lime);
    expect(
      materialTheme.extension<MosiColorTheme>()!.resolve(MosiColors.lime),
      const Color(0xFFC62828),
    );
    expect(
      materialTheme.extension<MosiColorTheme>()!.resolve(
        MosiColors.navy.withValues(alpha: .25),
      ),
      const Color(0xFF3E2723).withValues(alpha: .25),
    );
    final mosiTheme = materialTheme.extension<MosiColorTheme>()!;
    expect(mosiTheme.resolve(const Color(0xFF2B1E6B)), const Color(0xFFC62828));
    expect(mosiTheme.resolve(const Color(0xFFE0243A)), const Color(0xFF8A1020));
    expect(mosiTheme.resolve(const Color(0xFFF4EFFF)), colors.surface);
    MosiRuntimeColors.update(mosiTheme);
    expect(
      MosiRuntimeColors.resolve(const Color(0xFF2B1E6B)),
      const Color(0xFFC62828),
    );
    MosiRuntimeColors.update(MosiColorTheme.base);
  });
}
