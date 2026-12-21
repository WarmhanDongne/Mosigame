// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
export 'package:game_kit/analytics/usage_telemetry.dart'
    show MosigameAnalyticsEvent;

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
  const AnalyticsConsentStore({
    this.now = _systemNow,
    this.accountScope = _firebaseAccountScope,
  });

  static const consentKey = 'analytics.consent';
  static const decidedAtKey = 'analytics.consentDecidedAt';

  final DateTime Function() now;
  final String Function() accountScope;

  static DateTime _systemNow() => DateTime.now().toUtc();

  static String _firebaseAccountScope() {
    try {
      return FirebaseBackend.auth.currentUser?.uid ?? 'signed_out';
    } catch (_) {
      // Firebase가 준비되지 않았다면 동의를 추측하지 않습니다.
      return 'signed_out';
    }
  }

  String get scope => accountScope();

  String? _suffix(String account) {
    if (account == 'signed_out') return null;
    return '.${sha256.convert(utf8.encode(account))}';
  }

  Future<AnalyticsConsent> read() async {
    final suffix = _suffix(scope);
    if (suffix == null) return AnalyticsConsent.unknown;
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString('$consentKey$suffix');
    final decidedAtMillis = preferences.getInt('$decidedAtKey$suffix');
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

  Future<void> write(AnalyticsConsent consent, {String? forScope}) async {
    final suffix = _suffix(forScope ?? scope);
    if (suffix == null) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('$consentKey$suffix', consent.name);
    await preferences.setInt(
      '$decidedAtKey$suffix',
      now().toUtc().millisecondsSinceEpoch,
    );
  }
}

/// 동의 여부와 Firebase 앱 선택을 한 곳에서 관리하는 익명 통계 추적기입니다.
/// UID, 방 코드, 닉네임, 카드·역할 같은 개인·게임 내용은 파라미터로 받지
/// 않습니다. 동의하지 않았거나 TEST/local 앱이 준비되지 않은 경우 no-op입니다.
class MosigameAnalytics {
  // FirebaseAnalytics는 테스트에서 교체할 수 있도록 nullable로 둡니다.
  MosigameAnalytics({
    FirebaseAnalytics? analytics,
    AnalyticsConsentStore? store,
    this.now = DateTime.now,
    this.useFirebase = true,
    this.sendForTest,
  }) : _analytics = analytics,
       _store = store ?? const AnalyticsConsentStore();

  static final instance = MosigameAnalytics();

  FirebaseAnalytics? _analytics;
  final AnalyticsConsentStore _store;
  AnalyticsConsent _consent = AnalyticsConsent.unknown;
  bool _initialized = false;
  bool _collectionReady = false, _launchRecorded = false;
  final DateTime Function() now;
  final bool useFirebase;
  final Future<void> Function(String, Map<String, Object>)? sendForTest;
  Future<void> _queue = Future.value();
  Future<void>? _initializing;
  final Set<String> _seen = {};
  String? _activeScope;
  StreamSubscription<dynamic>? _authSubscription;

  Future<void> _serial(Future<void> Function() action) {
    final next = _queue.then((_) => action()).catchError((Object _) {
      // Analytics is optional. SDK/storage failure must not block app startup.
      _collectionReady = false;
    });
    _queue = next;
    return next;
  }

  DateTime? _sessionStartedAt;

  AnalyticsConsent get consent => _consent;
  bool get enabled => _consent == AnalyticsConsent.granted;

  Future<void> initialize() => _initializing ??= _serial(() async {
    _activeScope = _store.scope;
    _consent = await _store.read();
    final preferences = await SharedPreferences.getInstance();
    _seen.addAll(preferences.getStringList('analytics.delivered.v1') ?? []);
    if (useFirebase && !FirebaseBackend.isLocal && _analytics == null) {
      _analytics = kIsWeb
          ? FirebaseAnalytics.instanceFor(app: FirebaseBackend.app)
          : FirebaseAnalytics.instance;
    }
    await _applyCollectionSetting();
    _initialized = true;
    if (enabled) await _beginSession();
    if (useFirebase) {
      _authSubscription ??= FirebaseBackend.auth.authStateChanges().listen((_) {
        final nextScope = _store.scope;
        if (nextScope == _activeScope) return;
        _activeScope = nextScope;
        _consent = AnalyticsConsent.unknown;
        _collectionReady = false;
        _sessionStartedAt = null;
        unawaited(
          _serial(() async {
            if (_activeScope != nextScope) return;
            _consent = await _store.read();
            await _applyCollectionSetting();
            if (enabled) await _beginSession();
          }),
        );
      });
    }
  });

