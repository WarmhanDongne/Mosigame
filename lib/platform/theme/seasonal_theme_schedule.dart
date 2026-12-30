import 'special_day_theme.dart';

/// Firestore appConfig/seasonalThemes에 저장하는 행사 일정입니다.
/// 날짜는 한국시간의 달력 날짜이며 끝 날짜도 화면에 표시되는 마지막 날입니다.
abstract final class SeasonalThemeSchedule {
  static const ids = <String>[
    'christmas',
    'halloween',
    'new-year',
    'seollal',
    'chuseok',
    'spring',
  ];
  static const _kstOffset = Duration(hours: 9);

  // 행사마다 다른 색은 키 컬러(LobbySeason)와 배경뿐이고 나머지는 같습니다.
  static final palette = <String, Map<String, String>>{
    'christmas': _colors('#1B7A4B', '#0A1338'),
    'halloween': _colors('#BF4E08', '#1A0B2E', warning: '#FFD36B'),
    'new-year': _colors('#27357F', '#0B0F2E', warning: '#F2D675'),
    'seollal': _colors('#B5342B', '#FFFFFF'),
    'chuseok': _colors('#8F5D00', '#FFFFFF'),
    'spring': _colors('#C93A6E', '#FFFFFF'),
  };

  static Map<String, String> _colors(
    String primary,
    String canvas, {
    String warning = '#F6D45E',
  }) => {
    'primary': primary,
    'canvas': canvas,
    'surface': '#FFFFFF',
    'surfaceMuted': '#F7F4EC',
    'border': '#111111',
    'text': '#0E0A3D',
    'textMuted': '#55527A',
    'success': '#A6D75A',
    'warning': warning,
  };

  /// 음력 명절의 양력 날짜(한국)입니다. `functions/src/operations/seasonal-themes.ts`와
  /// 같은 표입니다. 표에 없는 해에는 저절로 켜지지 않습니다.
  static const _lunar = <String, Map<int, (int, int)>>{
    'seollal': {
      2026: (2, 17),
      2027: (2, 7),
      2028: (1, 27),
      2029: (2, 13),
      2030: (2, 3),
      2031: (1, 23),
      2032: (2, 11),
      2033: (1, 31),
      2034: (2, 19),
      2035: (2, 8),
    },
    'chuseok': {
      2026: (9, 25),
      2027: (9, 15),
      2028: (10, 3),
      2029: (9, 22),
      2030: (9, 12),
      2031: (10, 1),
      2032: (9, 19),
      2033: (9, 8),
      2034: (9, 27),
      2035: (9, 16),
    },
  };

  /// 그 해 행사의 가운데 날입니다.
  static DateTime? _center(String id, int year) {
    final day = switch (id) {
      'christmas' => (12, 25),
      'halloween' => (10, 31),
      'new-year' => (1, 1),
      'spring' => (4, 5),
      _ => _lunar[id]?[year],
    };
    return day == null ? null : DateTime.utc(year, day.$1, day.$2);
  }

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
    final center = _center(id, year);
    if (center == null) throw ArgumentError.value(id, 'id');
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
    return _center(id, year) == null ? null : defaultWindow(id, year);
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
