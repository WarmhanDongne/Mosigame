// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Firebase Analytics에 대한 선택 동의 상태입니다.
enum AnalyticsConsent { unknown, denied, granted }

/// 수집 안내를 다시 확인하는 주기입니다. 사용자가 요청한 보관 기간과
/// 같은 14개월을 사용해, 오래된 선택은 다음 실행 때 다시 확인합니다.
const analyticsConsentRetention = Duration(days: 425);

class AnalyticsConsentStore {
  const AnalyticsConsentStore({this.now = _systemNow});

  static const consentKey = 'analytics.consent';
  static const decidedAtKey = 'analytics.consentDecidedAt';

  final DateTime Function() now;

  static DateTime _systemNow() => DateTime.now().toUtc();

  Future<AnalyticsConsent> read() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(consentKey);
    final decidedAtMillis = preferences.getInt(decidedAtKey);
    if (raw == null || decidedAtMillis == null) return AnalyticsConsent.unknown;
    final decidedAt = DateTime.fromMillisecondsSinceEpoch(
      decidedAtMillis,
      isUtc: true,
    );
    if (now().toUtc().difference(decidedAt) >= analyticsConsentRetention) {
      return AnalyticsConsent.unknown;
    }
    return switch (raw) {
      'granted' => AnalyticsConsent.granted,
      'denied' => AnalyticsConsent.denied,
      _ => AnalyticsConsent.unknown,
    };
  }

  Future<void> write(AnalyticsConsent consent) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(consentKey, consent.name);
    await preferences.setInt(
      decidedAtKey,
      now().toUtc().millisecondsSinceEpoch,
    );
  }
}

enum MosigameAnalyticsEvent {
  appLaunch('app_launch'),
  sessionStart('session_start_custom'),
  sessionEnd('session_end_custom'),
  roomCreate('room_create'),
  roomJoin('room_join'),
  roomActionFailure('room_action_failure'),
  gameStart('game_start'),
  gameFinish('game_finish'),
  gameAbandon('game_abandon'),
  gameReplay('game_replay'),
  tutorialStart('tutorial_start'),
  tutorialComplete('tutorial_complete'),
  tutorialSkip('tutorial_skip'),
  rulebookOpen('rulebook_open');

  const MosigameAnalyticsEvent(this.name);
  final String name;
}

/// 동의 여부와 Firebase 앱 선택을 한 곳에서 관리하는 익명 통계 추적기입니다.
/// UID, 방 코드, 닉네임, 카드·역할 같은 개인·게임 내용은 파라미터로 받지
/// 않습니다. 동의하지 않았거나 TEST/local 앱이 준비되지 않은 경우 no-op입니다.
class MosigameAnalytics {
  // FirebaseAnalytics는 테스트에서 교체할 수 있도록 nullable로 둡니다.
  MosigameAnalytics({
    FirebaseAnalytics? analytics,
    AnalyticsConsentStore? store,
  }) : _analytics = analytics,
       _store = store ?? const AnalyticsConsentStore();

  static final instance = MosigameAnalytics();

  FirebaseAnalytics? _analytics;
  final AnalyticsConsentStore _store;
  AnalyticsConsent _consent = AnalyticsConsent.unknown;
  bool _initialized = false;
  DateTime? _sessionStartedAt;

  AnalyticsConsent get consent => _consent;
  bool get enabled => _consent == AnalyticsConsent.granted;

  Future<void> initialize() async {
    _consent = await _store.read();
    if (!FirebaseBackend.isLocal && _analytics == null) {
      // FlutterFire Analytics는 네이티브에서 기본 앱만 지원합니다. TEST
      // 빌드도 네이티브 기본 앱이 TEST google-services/Plist를 가리키므로
      // named FirebaseApp을 넘기면 안 됩니다. 웹만 named app을 허용합니다.
      _analytics = kIsWeb
          ? FirebaseAnalytics.instanceFor(app: FirebaseBackend.app)
          : FirebaseAnalytics.instance;
    }
    await _applyCollectionSetting();
    _initialized = true;
    if (enabled) {
      await log(MosigameAnalyticsEvent.appLaunch);
      _sessionStartedAt = DateTime.now();
      await log(MosigameAnalyticsEvent.sessionStart);
    }
  }

  Future<void> setConsent(AnalyticsConsent value) async {
    _consent = value;
    await _store.write(value);
    await _applyCollectionSetting();
    if (value == AnalyticsConsent.granted) {
      await log(MosigameAnalyticsEvent.appLaunch);
      _sessionStartedAt = DateTime.now();
      await log(MosigameAnalyticsEvent.sessionStart);
    }
  }

  Future<void> endSession() async {
    final started = _sessionStartedAt;
    if (started == null) return;
    _sessionStartedAt = null;
    await log(
      MosigameAnalyticsEvent.sessionEnd,
      parameters: {
        'duration_seconds': DateTime.now().difference(started).inSeconds,
      },
    );
  }

  Future<void> resumeSession() async {
    if (!enabled || _sessionStartedAt != null) return;
    _sessionStartedAt = DateTime.now();
    await log(MosigameAnalyticsEvent.sessionStart);
  }

  Future<void> log(
    MosigameAnalyticsEvent event, {
    Map<String, Object?> parameters = const {},
  }) async {
    if (!_initialized || !enabled || _analytics == null) return;
    final sanitized = <String, Object>{};
    for (final entry in parameters.entries) {
      final value = entry.value;
      if (value is String || value is int || value is double || value is bool) {
        sanitized[entry.key] = value as Object;
      }
    }
    await _analytics!.logEvent(name: event.name, parameters: sanitized);
  }

  Future<void> _applyCollectionSetting() async {
    final analytics = _analytics;
    if (analytics == null) return;
    await analytics.setAnalyticsCollectionEnabled(enabled);
  }
}

/// 테스트와 앱 시작에서 Analytics를 초기화합니다.
Future<void> initializeMosigameAnalytics() =>
    MosigameAnalytics.instance.initialize();
