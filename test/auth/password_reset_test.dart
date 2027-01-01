import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';

void main() {
  test('재설정 메일은 Firebase Auth를 사용하고 계정 존재 여부를 노출하지 않는다', () async {
    final auth = _ResetAuth();
    final service = FirebaseAuthService(
      auth: auth,
      functions: _Functions(),
      storage: _Storage(),
    );

    await service.sendPasswordResetEmail(email: 'member@example.com');
    expect(auth.emails, ['member@example.com']);

    auth.failure = FirebaseAuthException(code: 'user-not-found');
    await service.sendPasswordResetEmail(email: 'unknown@example.com');
    expect(auth.emails, ['member@example.com', 'unknown@example.com']);

    auth.failure = FirebaseAuthException(code: 'network-request-failed');
    await expectLater(
      service.sendPasswordResetEmail(email: 'member@example.com'),
      throwsA(
        isA<AuthServiceException>().having(
          (error) => error.code,
          'code',
          'network-request-failed',
        ),
      ),
    );
  });

  for (final (locale, forgot) in [
    (const Locale('ko'), '비밀번호 찾기'),
    (const Locale('en'), 'Forgot password'),
    (const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'), '找回密码'),
    (const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'), '找回密碼'),
  ]) {
    testWidgets('$locale 로그인 카드에서 재설정 요소로 교체된다', (tester) async {
      GameLocale.current = locale;
      addTearDown(() => GameLocale.current = const Locale('ko'));
      final service = _ResetService();
      await _pumpLogin(tester, service: service, locale: locale);

      expect(find.text(forgot), findsOneWidget);
      await tester.tap(find.byKey(const Key('forgot-password-button')));
      await _finishAuthTransition(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byKey(const Key('login-password-field')), findsNothing);
      expect(
        find.byKey(const Key('send-password-reset-button')),
        findsOneWidget,
      );
      expect(
        Navigator.of(tester.element(find.byType(LoginScreen))).canPop(),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('로그인 비밀번호를 눈 버튼으로 표시하고 다시 숨긴다', (tester) async {
    final service = _ResetService();
    await _pumpLogin(tester, service: service);

    const fieldKey = Key('login-password-field');
    const visibilityKey = Key('login-password-visibility-button');
    await tester.enterText(find.byKey(fieldKey), 'LocalPassword123!');

    expect(tester.widget<TextField>(find.byKey(fieldKey)).obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(find.byTooltip('비밀번호 보기'), findsOneWidget);

    await tester.tap(find.byKey(visibilityKey));
    await tester.pump();

    var field = tester.widget<TextField>(find.byKey(fieldKey));
    expect(field.obscureText, isFalse);
    expect(field.controller?.text, 'LocalPassword123!');
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byTooltip('비밀번호 숨기기'), findsOneWidget);

    await tester.tap(find.byKey(visibilityKey));
    await tester.pump();

    field = tester.widget<TextField>(find.byKey(fieldKey));
    expect(field.obscureText, isTrue);
    expect(field.controller?.text, 'LocalPassword123!');
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(390, 844), const Size(1194, 834)]) {
    testWidgets('메일 발송·중복 방지·재전송·로그인 복귀가 작동한다 ($size)', (tester) async {
      final service = _ResetService();
      await _pumpLogin(tester, service: service, size: size);
      await tester.enterText(
        find.byKey(const Key('email-local-field')),
        'member',
      );
      await tester.tap(find.text('@gmail.com'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('forgot-password-button')));
      await _finishAuthTransition(tester);

      final send = find.byKey(const Key('send-password-reset-button'));
      await tester.tap(send);
      await tester.pump();
      await tester.tap(send, warnIfMissed: false);
      expect(service.emails, ['member@gmail.com']);
      expect(tester.widget<PhonePrimaryButton>(send).onPressed, isNull);

      service.completeCurrent();
      await tester.pump();
      await _finishAuthTransition(tester);
      expect(find.text('메일을 보냈어요'), findsOneWidget);
      expect(find.text('member@gmail.com'), findsOneWidget);

      // 보낸 직후에는 30초를 기다린 뒤 다시 보냅니다.
      final resend = find.byKey(const Key('resend-password-reset-button'));
      await tester.tap(resend, warnIfMissed: false);
      expect(service.emails, hasLength(1));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(resend);
      await tester.pump();
      expect(service.emails, ['member@gmail.com', 'member@gmail.com']);
      service.completeCurrent();
      await _finishAuthTransition(tester);

      await tester.tap(find.byKey(const Key('back-to-login-button')));
      await _finishAuthTransition(tester);
      expect(find.byKey(const Key('login-submit-button')), findsOneWidget);
      final emailField = tester.widget<TextField>(
        find.byKey(const Key('email-local-field')),
      );
      expect(emailField.controller?.text, 'member@gmail.com');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('잘못된 이메일과 Firebase 오류를 같은 카드에서 안내한다', (tester) async {
    final service = _ResetService();
    await _pumpLogin(tester, service: service);
    await tester.tap(find.byKey(const Key('forgot-password-button')));
    await _finishAuthTransition(tester);

    final send = find.byKey(const Key('send-password-reset-button'));
    await tester.tap(send);
    await tester.pump();
    expect(find.text(AuthText.emailIncomplete), findsOneWidget);
    expect(service.emails, isEmpty);

    await tester.enterText(
      find.byKey(const Key('email-local-field')),
      'member@gmail.com',
    );
    service.nextError = const AuthServiceException(
      'too-many-requests',
      'raw firebase message',
    );
    await tester.tap(send);
    await tester.pump();
    expect(find.text('요청이 많습니다. 잠시 후 다시 시도해 주세요.'), findsOneWidget);
    expect(find.text('raw firebase message'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _finishAuthTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _pumpLogin(
  WidgetTester tester, {
  required _ResetService service,
  Locale locale = const Locale('ko'),
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LoginScreen(authService: service, onboardingService: _Onboarding()),
    ),
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('login-email-button')));
  await _finishAuthTransition(tester);
}

class _ResetService extends FirebaseAuthService {
  _ResetService()
    : super(auth: _ResetAuth(), functions: _Functions(), storage: _Storage());

  final emails = <String>[];
  Completer<void>? _pending;
  AuthServiceException? nextError;

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    emails.add(email);
    final error = nextError;
    nextError = null;
    if (error != null) return Future<void>.error(error);
    _pending = Completer<void>();
    return _pending!.future;
  }

  void completeCurrent() => _pending!.complete();
}

class _Onboarding implements OnboardingService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ResetAuth implements FirebaseAuth {
  final emails = <String>[];
  FirebaseAuthException? failure;

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    emails.add(email);
    final currentFailure = failure;
    failure = null;
    if (currentFailure != null) throw currentFailure;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Functions implements FirebaseFunctions {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Storage implements FirebaseStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
