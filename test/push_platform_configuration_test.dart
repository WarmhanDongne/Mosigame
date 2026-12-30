import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('서버를 적지 않으면 Dart·Android·iOS 모두 TEST에 연결한다', () {
    final backend = File(
      'packages/game_kit/lib/firebase/firebase_backend.dart',
    ).readAsStringSync();
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final iosSelector = File(
      'tool/select_ios_firebase_config.sh',
    ).readAsStringSync();

    expect(backend, contains("defaultValue: 'test'"));
    expect(gradle, contains('?: "test"'));
    expect(iosSelector, contains('backend="test"'));
  });

  test('develop 이메일 링크는 운영 도메인에서 앱을 연다', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final entitlements = File(
      'ios/Runner/Runner.entitlements',
    ).readAsStringSync();
    final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();

    expect(
      manifest,
      contains('android:host="project0000-ec01e.firebaseapp.com"'),
    );
    expect(manifest, isNot(contains('ban-pick-simulator.firebaseapp.com')));
    expect(
      entitlements,
      contains('applinks:project0000-ec01e.firebaseapp.com'),
    );
    expect(entitlements, isNot(contains('applinks:ban-pick-simulator')));
    expect(infoPlist, contains('app-1-93097008048-ios-7cc378f1a02877ffd49475'));
  });

  test('iOS 푸시는 APNs entitlement와 background modes를 함께 유지한다', () {
    final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
    final entitlements = File(
      'ios/Runner/Runner.entitlements',
    ).readAsStringSync();
    final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final xcodeProject = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();

    final backgroundModes = _plistArray(infoPlist, 'UIBackgroundModes');
    expect(backgroundModes, contains('<string>fetch</string>'));
    expect(backgroundModes, contains('<string>remote-notification</string>'));
    expect(entitlements, contains('<key>aps-environment</key>'));
    expect(entitlements, contains('<string>\$(PUSH_APS_ENVIRONMENT)</string>'));
    expect(xcodeProject, contains('PUSH_APS_ENVIRONMENT = development;'));
    expect(xcodeProject, contains('PUSH_APS_ENVIRONMENT = production;'));
    expect(
      appDelegate,
      contains(
        'FLTFirebaseMessagingPlugin.configureNotificationCenterDelegate()',
      ),
    );
  });

  test('iOS 산출물은 Dart backend와 같은 Firebase plist를 선택한다', () {
    final selector = File(
      'tool/select_ios_firebase_config.sh',
    ).readAsStringSync();
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final testPlist = File(
      'ios/Firebase/GoogleService-Info-test.plist',
    ).readAsStringSync();
    final serverPlist = File(
      'ios/Firebase/GoogleService-Info-server.plist',
    ).readAsStringSync();

    expect(selector, contains('MOSIGAME_BACKEND='));
    expect(selector, contains('backend="test"'));
    expect(selector, contains('Release*)'));
    expect(selector, contains(r'GoogleService-Info-${config_name}.plist'));
    expect(project, contains('Select Firebase Configuration'));
    expect(project, contains('select_ios_firebase_config.sh'));
    expect(testPlist, contains('<string>ban-pick-simulator</string>'));
    expect(serverPlist, contains('<string>project0000-ec01e</string>'));
    expect(testPlist, contains('1:127477049099:ios:'));
    expect(serverPlist, contains('1:93097008048:ios:'));
  });

  test('iOS 구글 로그인 URL 스킴은 운영·TEST 클라이언트를 모두 받는다', () {
    // 선택 스크립트는 GoogleService-Info.plist만 바꾸고 Info.plist는 하나라,
    // 어느 backend로 빌드해도 구글 로그인 결과가 앱으로 돌아오려면
    // 두 REVERSED_CLIENT_ID가 모두 등록돼 있어야 합니다.
    final schemes = _plistArray(
      File('ios/Runner/Info.plist').readAsStringSync(),
      'CFBundleURLSchemes',
    );
    for (final backend in ['server', 'test']) {
      final reversedClientId = _plistString(
        File(
          'ios/Firebase/GoogleService-Info-$backend.plist',
        ).readAsStringSync(),
        'REVERSED_CLIENT_ID',
      );
      expect(
        schemes,
        contains('<string>$reversedClientId</string>'),
        reason: '$backend 구글 로그인 URL 스킴이 Info.plist에 없습니다.',
      );
    }
  });

  test('Android background FCM resources follow the Dart backend', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final testConfig =
        jsonDecode(
              File(
                'android/app/firebase/test/google-services.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final serverConfig =
        jsonDecode(
              File(
                'android/app/firebase/server/google-services.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final testProject = testConfig['project_info'] as Map<String, dynamic>;
    final serverProject = serverConfig['project_info'] as Map<String, dynamic>;

    expect(gradle, contains('project.findProperty("dart-defines")'));
    expect(gradle, contains('MOSIGAME_BACKEND='));
    expect(gradle, contains('explicitMosigameBackend() ?: "test"'));
    expect(gradle, contains(':preReleaseBuild'));
    expect(gradle, contains('firebase/test/google-services.json'));
    expect(gradle, contains('firebase/server/google-services.json'));
    expect(gradle, contains('GoogleServicesTask'));
    expect(gradle, contains('googleServicesJsonFiles.set'));
    expect(gradle, contains('id("com.google.gms.google-services")'));
    expect(testProject['project_id'], 'ban-pick-simulator');
    expect(serverProject['project_id'], 'project0000-ec01e');
  });

  test('푸시 클라이언트는 선택된 Firebase와 기본 Messaging 앱 일치를 확인한다', () {
    final host = File(
      'lib/platform/notifications/push_notification_host.dart',
    ).readAsStringSync();
    final backend = File(
      'packages/game_kit/lib/firebase/firebase_backend.dart',
    ).readAsStringSync();

    expect(host, contains('FirebaseBackend.defaultAppMatchesSelectedBackend'));
    expect(backend, contains('defaultAppMatchesSelectedBackend'));
    expect(
      backend,
      contains("Firebase.app().options.projectId == app.options.projectId"),
    );
  });

  test('iOS 푸시는 앱이 열린 중에는 배너와 소리를 숨긴다', () {
    final host = File(
      'lib/platform/notifications/push_notification_host.dart',
    ).readAsStringSync();

    expect(host, contains('setForegroundNotificationPresentationOptions('));
    expect(host, contains('alert: false'));
    expect(host, contains('sound: false'));
    expect(host, contains('badge: false'));
    expect(host, isNot(contains('alert: true')));
    expect(host, isNot(contains('sound: true')));
  });

  test('백그라운드·종료 상태의 게임 푸시 payload는 그대로 유지한다', () {
    final gamePush = File(
      'functions/src/notifications/game-push.ts',
    ).readAsStringSync();

    expect(gamePush, contains('notification: notificationText(kind'));
    expect(gamePush, contains('apns: {payload: {aps: {sound: "default"}}}'));
    expect(gamePush, contains('android: {priority: "high"}'));
  });
}

String _plistString(String plist, String key) {
  final match = RegExp(
    '<key>$key</key>\\s*<string>([^<]+)</string>',
  ).firstMatch(plist);
  expect(match, isNotNull, reason: '$key 값이 없습니다.');
  return match!.group(1)!;
}

String _plistArray(String plist, String key) {
  final keyIndex = plist.indexOf('<key>$key</key>');
  expect(keyIndex, greaterThanOrEqualTo(0), reason: '$key 키가 없습니다.');
  final arrayStart = plist.indexOf('<array>', keyIndex);
  final arrayEnd = plist.indexOf('</array>', arrayStart);
  expect(arrayStart, greaterThan(keyIndex), reason: '$key 배열 시작이 없습니다.');
  expect(arrayEnd, greaterThan(arrayStart), reason: '$key 배열 끝이 없습니다.');
  return plist.substring(arrayStart, arrayEnd);
}
