import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/models/onboarding_state.dart';
import 'package:project00/platform/auth/screens/guest_setup_screen.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_consent_sheet.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/screens/email_verification_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_gate.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/home/home.dart';
import 'package:project00/platform/home/tablet/screens/tablet_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/firebase_test_bootstrap.dart';

/// QR 네모의 그림이 계속 움직여 `pumpAndSettle`은 끝나지 않습니다.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_Core());
  setUpAll(initializeFirebaseAppsForTest);
  // 첫 실행 안내는 first_launch_guide_test.dart에서 따로 확인합니다.
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'auth.firstLaunchGuideSeen': true,
    }),
  );

  test('게스트 로그인은 Firebase 익명 API를 호출하고 비활성 오류를 안내한다', () async {
    final auth = _Auth();
    final service = FirebaseAuthService(auth: auth);
    await service.signInAsGuest();
    expect(auth.calls, 1);
    auth.fail = true;
    await expectLater(
      service.signInAsGuest(),
      throwsA(
        isA<AuthServiceException>().having(
          (e) => e.message,
          'message',
          contains('활성화'),
        ),
      ),
    );
  });

  test('게스트 준비는 약관만 서버에 보내고 실패를 재시도 가능한 오류로 전달한다', () async {
    final functions = _Functions();
    final service = OnboardingService(
      auth: _Auth(),
      firestore: _Firestore(),
      functions: functions,
    );
    const consents = SignupConsents(age14: true, terms: true, privacy: true);
    await service.completeGuest(consents);
    expect(functions.name, 'completeGuestOnboarding');
    expect(functions.data, {'consents': consents.toJson()});
    functions.fail = true;
    await expectLater(
      service.completeGuest(consents),
      throwsA(isA<AuthServiceException>()),
    );
  });

  test('게스트 프로필 수정은 Google 동기화 대신 완료된 익명 프로필을 갱신한다', () async {
    final functions = _Functions();
    final service = FirebaseAuthService(auth: _Auth(), functions: functions);
    await service.createUserDocument();
    expect(functions.name, 'completeOnboardingProfile');
    expect(functions.data, {'nickname': '게스트abc123', 'profileImageUrl': null});
  });

  testWidgets('휴대폰 첫 실행은 로그인 화면 없이 게스트 인증을 한 번 자동 요청한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = StreamController<User?>();
    final auth = _LoginService();
    final onboarding = _Onboarding();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: onboarding,
          authService: auth,
        ),
      ),
    );

    users.add(null);
    await tester.pump();
    await tester.pump();
    expect(auth.calls, 1);
    expect(find.byType(LoginScreen), findsNothing);
    expect(
      find.byKey(const ValueKey('automatic-guest-sign-in')),
      findsOneWidget,
    );

    await tester.pump();
    expect(auth.calls, 1, reason: '리빌드가 익명 로그인을 중복 요청하면 안 됩니다.');
    auth.pending.complete();
    users.add(_Guest());
    await tester.pump();
    onboarding.states.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(GuestSetupScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
    unawaited(onboarding.states.close());
  });

  group('태블릿은 로그인 화면이 없다', () {
    late StreamController<User?> users;
    late _LoginService auth;
    late _Onboarding onboarding;

    Future<void> open(WidgetTester tester, {Stream<Uri>? links}) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      users = StreamController<User?>();
      auth = _LoginService();
      onboarding = _Onboarding();
      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            userChanges: users.stream,
            emailLinks: links,
            onboardingService: onboarding,
            authService: auth,
          ),
        ),
      );
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      // 로비가 시작하며 건 방 복구 제한 시간을 흘려보냅니다.
      await tester.pump(const Duration(seconds: 9));
      unawaited(users.close());
      unawaited(onboarding.states.close());
    }

    for (final usedBefore in [false, true]) {
      testWidgets('익명 인증만 하고 가입 없이 로비로 간다 (쓰던 기기=$usedBefore)', (tester) async {
        SharedPreferences.setMockInitialValues({
          'auth.firstLaunchGuideSeen': true,
          'auth.automaticGuestFirstLaunchConsumed': usedBefore,
        });
        await open(tester);
        users.add(null);
        await tester.pump();
        await tester.pump();
        expect(auth.calls, 1);
        expect(find.byType(LoginScreen), findsNothing);

        auth.pending.complete();
        users.add(_Guest());
        await tester.pump();
        // 가입 기록이 없어도 약관·프로필 화면을 거치지 않습니다.
        onboarding.states.add(null);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(Home), findsOneWidget);
        expect(find.byType(GuestSetupScreen), findsNothing);
        expect(find.byType(LoginScreen), findsNothing);
        // 목록과 상점 모두 이 기기 계정의 게임을 섞지 않습니다.
        final dynamic home = tester.state(find.byType(TabletHome));
        expect(home.gameProvider.service.usesAccountOwnership, isFalse);
        expect(home.storeProvider.service.usesAccountOwnership, isFalse);
        await close(tester);
      });
    }

    testWidgets('인증이 풀리면 로그인 화면 대신 다시 익명 인증을 한다', (tester) async {
      await open(tester);
      users.add(_Guest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(Home), findsOneWidget);
      expect(auth.calls, 0, reason: '이미 인증된 기기는 그대로 씁니다.');
      users.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(auth.calls, 1);
      expect(find.byType(LoginScreen), findsNothing);
      await close(tester);
    });

    testWidgets('연결에 실패하면 계정 버튼 없이 다시 시도만 보인다', (tester) async {
      await open(tester);
      users.add(null);
      await tester.pump();
      await tester.pump();
      auth.pending.completeError(
        const AuthServiceException('unavailable', '게스트 로그인에 실패했습니다.'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.widget<MosiAuthHeader>(find.byType(MosiAuthHeader)).title,
        AuthText.offlineTitle,
      );
      expect(find.textContaining('게스트'), findsNothing);
      expect(find.text(AuthText.withAccount), findsNothing);
      auth.pending = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('automatic-guest-retry')));
      await tester.pump();
      await tester.pump();
      expect(auth.calls, 2);
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('이메일 로그인 링크가 와도 로비를 닫지 않는다', (tester) async {
      final links = StreamController<Uri>();
      await open(tester, links: links.stream);
      users.add(_Guest());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      // 로비 위에 떠 있는 게임 화면도 닫히면 안 됩니다.
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .push(MaterialPageRoute<void>(builder: (_) => const Text('하던 게임'))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      links.add(Uri.parse('https://example.com/__/auth/links?mode=signIn'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('하던 게임'), findsOneWidget);
      expect(find.byType(Home, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
      unawaited(links.close());
    });

    testWidgets('펼친 폴더블을 접으면 하던 휴대폰 가입으로 이어진다', (tester) async {
      await open(tester);
      users.add(_Guest());
      await tester.pump();
      onboarding.states.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(Home), findsOneWidget);
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(GuestSetupScreen), findsOneWidget);
      expect(auth.calls, 0);
      await close(tester);
    });
  });

  testWidgets('휴대폰은 첫 실행을 소비한 뒤 다시 시작하면 로그인 화면을 유지한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final firstUsers = StreamController<User?>();
    final firstAuth = _LoginService();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: firstUsers.stream,
          onboardingService: _Onboarding(),
          authService: firstAuth,
        ),
      ),
    );
    firstUsers.add(null);
    await tester.pump();
    await tester.pump();
    expect(firstAuth.calls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(firstUsers.close());

    final nextUsers = StreamController<User?>();
    final nextAuth = _LoginService();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: nextUsers.stream,
          onboardingService: _Onboarding(),
          authService: nextAuth,
        ),
      ),
    );
    nextUsers.add(null);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(nextAuth.calls, 0);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(nextUsers.close());
  });

  testWidgets('자동 게스트 로그인 실패는 재시도와 기존 계정 로그인을 제공한다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = StreamController<User?>();
    final auth = _LoginService();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: _Onboarding(),
          authService: auth,
        ),
      ),
    );

    users.add(null);
    await tester.pump();
    await tester.pump();
    auth.pending.completeError(
      const AuthServiceException('unavailable', '게스트 자동 로그인 실패'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    // 실패하면 로그인 첫 화면에서 까닭을 알리고, 다시 하는 동안에도 머뭅니다.
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(AuthText.offlineTitle), findsOneWidget);

    auth.pending = Completer<void>();
    final login = tester.element(find.byType(LoginScreen));
    await tester.tap(find.byKey(const Key('login-guest-button')));
    await tester.pump();
    await tester.pump();
    expect(auth.calls, 2);
    expect(find.text(AuthText.guestBusy), findsOneWidget);
    expect(tester.element(find.byType(LoginScreen)), same(login));
    auth.pending.completeError(
      const AuthServiceException('unavailable', '다시 실패'),
    );
    await tester.pump();
    expect(find.text(AuthText.retry), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-email-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('login-submit-button')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
  });

  for (final size in [const Size(390, 844), const Size(1194, 834)]) {
    testWidgets('게스트 버튼은 Google 위에 있고 중복 요청·실패를 처리한다 ($size)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = _LoginService();
      await tester.pumpWidget(
        MaterialApp(home: LoginScreen(authService: service)),
      );
      final guest = find.byKey(const Key('login-guest-button'));
      final google = find.byKey(const Key('login-google-button'));
      expect(
        tester.getTopLeft(guest).dy,
        lessThan(tester.getTopLeft(google).dy),
      );
      await tester.ensureVisible(guest);
      await tester.tap(guest);
      await tester.pump();
      await tester.tap(guest);
      expect(service.calls, 1);
      expect(tester.widget<PhonePrimaryButton>(guest).onPressed, isNull);
      service.pending.completeError(
        const AuthServiceException('unavailable', '게스트 오류'),
      );
      await tester.pump();
      expect(find.text(AuthText.offlineTitle), findsOneWidget);
      expect(tester.widget<PhonePrimaryButton>(guest).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('게스트 약관 필수 동의·중복 방지·실패 재시도가 작동한다 ($size)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final service = _Onboarding();
      await tester.pumpWidget(
        MaterialApp(home: GuestSetupScreen(service: service)),
      );
      final next = find.byKey(const ValueKey('phone-consent-all'));
      await _settle(tester);
      expect(service.calls, 0);
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pump();
      // 항목이 켜지는 동안 다시 눌러도 한 번만 보냅니다.
      await tester.tap(next, warnIfMissed: false);
      await _settle(tester);
      expect(service.calls, 1);
      expect(service.consents!.requiredAgreed, isTrue);
      service.pending.completeError(
        const AuthServiceException('unavailable', '준비 실패'),
      );
      await tester.pump();
      expect(find.text('준비 실패'), findsOneWidget);
      service.pending = Completer<void>();
      await tester.ensureVisible(next);
      await tester.tap(next);
      await _settle(tester);
      expect(service.calls, 2);
      service.pending.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await service.states.close();
    });
  }

  testWidgets('예상하지 못한 오류도 안내를 보여 주고 다시 누를 수 있다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = _Onboarding();
    // 기다림 없이 바로 실패하는 경우입니다.
    service.pending.future.ignore();
    service.pending.completeError(StateError('알 수 없는 오류'));
    await tester.pumpWidget(
      MaterialApp(home: GuestSetupScreen(service: service)),
    );
    await _settle(tester);
    final next = find.byKey(const ValueKey('phone-consent-all'));
    await tester.ensureVisible(next);
    await tester.tap(next);
    await _settle(tester);
    expect(find.text('시작하지 못했어요. 잠시 뒤 다시 눌러 주세요.'), findsOneWidget);

    service.pending = Completer<void>();
    await tester.ensureVisible(next);
    await tester.tap(next);
    await _settle(tester);
    expect(service.calls, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.states.close();
  });

  testWidgets('서버가 가입을 마치면 Firestore 알림이 없어도 로비로 간다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = StreamController<User?>();
    final service = _Onboarding();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: service,
          authService: _LoginService(),
        ),
      ),
    );
    users.add(_Guest());
    await tester.pump();
    service.states.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await _settle(tester);
    final next = find.byKey(const ValueKey('phone-consent-all'));
    await tester.ensureVisible(next);
    await tester.tap(next);
    await _settle(tester);
    service.pending.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(Home), findsOneWidget);
    expect(find.byType(GuestSetupScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    unawaited(users.close());
    unawaited(service.states.close());
  });

  testWidgets('게스트 시작은 새 로비 화면이고 한 번에 동의하고 전문도 볼 수 있다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = _Onboarding();
    await tester.pumpWidget(
      MaterialApp(home: GuestSetupScreen(service: service)),
    );
    await _settle(tester);
    expect(find.byType(PhoneConsentSheet), findsOneWidget);
    expect(find.byKey(const ValueKey('phone-terms-back')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('phone-consent-1')));
    await _settle(tester);
    expect(find.text('모시겜 이용약관'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('legal-document-agree')));
    await _settle(tester);
    expect(find.text('모시겜 이용약관'), findsNothing);

    // 창이 열린 채 뒤로 가면 로그아웃하지 않고 창만 닫습니다.
    await tester.tap(find.byKey(const ValueKey('phone-consent-2')));
    await _settle(tester);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byKey(const ValueKey('legal-document-agree')), findsNothing);
    expect(find.byType(PhoneConsentSheet), findsOneWidget);

    // 필수 항목은 두 버튼에 모두 들어 있어, 하나씩 켜지 않아도 됩니다.
    await tester.ensureVisible(
      find.byKey(const ValueKey('phone-consent-required')),
    );
    await tester.tap(find.byKey(const ValueKey('phone-consent-required')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(service.calls, 1);
    expect(service.consents!.requiredAgreed, isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await service.states.close();
  });

  for (final restored in [false, true]) {
    testWidgets('게스트 gate는 서버 완료 후 로비에 진입하고 복원한다 (기존=$restored)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final users = StreamController<User?>();
      final service = _Onboarding();
      final auth = _LoginService();
      await tester.pumpWidget(
        MaterialApp(
          home: AuthGate(
            userChanges: users.stream,
            onboardingService: service,
            authService: auth,
          ),
        ),
      );
      users.add(_Guest());
      await tester.pump();
      const complete = UserOnboarding(
        uid: 'guest',
        status: OnboardingStatus.complete,
        provider: OnboardingProvider.anonymous,
      );
      service.states.add(restored ? complete : null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(EmailVerificationScreen), findsNothing);
      if (!restored) {
        expect(find.byType(GuestSetupScreen), findsOneWidget);
        expect(find.byType(Home), findsNothing);
        service.states.add(complete);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }
      expect(find.byType(Home), findsOneWidget);
      users.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(auth.calls, 0);
      expect(
        find.byKey(const ValueKey('automatic-guest-sign-in')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      unawaited(users.close());
      unawaited(service.states.close());
    });
  }
}

class _LoginService extends FirebaseAuthService {
  int calls = 0;
  Completer<void> pending = Completer<void>();
  @override
  Future<void> signInAsGuest() {
    calls++;
    return pending.future;
  }
}

class _Onboarding implements OnboardingService {
  final states = StreamController<UserOnboarding?>.broadcast();
  Completer<void> pending = Completer<void>();
  int calls = 0;
  SignupConsents? consents;
  @override
  Stream<UserOnboarding?> watch(String uid) => states.stream;
  @override
  bool isEmailSignInLink(String link) => true;
  @override
  Future<void> completeGuest(SignupConsents value) {
    calls++;
    consents = value;
    return pending.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Guest implements User {
  @override
  String get uid => 'guest';
  @override
  bool get isAnonymous => true;
  @override
  bool get emailVerified => false;
  @override
  String? get displayName => '게스트abc123';
  @override
  String? get photoURL => null;
  @override
  List<UserInfo> get providerData => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth implements FirebaseAuth {
  int calls = 0;
  bool fail = false;
  @override
  User get currentUser => _Guest();
  @override
  Future<UserCredential> signInAnonymously() async {
    calls++;
    if (fail) throw FirebaseAuthException(code: 'operation-not-allowed');
    return _Credential();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Credential implements UserCredential {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Firestore implements FirebaseFirestore {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Functions implements FirebaseFunctions {
  String? name;
  dynamic data;
  bool fail = false;
  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) {
    this.name = name;
    return _Callable(this);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Callable implements HttpsCallable {
  _Callable(this.owner);
  final _Functions owner;
  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    owner.data = parameters;
    if (owner.fail) {
      throw FirebaseFunctionsException(code: 'unavailable', message: 'offline');
    }
    return _Result<T>();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Result<T> implements HttpsCallableResult<T> {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Core extends FirebaseTestCore {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }
}
