import 'package:flutter/services.dart';
import 'package:project00/platform/theme/special_day_theme.dart';

/// Firestore 시즌 값과 OS 런처 아이콘을 연결합니다.
///
/// 아이콘 파일은 앱 빌드에 미리 포함되어 있어야 하며, 이 서비스는 등록된
/// 기본·크리스마스·새해 아이콘 중 하나만 선택합니다. 지원하지 않는 플랫폼이나
/// 구버전 설치에서는 호출을 조용히 무시해 로비 진입을 막지 않습니다.
abstract final class SeasonalAppIconService {
  static const _channel = MethodChannel('mosigame/app_icon');
  static String? _lastApplied;

  static Future<void> apply(SpecialDayThemeData theme) async {
    final icon = switch (theme.id) {
      'christmas' when theme.enabled => 'christmas',
      'new-year' when theme.enabled => 'new-year',
      _ => 'default',
    };
    if (_lastApplied == icon) return;
    try {
      await _channel.invokeMethod<void>('setIcon', icon);
      _lastApplied = icon;
    } on MissingPluginException {
      // Preview·웹·구버전 네이티브 셸에서는 런처 아이콘을 바꾸지 않습니다.
    } on PlatformException {
      // 아이콘 전환 실패가 앱 시작이나 로비 테마 적용을 막지 않게 합니다.
    }
  }

  static void resetForTest() => _lastApplied = null;
}
