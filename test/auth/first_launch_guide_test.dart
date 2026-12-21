import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/models/onboarding_state.dart';
import 'package:project00/platform/auth/screens/guest_setup_screen.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_gate.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide_button.dart';
import 'package:project00/platform/home/home.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/firebase_test_bootstrap.dart';

const _guideKey = ValueKey('first-launch-guide');
const _nextKey = ValueKey('first-launch-guide-next');
const _prevKey = ValueKey('first-launch-guide-prev');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_Core());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// 단계 전환·퇴장·등장 연출을 끝까지 흘려 보냅니다(무한 반복 연출이 있어
  /// pumpAndSettle은 쓰지 않습니다).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('태블릿 로비 도움말은 4단계 첫 실행 안내를 다시 열고 로비로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FirstLaunchGuideButton(
            forTablet: true,
            foreground: Colors.white,
          ),
        ),
      ),
    );

    final help = find.byKey(const ValueKey('tablet-first-launch-guide-button'));
    expect(help, findsOneWidget);
    await tester.tap(help);
    await settle(tester);
    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.text('STEP 1'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);

    for (var step = 2; step <= 4; step++) {
      await tester.tap(find.byKey(_nextKey));
      await settle(tester);
      expect(find.text('STEP $step'), findsOneWidget);
    }
    await tester.tap(find.byKey(_nextKey));
    await settle(tester);
    expect(find.byKey(_guideKey), findsNothing);
    expect(help, findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('auth.firstLaunchGuideSeen'), isNull);
  });

  testWidgets('휴대폰 로비 도움말은 기존 3단계 안내를 다시 연다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FirstLaunchGuideButton(
            forTablet: false,
            foreground: Colors.white,
          ),
        ),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey('phone-first-launch-guide-button')),
    );
    await settle(tester);
    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('태블릿 첫 실행은 4단계 안내 뒤 로그인 화면으로 넘어가고 다시 보이지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = StreamController<User?>.broadcast();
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

    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('STEP 1'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);

    expect(find.byKey(_prevKey), findsNothing);

    for (var step = 2; step <= 4; step++) {
      await tester.tap(find.byKey(_nextKey));
      await settle(tester);
      expect(find.text('STEP $step'), findsOneWidget);
      expect(find.byKey(_prevKey), findsOneWidget);
    }
    expect(find.text('시작하기'), findsOneWidget);

    // 한 단계 뒤로 갔다가 다시 끝까지 갑니다.
    await tester.tap(find.byKey(_prevKey));
    await settle(tester);
    expect(find.text('STEP 3'), findsOneWidget);
    await tester.tap(find.byKey(_nextKey));
    await settle(tester);

    await tester.tap(find.byKey(_nextKey));
    await settle(tester);
    expect(find.byKey(_guideKey), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(auth.calls, 0, reason: '태블릿은 게스트로 자동 로그인하지 않습니다.');

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('auth.firstLaunchGuideSeen'), isTrue);
    expect(tester.takeException(), isNull);

    // 다시 실행하면 바로 로그인 화면입니다.
    await tester.pumpWidget(const SizedBox.shrink());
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
    await settle(tester);
    expect(find.byKey(_guideKey), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
  });

  testWidgets('휴대폰 첫 실행은 안내 중에 게스트 로그인을 미리 하고 시작하기 뒤 약관으로 간다', (tester) async {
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

    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(auth.calls, 1, reason: '안내를 보는 동안 게스트 로그인을 미리 합니다.');

    // 로그인이 끝나도 안내는 그대로입니다.
    auth.pending.complete();
    users.add(_Guest());
    await tester.pump();
    onboarding.states.add(null);
    await settle(tester);
    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.byType(GuestSetupScreen), findsNothing);

    await tester.tap(find.byKey(_nextKey));
    await settle(tester);
    await tester.tap(find.byKey(_nextKey));
    await settle(tester);
    expect(find.text('시작하기'), findsOneWidget);
    await tester.tap(find.byKey(_nextKey));
    await settle(tester);

    expect(find.byKey(_guideKey), findsNothing);
    expect(find.byType(GuestSetupScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(auth.calls, 1, reason: '게스트 로그인은 한 번만 요청합니다.');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
    unawaited(onboarding.states.close());
  });

  testWidgets('iOS 재설치처럼 기존 로그인이 복원돼도 빈 로컬 설정이면 안내를 먼저 보여준다', (tester) async {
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

    users.add(_Guest());
    await tester.pump();
    await tester.pump();
    onboarding.states.add(
      const UserOnboarding(
        uid: 'guest',
        status: OnboardingStatus.complete,
        provider: OnboardingProvider.anonymous,
      ),
    );
    await settle(tester);

    expect(find.byKey(_guideKey), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(auth.calls, 0, reason: '복원된 로그인 계정에는 익명 로그인을 다시 요청하지 않습니다.');

    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byKey(_nextKey));
      await settle(tester);
    }

    expect(find.byKey(_guideKey), findsNothing);
    expect(find.byType(Home), findsOneWidget);
    expect(auth.calls, 0);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('auth.firstLaunchGuideSeen'), isTrue);
    expect(
      preferences.getBool('auth.automaticGuestFirstLaunchConsumed'),
      isTrue,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
    unawaited(onboarding.states.close());
  });

  testWidgets('이미 쓰던 기기에는 안내를 보이지 않는다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth.automaticGuestFirstLaunchConsumed': true,
    });
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final users = StreamController<User?>();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          userChanges: users.stream,
          onboardingService: _Onboarding(),
          authService: _LoginService(),
        ),
      ),
    );
    users.add(null);
    await tester.pump();
    await tester.pump();
    await settle(tester);
    expect(find.byKey(_guideKey), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(users.close());
  });

  for (final size in [const Size(1194, 834), const Size(390, 844)]) {
    testWidgets('안내 단계는 $size에서 넘치지 않고, 동작 줄이기면 바로 넘어간다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var finished = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
            child: FirstLaunchGuide(
              forTablet: size.width > size.height,
              onFinished: () => finished++,
            ),
          ),
        ),
      );
      final count = size.width > size.height ? 4 : 3;
      for (var step = 1; step <= count; step++) {
        await tester.pump();
        expect(find.text('STEP $step'), findsOneWidget);
        expect(find.byKey(_prevKey), step == 1 ? findsNothing : findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(_nextKey));
      }
      await tester.pump();
      await tester.pump();
      expect(finished, 1);
    });
  }

  testWidgets('휴대폰 안내의 태블릿 화면은 특별일 키 컬러와 무관하게 검정이다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(
          specialDayTheme: SpecialDayThemeData.fromMap({
            'enabled': true,
            'colors': {'primary': '#C62828'},
          }),
        ),
        home: FirstLaunchGuide(forTablet: false, onFinished: () {}),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(_nextKey));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(_nextKey));
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox &&
            widget.color == PlatformPaints.guideTabletScreen,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('앱 가이드 휴대폰 화면은 특별일 primary 빨강을 배경으로 쓰지 않는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const primaryRed = Color(0xFFC62828);
    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(
          specialDayTheme: SpecialDayThemeData.fromMap({
            'enabled': true,
            'colors': {'primary': '#C62828'},
          }),
        ),
        home: FirstLaunchGuide(forTablet: false, onFinished: () {}),
      ),
    );

    for (var step = 0; step < 3; step++) {
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == primaryRed,
        ),
        findsNothing,
      );
      if (step < 2) {
        await tester.tap(find.byKey(_nextKey));
        await tester.pump(const Duration(milliseconds: 500));
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('마지막 안내의 게임판과 네 휴대폰 내부 배경은 남색이다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: FirstLaunchGuide(forTablet: true, onFinished: () {})),
    );

    for (var step = 0; step < 3; step++) {
      await tester.tap(find.byKey(_nextKey));
      await tester.pumpAndSettle();
    }

    final board = tester.widget<ColoredBox>(
      find.byKey(const ValueKey('guide-shared-game-board')),
    );
    expect(board.color, MosiColors.navy);

    for (final key in [
      'guide-phone-top',
      'guide-private-card',
      'guide-phone-left',
      'guide-phone-right',
    ]) {
      final phoneScreen = find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(ColoredBox),
      );
      expect(
        tester.widget<ColoredBox>(phoneScreen.first).color,
        MosiColors.navy,
      );
    }

    for (final label in ['모두 함께 보는 게임판', '나만 보는 내 카드']) {
      final chip = tester.widget<Container>(
        find
            .ancestor(of: find.text(label), matching: find.byType(Container))
            .first,
      );
      expect((chip.decoration! as BoxDecoration).color, MosiColors.white);
    }
    expect(tester.takeException(), isNull);
  });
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

/// 실제 Firestore처럼 구독하는 순간 마지막 상태를 한 번 더 보내 줍니다.
///
/// 안내를 보는 동안 미리 로그인하므로, 구독 시점이 상태를 보낸 뒤가 될 수
/// 있습니다. 브로드캐스트 스트림만 쓰면 그 값을 놓칩니다.
class _Onboarding implements OnboardingService {
  _Onboarding() {
    states.stream.listen((value) {
      _hasLatest = true;
      _latest = value;
    });
  }

  final states = StreamController<UserOnboarding?>.broadcast();
  bool _hasLatest = false;
  UserOnboarding? _latest;

  @override
  Stream<UserOnboarding?> watch(String uid) => Stream.multi((controller) {
    if (_hasLatest) controller.add(_latest);
    final subscription = states.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });
  @override
  Future<void> completeGuest(SignupConsents value) async {}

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

class _Core extends FirebaseTestCore {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }
}
