import 'package:flutter/foundation.dart';

/// Firestore에서 내려오는 특별일 테마 설정입니다.
///
/// 기본값은 비활성 테마이므로 설정 문서가 없거나 잘못된 경우 기존 UI가
/// 그대로 유지됩니다. 색상만 바꾸는 날은 [rendererId]를 `palette`로 두고,
/// 화면 구성이 크게 달라지는 날은 별도 렌더러 키를 예약해서 확장합니다.
@immutable
class SpecialDayThemeData {
  const SpecialDayThemeData({
    this.id = '',
    this.enabled = false,
    this.startsAt,
    this.endsAt,
    this.rendererId = 'palette',
    this.targetDevices = const <String>{},
    this.primary,
    this.primarySoft,
    this.canvas,
    this.surface,
    this.surfaceMuted,
    this.border,
    this.text,
    this.textMuted,
    this.success,
    this.successSoft,
    this.warning,
    this.warningSoft,
    this.danger,
    this.dangerSoft,
    this.decorationImageUrl,
    this.decorationOpacity = 0.0,
  });

  const SpecialDayThemeData.inactive() : this();

  final String id;
  final bool enabled;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String rendererId;
  final Set<String> targetDevices;

  final int? primary;
  final int? primarySoft;
  final int? canvas;
  final int? surface;
  final int? surfaceMuted;
  final int? border;
  final int? text;
  final int? textMuted;
  final int? success;
  final int? successSoft;
  final int? warning;
  final int? warningSoft;
  final int? danger;
  final int? dangerSoft;

  /// 구형 단일 테마 문서에서만 사용하는 선택적 원격 장식 이미지입니다.
  /// 현재 세 행사 디자인은 앱에 포함된 ZIP 원본 자산을 사용합니다.
  final String? decorationImageUrl;
  final double decorationOpacity;

  static const SpecialDayThemeData none = SpecialDayThemeData.inactive();

  bool get hasPaletteOverrides => <int?>[
    primary,
    primarySoft,
    canvas,
    surface,
    surfaceMuted,
    border,
    text,
    textMuted,
    success,
    successSoft,
    warning,
    warningSoft,
    danger,
    dangerSoft,
  ].any((value) => value != null);

  bool get hasDecoration =>
      decorationImageUrl != null &&
      decorationImageUrl!.isNotEmpty &&
      decorationOpacity > 0;

  /// [now] 시점과 기기 대상에 적용되는 설정인지 판정합니다.
  bool isActiveAt(DateTime now, {String? device}) {
    if (!enabled) return false;
    if (startsAt != null && now.isBefore(startsAt!)) return false;
    if (endsAt != null && !now.isBefore(endsAt!)) return false;
    if (device != null &&
        targetDevices.isNotEmpty &&
        !targetDevices.contains(device)) {
      return false;
    }
    return true;
  }

  /// 기간 밖 설정은 일반 테마로 되돌립니다.
  SpecialDayThemeData activeAt(DateTime now, {String? device}) =>
      isActiveAt(now, device: device) ? this : none;

  factory SpecialDayThemeData.fromMap(Map<String, dynamic>? data) {
    if (data == null) return none;
    final colors = _map(data['colors']);
    final decoration = _map(data['decoration']);
    return SpecialDayThemeData(
      id: _string(data['id']) ?? '',
      enabled: data['enabled'] == true,
      startsAt: _date(data['startsAt'] ?? data['startAt']),
      endsAt: _date(data['endsAt'] ?? data['endAt']),
      rendererId: _string(data['rendererId'] ?? data['renderer']) ?? 'palette',
      targetDevices: _devices(data['targetDevices'] ?? data['devices']),
      primary: _color(colors['primary'] ?? data['primary']),
      primarySoft: _color(colors['primarySoft']),
      canvas: _color(colors['canvas'] ?? colors['background']),
      surface: _color(colors['surface']),
      surfaceMuted: _color(colors['surfaceMuted']),
      border: _color(colors['border']),
      text: _color(colors['text'] ?? colors['foreground']),
      textMuted: _color(colors['textMuted']),
      success: _color(colors['success']),
      successSoft: _color(colors['successSoft']),
      warning: _color(colors['warning']),
      warningSoft: _color(colors['warningSoft']),
      danger: _color(colors['danger']),
      dangerSoft: _color(colors['dangerSoft']),
      decorationImageUrl: _string(
        decoration['imageUrl'] ??
            decoration['assetUrl'] ??
            data['decorationImageUrl'],
      ),
      decorationOpacity: _decorationOpacity(data, decoration),
    );
  }

