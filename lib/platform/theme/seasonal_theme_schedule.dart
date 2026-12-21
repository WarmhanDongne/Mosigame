import 'special_day_theme.dart';

/// Firestore appConfig/seasonalThemes에 저장하는 세 행사 일정입니다.
/// 날짜는 한국시간의 달력 날짜이며 끝 날짜도 화면에 표시되는 마지막 날입니다.
abstract final class SeasonalThemeSchedule {
  static const ids = <String>['christmas', 'halloween', 'new-year'];
  static const _kstOffset = Duration(hours: 9);

  // 두 시안의 공통 역할 색. 최신 추가 화면 ZIP의 버튼 규격을 최종값으로 둡니다.
  // 개별 화면은 이 정의를 읽고, 색 코드를 복사하지 않습니다.
  static const palette = <String, Map<String, String>>{
    'christmas': {
      'primary': '#D8383F',
      'canvas': '#0A1338',
      'surface': '#FFFFFF',
      'surfaceMuted': '#F7F4EC',
      'border': '#111111',
      'text': '#0E0A3D',
      'textMuted': '#55527A',
      'success': '#A6D75A',
      'warning': '#F6D45E',
    },
    'halloween': {
      'primary': '#E8640F',
      'canvas': '#1A0B2E',
      'surface': '#FFFFFF',
      'surfaceMuted': '#F7F4EC',
      'border': '#111111',
      'text': '#0E0A3D',
      'textMuted': '#55527A',
      'success': '#A6D75A',
      'warning': '#FFD36B',
    },
    'new-year': {
      'primary': '#D4307A',
      'canvas': '#0B0F2E',
      'surface': '#FFFFFF',
      'surfaceMuted': '#F7F4EC',
      'border': '#111111',
      'text': '#0E0A3D',
      'textMuted': '#55527A',
      'success': '#A6D75A',
      'warning': '#F2D675',
    },
  };

  static DateTime _date(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match == null) throw const FormatException('날짜 형식은 YYYY-MM-DD');
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final value = DateTime.utc(year, month, day);
    if (value.year != year || value.month != month || value.day != day) {
      throw const FormatException('존재하지 않는 날짜');
    }
    return value.subtract(_kstOffset);
  }

  static ({DateTime start, DateTime end}) defaultWindow(String id, int year) {
    final center = switch (id) {
      'christmas' => DateTime.utc(year, 12, 25),
      'halloween' => DateTime.utc(year, 10, 31),
      'new-year' => DateTime.utc(year, 1, 1),
      _ => throw ArgumentError.value(id, 'id'),
    };
    return (
      start: center.subtract(const Duration(days: 3) + _kstOffset),
      end: center.add(const Duration(days: 4)).subtract(_kstOffset),
    );
  }

  static ({DateTime start, DateTime end})? windowFor(
    String id,
    int year,
    Map<String, dynamic> entry,
  ) {
    final override = entry['override'];
    if (override is Map && override['year'] == year) {
      try {
        final start = _date(override['startDate'] as String);
        final end = _date(
          override['endDate'] as String,
        ).add(const Duration(days: 1));
        if (end.isAfter(start)) return (start: start, end: end);
      } catch (_) {
        return null;
      }
      return null;
    }
    return defaultWindow(id, year);
  }

  /// 서버 기준 시각에서 한 개의 활성 테마를 고릅니다. 중복 일정은
  /// 운영 저장 함수에서 차단하며, 오래된 잘못된 문서는 기본 UI로 처리합니다.
  static SpecialDayThemeData activeTheme(
    Map<String, dynamic>? document,
    DateTime serverNow, {
    String? device,
  }) {
    final source = document?['themes'];
    if (source is! Map) return SpecialDayThemeData.none;
    final now = serverNow.toUtc();
    final localYear = now.add(_kstOffset).year;
    final active = <SpecialDayThemeData>[];
    for (final id in ids) {
      final raw = source[id];
      if (raw is! Map || raw['enabled'] != true) continue;
      final entry = raw.map((key, value) => MapEntry(key.toString(), value));
      for (final year in {localYear - 1, localYear, localYear + 1}) {
        final window = windowFor(id, year, entry);
        if (window == null ||
            now.isBefore(window.start) ||
            !now.isBefore(window.end)) {
          continue;
        }
        final design = SpecialDayThemeData.fromMap({
          ...entry,
          'id': id,
          'enabled': true,
          'startsAt': window.start,
          'endsAt': window.end,
          'colors': palette[id],
        });
        if (design.isActiveAt(now, device: device)) active.add(design);
      }
    }
    return active.length == 1 ? active.single : SpecialDayThemeData.none;
  }

  static DateTime? nextBoundary(Map<String, dynamic>? document, DateTime now) {
    final source = document?['themes'];
    if (source is! Map) return null;
    final localYear = now.toUtc().add(_kstOffset).year;
    final boundaries = <DateTime>[];
    for (final id in ids) {
      final raw = source[id];
      if (raw is! Map || raw['enabled'] != true) continue;
      final entry = raw.map((key, value) => MapEntry(key.toString(), value));
      for (final year in [localYear - 1, localYear, localYear + 1]) {
        final window = windowFor(id, year, entry);
        if (window == null) continue;
        if (window.start.isAfter(now)) boundaries.add(window.start);
        if (window.end.isAfter(now)) boundaries.add(window.end);
      }
    }
    if (boundaries.isEmpty) return null;
    boundaries.sort();
    return boundaries.first;
  }
}
