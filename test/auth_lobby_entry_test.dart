import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
// Firebase가 함께 설치한 플랫폼의 공식 테스트 초기화 도구만 사용합니다.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/models/onboarding_state.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_gate.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/auth/widgets/signup_terms_view.dart';
import 'package:project00/platform/home/home.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/firebase_test_bootstrap.dart';

import 'support/phone_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  setUpAll(initializeFirebaseAppsForTest);
  // 첫 실행 안내는 test/auth/first_launch_guide_test.dart에서 따로 확인합니다.
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'auth.firstLaunchGuideSeen': true,
    }),
  );

  for (final reducedMotion in [false, true]) {
    testWidgets('로그아웃은 홈 퇴장 후 로그인 화면을 유지한다 (동작 줄이기=$reducedMotion)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final users = StreamController<User?>();
      final onboarding = _Onboarding();
      final auth = _AutoGuestService();
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(390, 844),
              disableAnimations: reducedMotion,
            ),
            child: AuthGate(
              userChanges: users.stream,
              onboardingService: onboarding,
              authService: auth,
            ),
          ),
        ),
      );
      users.add(_User());
      await tester.pump();
      onboarding.states.add(
        const UserOnboarding(
          uid: 'test',
          status: OnboardingStatus.complete,
          provider: OnboardingProvider.emailLink,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(Home), findsOneWidget);
      users.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Home), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('automatic-guest-sign-in')),
        findsNothing,
      );
      expect(auth.calls, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      addTearDown(users.close);
      addTearDown(onboarding.states.close);
    });
  }

  for (final size in [const Size(390, 844), const Size(1024, 768)]) {
    testWidgets('로그인→가입→취소는 $size에서 route·로고를 유지하고 입력을 복원한다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final observer = _Observer();
      await tester.pumpWidget(
        MaterialApp(navigatorObservers: [observer], home: const LoginScreen()),
      );
      await tester.tap(find.byKey(const Key('login-email-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.enterText(find.byType(TextField).first, 'sample');
      await tester.enterText(find.byType(TextField).last, 'sample-password');
      final logo = tester.element(find.byType(LobbyBrandMark).first);
      final scaffold = tester.element(find.byType(Scaffold));
      final bounds = tester.getRect(find.byType(LobbyBrandMark).first);
      await tester.tap(find.byKey(const Key('login-sign-up-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(observer.pushes, 1);
      expect(tester.element(find.byType(Scaffold)), same(scaffold));
      expect(tester.element(find.byType(LobbyBrandMark).first), same(logo));
      expect(tester.getRect(find.byType(LobbyBrandMark).first), bounds);
      // 새 가입은 약관 동의부터 받고, 동의하면 같은 화면에서 이메일 단계로 넘어갑니다.
      expect(find.byType(SignupTermsView), findsOneWidget);
      // 화면 전환이 끝나야 약관 행을 누를 수 있습니다.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const ValueKey('phone-consent-all')));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(observer.pushes, 1);
      expect(tester.element(find.byType(LobbyBrandMark).first), same(logo));
      expect(find.text(AuthText.createSend), findsOneWidget);
      expect(find.text(AuthText.passwordAgain), findsNWidgets(2));
      await tester.enterText(find.byType(TextField).first, 'new');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('회원가입을 중단할까요?'), findsOneWidget);
      await tester.tap(find.text('중단하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(RegisterScreen), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'sample',
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        'sample-password',
      );
      expect(observer.pushes, 2); // 앱 route와 명시적 중단 확인 모달만.
      expect(tester.element(find.byType(Scaffold)), same(scaffold));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('서버 가입 단계가 비밀번호→프로필로 바뀌어도 인증 바탕은 유지한다', (tester) async {
    // 이메일 가입은 첫 단계에서 약관에 동의해 기기에 남아 있습니다.
    await SignupConsentStore().save(
      const SignupConsents(age14: true, terms: true, privacy: true),
    );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final users = StreamController<User?>();
    final onboarding = _Onboarding();
    final observer = _Observer();
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [observer],
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: onboarding,
        ),
      ),
    );
    users.add(_User());
    await tester.pump();
    onboarding.states.add(
      const UserOnboarding(
        uid: 'test',
        status: OnboardingStatus.settingPassword,
        provider: OnboardingProvider.emailLink,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    final scaffold = tester.element(find.byType(Scaffold));
    final logo = tester.element(find.byType(LobbyBrandMark));
    expect(find.text(AuthText.passwordAgain), findsNWidgets(2)); // 라벨과 입력 힌트.
    onboarding.states.add(
      const UserOnboarding(
        uid: 'test',
        status: OnboardingStatus.settingProfile,
        provider: OnboardingProvider.emailLink,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    // ProfileSetupScreen이 최초 프레임에서 약관 동의 상태를
    // 비동기로 복원한 다음 프레임에 완료 버튼을 그립니다.
    await tester.pump();
    expect(find.text('가입 완료'), findsOneWidget);
    expect(observer.pushes, 1);
    expect(tester.element(find.byType(Scaffold)), same(scaffold));
    expect(tester.element(find.byType(LobbyBrandMark)), same(logo));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    addTearDown(users.close);
    addTearDown(onboarding.states.close);
  });

  testWidgets('인증 대기 화면이 퇴장 중이어도 지난 타이머가 로그인 상태를 지우지 않는다', (tester) async {
    usePhoneView(tester);
    // 첫 실행이 지난 휴대폰은 자동 게스트 대신 로그인 화면으로 갑니다.
    SharedPreferences.setMockInitialValues({
      'auth.firstLaunchGuideSeen': true,
      'auth.automaticGuestFirstLaunchConsumed': true,
    });
    final users = StreamController<User?>();
    final auth = _AutoGuestService();
    var timeouts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: _Onboarding(),
          authService: auth,
          onAuthRestoreTimeout: () => timeouts++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 7900));
    users.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(timeouts, 0);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('automatic-guest-sign-in')), findsNothing);
    expect(auth.calls, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    addTearDown(users.close);
  });
}

class _Observer extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
}

class _AutoGuestService extends FirebaseAuthService {
  int calls = 0;

  @override
  Future<void> signInAsGuest() {
    calls++;
    return Completer<void>().future;
  }
}

class _FirebaseCore extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }

  @override
  Future<CoreInitializeResponse> initializeApp(
    String appName,
    CoreFirebaseOptions initializeAppRequest,
  ) async {
    final app = await super.initializeApp(appName, initializeAppRequest);
    app.options.storageBucket = 'test.appspot.com';
    return app;
  }
}

class _User implements User {
  @override
  bool get isAnonymous => false;
  @override
  bool get emailVerified => true;
  @override
  String get uid => 'test';
  @override
  String? get email => 'test@example.com';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Onboarding extends OnboardingService {
  final states = StreamController<UserOnboarding?>();
  @override
  Stream<UserOnboarding?> watch(String uid) => states.stream;
}
