import 'package:firebase_auth/firebase_auth.dart';
import 'package:game_kit/firebase/firebase_backend.dart';

class EmailLinkConfig {
  const EmailLinkConfig({
    required this.continueUrl,
    required this.androidPackageName,
    required this.iOSBundleId,
    this.linkDomain,
  });

  factory EmailLinkConfig.fromEnvironment() {
    const linkDomain = String.fromEnvironment('EMAIL_LINK_DOMAIN');
    const continueUrl = String.fromEnvironment('EMAIL_LINK_CONTINUE_URL');
    return EmailLinkConfig(
      // 링크 주소는 앱이 연결한 Firebase 프로젝트를 따라갑니다. 운영 앱이
      // TEST 주소로 메일을 보내면 링크가 앱으로 돌아오지 않습니다.
      continueUrl: continueUrl != ''
          ? continueUrl
          : defaultContinueUrl(isTestBackend: FirebaseBackend.isTest),
      androidPackageName: const String.fromEnvironment(
        'ANDROID_APPLICATION_ID',
        defaultValue: 'com.warmhandongne.msg',
      ),
      // 양 플랫폼 모두 정식 식별자입니다(2026-08). Android applicationId와
      // iOS 번들 ID가 같아야 이메일 링크가 두 플랫폼에서 같은 앱을 엽니다.
      iOSBundleId: const String.fromEnvironment(
        'IOS_BUNDLE_ID',
        defaultValue: 'com.warmhandongne.msg',
      ),
      linkDomain: linkDomain == '' ? null : linkDomain,
    );
  }

  /// 백엔드별 기본 이메일 링크 주소입니다.
  static String defaultContinueUrl({required bool isTestBackend}) =>
      isTestBackend
      ? 'https://ban-pick-simulator.firebaseapp.com/auth/email-link'
      : 'https://project0000-ec01e.firebaseapp.com/auth/email-link';

  final String continueUrl;
  final String androidPackageName;
  final String iOSBundleId;
  final String? linkDomain;

  ActionCodeSettings toActionCodeSettings() => ActionCodeSettings(
    url: continueUrl,
    handleCodeInApp: true,
    androidPackageName: androidPackageName,
    androidInstallApp: true,
    iOSBundleId: iOSBundleId,
    linkDomain: linkDomain,
  );
}
