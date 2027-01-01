import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/signup_terms_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host(Widget child) => MaterialApp(home: MosiAuthScaffold(child: child));

const _continue = ValueKey('phone-consent-all');

Future<void> _agree(WidgetTester tester) async {
  await tester.tap(find.byKey(_continue));
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('버튼 하나로 필수 세 항목에 모두 동의한다', (tester) async {
    _phone(tester);
    SignupConsents? agreed;
    await tester.pumpWidget(
      _host(SignupTermsView(onAgreed: (consents) => agreed = consents)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('phone-consent-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-consent-3')), findsNothing);
    await _agree(tester);
    expect(agreed?.requiredAgreed, isTrue);
  });

  testWidgets('이용약관과 개인정보 전문을 열고 닫을 수 있다', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_host(SignupTermsView(onAgreed: (_) {})));
    await tester.pump(const Duration(milliseconds: 600));
    for (final (index, title) in <(int, String)>[
      (1, '모시겜 이용약관'),
      (2, '모시겜 개인정보 처리방침'),
    ]) {
      await tester.tap(find.byKey(ValueKey('phone-consent-$index')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('legal-document-close')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(title), findsNothing);
    }
  });

  test('기기 보관 동의는 지금 약관 버전에 필수 항목까지 동의한 것만 쓴다', () async {
    final store = SignupConsentStore();
    expect(await store.read(), isNull);
    await store.save(
      const SignupConsents(age14: true, terms: true, privacy: true),
    );
    final saved = await store.read();
    expect(saved?.requiredAgreed, isTrue);

    SharedPreferences.setMockInitialValues({
      'auth.signupConsents':
          '{"version":"2000-01-01","age14":true,"terms":true,"privacy":true}',
    });
    expect(await store.read(), isNull);
    SharedPreferences.setMockInitialValues({
      'auth.signupConsents':
          '{"version":"${SignupTermsVersion.current}","age14":true,"terms":false,"privacy":true}',
    });
    expect(await store.read(), isNull);
    await store.clear();
    expect(await store.read(), isNull);
  });

  testWidgets('새 이메일 가입은 약관 동의부터 시작하고 동의하면 이메일 단계로 넘어간다', (tester) async {
    _phone(tester);
    final store = SignupConsentStore();
    await tester.pumpWidget(
      MaterialApp(
        home: RegisterScreen(
          onboardingService: _Onboarding(),
          consentStore: store,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(_continue), findsOneWidget);
    await _agree(tester);
    expect(find.byType(SignupTermsView), findsNothing);
    expect((await store.read())?.requiredAgreed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('이미 동의하고 돌아온 가입은 약관을 다시 묻지 않는다', (tester) async {
    _phone(tester);
    final store = SignupConsentStore();
    await store.save(
      const SignupConsents(age14: true, terms: true, privacy: true),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RegisterScreen(
          onboardingService: _Onboarding(),
          consentStore: store,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SignupTermsView), findsNothing);
  });

  test('가입을 마칠 때 약관 동의를 버전과 함께 서버에 보낸다', () async {
    final functions = _Functions();
    final service = OnboardingService(
      auth: _Auth(),
      functions: functions,
      firestore: _Firestore(),
    );
    await service.completeProfile(
      nickname: '모시',
      consents: const SignupConsents(age14: true, terms: true, privacy: true),
    );
    expect(functions.name, 'completeOnboardingProfile');
    expect(functions.data?['consents'], {
      'version': SignupTermsVersion.current,
      'age14': true,
      'terms': true,
      'privacy': true,
    });
  });
}

class _Onboarding implements OnboardingService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Firestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _User implements User {
  @override
  String get uid => 'terms-test-user';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth implements FirebaseAuth {
  @override
  User? get currentUser => _User();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Functions implements FirebaseFunctions {
  String? name;
  Map<String, dynamic>? data;
  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) {
    this.name = name;
    return _Callable(this);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Callable implements HttpsCallable {
  _Callable(this.functions);
  final _Functions functions;
  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    functions.data = Map<String, dynamic>.from(parameters as Map);
    return _Result<T>();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Result<T> implements HttpsCallableResult<T> {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
