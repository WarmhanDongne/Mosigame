import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// One Firebase app for platform and game code. Local credentials/caches live in
/// a named demo app; server mode retains the existing default app.
abstract final class FirebaseBackend {
  // develop의 기본 실행과 스토어 후보는 운영 Firebase를 사용합니다.
  // TEST 검증은 MOSIGAME_BACKEND=test를 명시합니다.
  static const mode = String.fromEnvironment(
    'MOSIGAME_BACKEND',
    defaultValue: 'server',
  );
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

  /// Reject a typo or a local release/profile build before initializing any SDK.
  static void validate({
    String backend = mode,
    bool debug = kDebugMode,
    String emulatorHost = configuredHost,
  }) {
    if (backend != 'server' && backend != 'test' && backend != 'local') {
      throw ArgumentError('MOSIGAME_BACKEND must be server, test or local.');
    }
    if (backend == 'local' && !debug) {
      throw StateError('The local Firebase backend requires a debug build.');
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