  Future<void> setConsent(AnalyticsConsent value) {
    final scope = _store.scope;
    if (scope == 'signed_out') return Future.value();
    _activeScope = scope;
    // Stop new events immediately, even if an older SDK operation is in flight.
    _consent = value;
    if (value != AnalyticsConsent.granted) {
      _collectionReady = false;
      _sessionStartedAt = null;
    }
    return _serial(() async {
      if (_store.scope != scope) return;
      await _store.write(value, forScope: scope);
      // A later choice supersedes this one before collection is enabled.
      if (_consent != value) return;
      await _applyCollectionSetting();
      if (enabled) await _beginSession();
    });
  }

  Future<void> _beginSession() async {
    if (!_initialized || !_collectionReady || !enabled) return;
    if (!_launchRecorded) {
      _launchRecorded = true;
      await _send(MosigameAnalyticsEvent.appLaunch);
    }
    if (_sessionStartedAt != null) return;
    _sessionStartedAt = now();
    await _send(MosigameAnalyticsEvent.sessionStart);
  }

  Future<void> endSession() => _serial(() async {
    final started = _sessionStartedAt;
    if (started == null) return;
    _sessionStartedAt = null;
    await _send(
      MosigameAnalyticsEvent.sessionEnd,
      parameters: {'duration_seconds': now().difference(started).inSeconds},
    );
  });

  Future<void> resumeSession() => _serial(_beginSession);

  Future<void> log(
    MosigameAnalyticsEvent event, {
    Map<String, Object?> parameters = const {},
    String? onceKey,
  }) {
    // Events occurring without consent are dropped rather than buffered.
    if (!_initialized || !enabled || !_collectionReady) return Future.value();
    return _serial(
      () => _send(event, parameters: parameters, onceKey: onceKey),
    );
  }

  Future<void> _send(
    MosigameAnalyticsEvent event, {
    Map<String, Object?> parameters = const {},
    String? onceKey,
  }) async {
    if (!_initialized ||
        !enabled ||
        !_collectionReady ||
        (_analytics == null && sendForTest == null)) {
      return;
    }
    final key = onceKey == null
        ? null
        : sha256.convert(utf8.encode(onceKey)).toString();
    if (key != null && _seen.contains(key)) return;
    final sanitized = {
      ...sanitizeAnalyticsParameters(parameters),
      'telemetry_version': 'v1',
    };
    if (sendForTest != null) {
      await sendForTest!(event.name, sanitized);
    } else {
      await _analytics!.logEvent(name: event.name, parameters: sanitized);
    }
    if (key != null) {
      _seen.add(key);
      while (_seen.length > 512) {
        _seen.remove(_seen.first);
      }
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList('analytics.delivered.v1', _seen.toList());
    }
  }

  Future<void> _applyCollectionSetting() async {
    _collectionReady = false;
    final analytics = _analytics;
    if (analytics == null) {
      _collectionReady = sendForTest != null && enabled;
      return;
    }
    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setConsent(
      analyticsStorageConsentGranted: enabled,
      adStorageConsentGranted: false,
      adUserDataConsentGranted: false,
      adPersonalizationSignalsConsentGranted: false,
    );
    if (!enabled) {
      await analytics.resetAnalyticsData();
      return;
    }
    await analytics.setAnalyticsCollectionEnabled(true);
    _collectionReady = enabled;
  }
}

/// Names AND values are bounded: raw error strings and identifiers never pass.
Map<String, Object> sanitizeAnalyticsParameters(Map<String, Object?> values) {
  const choices = {
    'game_id': UsageTelemetry.games,
    'action': {'create', 'join', 'game_start'},
    'result': {'success', 'failure'},
    'source': {'qr', 'code', 'unknown', 'automatic', 'manual'},
    'device_role': {'phone', 'tablet'},
    'reason': {
      'natural',
      'manual',
      'insufficientPlayers',
      'interruptionVoteExpired',
      'not-found',
      'permission-denied',
      'unauthenticated',
      'unavailable',
      'deadline-exceeded',
      'resource-exhausted',
      'already-exists',
      'failed-precondition',
      'invalid-argument',
      'room_not_found',
      'room_full',
      'game_in_progress',
      'character_taken',
      'unknown',
    },
  };
  final result = <String, Object>{};
  for (final entry in values.entries) {
    final value = entry.value;
    if (choices.containsKey(entry.key)) {
      if (choices[entry.key]!.contains(value)) {
        result[entry.key] = value!;
      } else if (entry.key == 'reason' || entry.key == 'source') {
        result[entry.key] = 'unknown';
      }
    } else if (entry.key == 'duration_seconds' &&
        value is num &&
        value.isFinite &&
        value >= 0 &&
        value <= 86400) {
      result[entry.key] = value;
    } else if (entry.key == 'player_count' &&
        value is int &&
        value >= 1 &&
        value <= 12) {
      result[entry.key] = value;
    }
  }
  return result;
}

Future<void> initializeMosigameAnalytics() async {
  await MosigameAnalytics.instance.initialize();
  UsageTelemetry.sink = MosigameAnalytics.instance.log;
}
