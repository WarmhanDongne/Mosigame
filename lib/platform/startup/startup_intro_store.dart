// [startup_intro_store.dart] 는 시작 모션을 본 적이 있는지 기기에 적어 두는 파일이다.
//
// - [Platform] : 앱 시작
// - [Startup] : 첫 실행은 전체, 그다음부터는 짧은 시작 모션을 고름
//
// 즉, 앱을 열 때마다 긴 모션을 기다리지 않게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================

/// 시작 모션을 본 기록입니다.
abstract final class StartupIntroStore {
  static const _seenKey = 'startup_intro_seen';

  /// 읽기가 늦으면 기다리지 않고 짧은 모션으로 시작합니다.
  static const _readLimit = Duration(milliseconds: 300);

  /// 본 적이 있으면 true입니다. 처음이면 기록을 남기고 false를 줍니다.
  static Future<bool> readAndMark() async {
    try {
      return await _readAndMark().timeout(_readLimit);
    } catch (error) {
      debugPrint('시작 모션 기록을 읽지 못했습니다: $error');
      return true;
    }
  }

  static Future<bool> _readAndMark() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(_seenKey) ?? false) return true;
    await preferences.setBool(_seenKey, true);
    return false;
  }
}