  SpecialDayThemeData copyWith({
    String? id,
    bool? enabled,
    DateTime? startsAt,
    DateTime? endsAt,
    String? rendererId,
    Set<String>? targetDevices,
    int? primary,
    int? primarySoft,
    int? canvas,
    int? surface,
    int? surfaceMuted,
    int? border,
    int? text,
    int? textMuted,
    int? success,
    int? successSoft,
    int? warning,
    int? warningSoft,
    int? danger,
    int? dangerSoft,
    String? decorationImageUrl,
    double? decorationOpacity,
  }) => SpecialDayThemeData(
    id: id ?? this.id,
    enabled: enabled ?? this.enabled,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    rendererId: rendererId ?? this.rendererId,
    targetDevices: targetDevices ?? this.targetDevices,
    primary: primary ?? this.primary,
    primarySoft: primarySoft ?? this.primarySoft,
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceMuted: surfaceMuted ?? this.surfaceMuted,
    border: border ?? this.border,
    text: text ?? this.text,
    textMuted: textMuted ?? this.textMuted,
    success: success ?? this.success,
    successSoft: successSoft ?? this.successSoft,
    warning: warning ?? this.warning,
    warningSoft: warningSoft ?? this.warningSoft,
    danger: danger ?? this.danger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
    decorationImageUrl: decorationImageUrl ?? this.decorationImageUrl,
    decorationOpacity: decorationOpacity ?? this.decorationOpacity,
  );

  @override
  bool operator ==(Object other) =>
      other is SpecialDayThemeData &&
      other.id == id &&
      other.enabled == enabled &&
      other.startsAt == startsAt &&
      other.endsAt == endsAt &&
      other.rendererId == rendererId &&
      setEquals(other.targetDevices, targetDevices) &&
      other.primary == primary &&
      other.primarySoft == primarySoft &&
      other.canvas == canvas &&
      other.surface == surface &&
      other.surfaceMuted == surfaceMuted &&
      other.border == border &&
      other.text == text &&
      other.textMuted == textMuted &&
      other.success == success &&
      other.successSoft == successSoft &&
      other.warning == warning &&
      other.warningSoft == warningSoft &&
      other.danger == danger &&
      other.dangerSoft == dangerSoft &&
      other.decorationImageUrl == decorationImageUrl &&
      other.decorationOpacity == decorationOpacity;

  @override
  int get hashCode => Object.hashAll([
    id,
    enabled,
    startsAt,
    endsAt,
    rendererId,
    Object.hashAllUnordered(targetDevices),
    primary,
    primarySoft,
    canvas,
    surface,
    surfaceMuted,
    border,
    text,
    textMuted,
    success,
    successSoft,
    warning,
    warningSoft,
    danger,
    dangerSoft,
    decorationImageUrl,
    decorationOpacity,
  ]);
}

Map<String, dynamic> _map(Object? value) => value is Map
    ? value.map((key, value) => MapEntry(key.toString(), value))
    : const <String, dynamic>{};

String? _string(Object? value) {
  final result = value?.toString().trim();
  return result == null || result.isEmpty ? null : result;
}

Set<String> _devices(Object? value) {
  if (value is! Iterable) return const <String>{};
  return value
      .map((item) => item.toString().trim().toLowerCase())
      .where((item) => item.isNotEmpty)
      .toSet();
}

DateTime? _date(Object? value) {
  if (value is DateTime) return value.toUtc();
  // Firestore Timestamp를 직접 import하지 않아도 fromDate()가 있는 값은
  // toDate()를 통해 안전하게 읽습니다.
  if (value != null) {
    try {
      final dynamic date = (value as dynamic).toDate();
      if (date is DateTime) return date.toUtc();
    } catch (_) {
      // 문자열·숫자 형식으로 계속 시도합니다.
    }
  }
  if (value is String) return DateTime.tryParse(value)?.toUtc();
  if (value is num) {
    final milliseconds = value > 100000000000
        ? value.toInt()
        : (value * 1000).toInt();
    return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
  }
  return null;
}

int? _color(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is! String) return null;
  var hex = value.trim().replaceFirst('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  return int.tryParse(hex, radix: 16);
}

double _opacity(Object? value) {
  if (value is num) return value.toDouble().clamp(0, 1);
  return 0;
}

double _decorationOpacity(
  Map<String, dynamic> data,
  Map<String, dynamic> decoration,
) {
  final value = decoration['opacity'] ?? data['decorationOpacity'];
  if (value == null &&
      _string(
            decoration['imageUrl'] ??
                decoration['assetUrl'] ??
                data['decorationImageUrl'],
          ) !=
          null) {
    return 0.16;
  }
  return _opacity(value);
}
