import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// One Firebase app for platform and game code. Local credentials/caches live in
/// a named demo app; server mode retains the existing default app.
abstract final class FirebaseBackend {
  // 서버를 적지 않은 개발 실행은 TEST Firebase에 연결합니다. 출시용(release) 빌드는
  // 서버를 꼭 적어야 합니다. Android(build.gradle.kts)와 iOS
  // (tool/select_ios_firebase_config.sh)도 같은 기본값과 규칙을 씁니다.
  static const mode = String.fromEnvironment(
    'MOSIGAME_BACKEND',
    defaultValue: 'test',
  );

  /// 서버 응답을 기다리는 기본 한도입니다. 넘으면 실패로 보고 다시 시도하게 합니다.
  static const requestTimeout = Duration(seconds: 8);

  /// 빌드할 때 서버를 직접 적었는지입니다.
  static const isExplicit = bool.hasEnvironment('MOSIGAME_BACKEND');
  static const isLocal = mode == 'local';
  static const isTest = mode == 'test';
  static const projectId = 'demo-mosigame-e13';
  static const appName = 'mosigame-local';
  static const _testAppName = 'mosigame-test';
  static const functionsRegion = 'asia-northeast3';

  /// 게임 묶음 함수는 Realtime Database와 같은 싱가포르에 있습니다.
  static const gameFunctionsRegion = 'asia-southeast1';
  static const configuredHost = String.fromEnvironment(
    'MOSIGAME_EMULATOR_HOST',
  );

  static String get host => configuredHost.isNotEmpty
      ? configuredHost
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';

  /// Reject a typo, a local release/profile build, or a release build that never
  /// named its backend before initializing any SDK.
  static void validate({
    String backend = mode,
    bool explicit = isExplicit,
    bool debug = kDebugMode,
    bool release = kReleaseMode,
    String emulatorHost = configuredHost,
  }) {
    if (backend != 'server' && backend != 'test' && backend != 'local') {
      throw ArgumentError('MOSIGAME_BACKEND must be server, test or local.');
    }
    if (backend == 'local' && !debug) {
      throw StateError('The local Firebase backend requires a debug build.');
    }
    if (release && !explicit) {
      throw StateError(
        'A release build must set --dart-define=MOSIGAME_BACKEND=server or test.',
      );
    }
    if (emulatorHost.isNotEmpty &&
        !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9.\-]*$').hasMatch(emulatorHost)) {
      throw ArgumentError(
        'MOSIGAME_EMULATOR_HOST must be a host, without a port or scheme.',
      );
    }
  }

  static FirebaseApp get app => isLocal
      ? Firebase.app(appName)
      : isTest
      ? Firebase.app(_testAppName)
      : Firebase.app();

  /// Firebase Messaging currently uses the default app only. Allow callers to
  /// use it only when that default app belongs to the selected backend.
  static bool get defaultAppMatchesSelectedBackend {
    try {
      return Firebase.app().options.projectId == app.options.projectId;
    } on FirebaseException {
      return false;
    }
  }

  static FirebaseAuth get auth => isLocal || isTest
      ? FirebaseAuth.instanceFor(app: app)
      : FirebaseAuth.instance;
  static FirebaseFirestore get firestore => isLocal || isTest
      ? FirebaseFirestore.instanceFor(app: app)
      : FirebaseFirestore.instance;
  static FirebaseDatabase get database => FirebaseDatabase.instanceFor(
    app: app,
    databaseURL: app.options.databaseURL,
  );
  static FirebaseFunctions get functions =>
      FirebaseFunctions.instanceFor(app: app, region: functionsRegion);
  static FirebaseFunctions get gameFunctions =>
      FirebaseFunctions.instanceFor(app: app, region: gameFunctionsRegion);
}
