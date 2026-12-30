import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/diagnostics/dev_error_log.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/models/apple_sign_in_error_message.dart';
import 'package:project00/platform/auth/providers/auth_provider.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../support/firebase_test_bootstrap.dart';

class _AuthService extends Fake implements FirebaseAuthService {}

/// 애플 로그인 창이 [error]로 끝났을 때 화면에 보일 문구를 돌려줍니다.
Future<String?> _signIn(WidgetTester tester, Object error) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  // ignore: invalid_use_of_visible_for_testing_member
  final channel = SignInWithApple.channel;
  messenger.setMockMethodCallHandler(channel, (_) async => throw error);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  final provider = AuthProvider(authService: _AuthService());
  addTearDown(provider.dispose);
  expect(await provider.signInWithApple(), isNull);
  expect(provider.isLoading, isFalse);
  return provider.errorMessage;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  // 운영 기본 모드에서는 오류 기록이 Crashlytics를 찾으므로 Firebase가 필요합니다.
  setUpAll(initializeFirebaseAppsForTest);
  setUp(DevErrorLog.instance.clear);

  testWidgets('애플 로그인 실패는 내부 오류 대신 안내 문구를 보이고 기록한다', (tester) async {
    const internal = 'The operation couldn’t be completed. AuthError 1004';
    for (final (code, shown) in [
      ('authorization-error/failed', '(failed)'),
      ('authorization-error/unknown', '(unknown)'),
      ('credentials-error', '(credentialsError)'),
      ('something-new', '(unknownError)'),
    ]) {
      DevErrorLog.instance.clear();
      final message = await _signIn(
        tester,
        PlatformException(code: code, message: internal),
      );
      expect(message, startsWith('애플 로그인을 완료하지 못했습니다.'));
      expect(message, endsWith(shown));
      expect(message, isNot(contains(internal)));
      expect(DevErrorLog.instance.entries.single.context, contains(shown));
    }
  });

  testWidgets('사용자가 직접 취소하면 문구도 기록도 남기지 않는다', (tester) async {
    final message = await _signIn(
      tester,
      PlatformException(code: 'authorization-error/canceled'),
    );
    expect(message, isNull);
    expect(DevErrorLog.instance.entries, isEmpty);
  });

  test('Firebase 오류도 영어 원문 대신 안내 문구로 바꾼다', () {
    String shown(String code) => AppleSignInErrorMessage.fromFirebase(
      FirebaseAuthException(code: code, message: 'internal').code,
    );
    expect(shown('network-request-failed'), contains('네트워크'));
    expect(
      shown('invalid-credential'),
      '${AppleSignInErrorMessage.generic} (invalid-credential)',
    );
  });

  test('현재 언어를 따른다', () {
    final original = GameLocale.current;
    addTearDown(() => GameLocale.current = original);
    GameLocale.current = const Locale('en');
    expect(
      AppleSignInErrorMessage.fromApple(
        const SignInWithAppleNotSupportedException(message: 'internal'),
      ),
      'Apple sign-in is not available on this device. Try another sign-in method.',
    );
  });
}
