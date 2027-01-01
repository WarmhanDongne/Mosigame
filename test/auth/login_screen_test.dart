import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_landing.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _guest = Key('login-guest-button');
const _google = Key('login-google-button');
const _mail = Key('login-email-button');
const _submit = Key('login-submit-button');
const _password = Key('login-password-field');
const _email = Key('email-local-field');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<_Service> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    AuthLandingFailure? failure,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = _Service();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: LoginScreen(
          authService: service,
          onboardingService: _Onboarding(),
          guestFailure: failure,
        ),
      ),
    );
    await settle(tester);
    return service;
  }

  Future<void> openMail(WidgetTester tester) async {
    await tester.tap(find.byKey(_mail));
    await settle(tester);
  }

  for (final (size, scale) in <(Size, double)>[
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 1.5),
    (const Size(390, 844), 1.3),
    (const Size(430, 932), 1.0),
    (const Size(1194, 834), 1.0),
  ]) {
    testWidgets('첫 화면과 이메일 창이 $size, 글자 $scale배에서 넘치지 않는다', (tester) async {
      await open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byKey(_guest), findsOneWidget);
      await openMail(tester);
      expect(find.byKey(_submit), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('로그인하는 동안에는 어느 버튼도 다시 눌리지 않는다', (tester) async {
    final service = await open(tester);
    await tester.tap(find.byKey(_guest));
    await tester.pump();
    await tester.tap(find.byKey(_guest), warnIfMissed: false);
    await tester.tap(find.byKey(_google), warnIfMissed: false);
    await tester.tap(find.byKey(_mail), warnIfMissed: false);
    await settle(tester);
    expect(service.guests, 1);
    expect(find.byKey(_submit), findsNothing);
    expect(find.text(AuthText.guestBusy), findsOneWidget);

    service.guest.completeError(
      const AuthServiceException('network-request-failed', '원문'),
    );
    await settle(tester);
    expect(find.text(AuthText.offlineTitle), findsOneWidget);
    expect(find.text('원문'), findsNothing);
    expect(find.text(AuthText.retry), findsOneWidget);
  });

  testWidgets('인터넷 문제가 아닌 실패는 까닭을 그대로 보여 준다', (tester) async {
    await open(tester, failure: const AuthLandingFailure(message: '점검 중이에요'));
    expect(find.text('점검 중이에요'), findsOneWidget);
    expect(find.text(AuthText.offlineTitle), findsNothing);
  });

  testWidgets('이메일은 뒷부분 버튼으로 완성되고 직접 적은 주소는 그대로 쓴다', (tester) async {
    final service = await open(tester);
    await openMail(tester);
    TextField field() => tester.widget(find.byKey(_email));

    await tester.enterText(find.byKey(_email), 'Mosi');
    await tester.enterText(find.byKey(_password), 'test1!');
    await tester.tap(find.byKey(_submit));
    await settle(tester);
    expect(find.text(AuthText.emailIncomplete), findsOneWidget);
    expect(service.logins, isEmpty);

    await tester.tap(find.text('@naver.com'));
    await tester.pump();
    expect(field().controller!.text, 'Mosi@naver.com');
    await tester.tap(find.text('@daum.net'));
    await tester.pump();
    expect(field().controller!.text, 'Mosi@daum.net');
    await tester.tap(find.byKey(_submit));
    await settle(tester);
    expect(service.logins, ['mosi@daum.net']);
    expect(find.text(AuthText.credentialsWrong), findsOneWidget);

    await tester.enterText(find.byKey(_email), 'mosi@example.org');
    await tester.tap(find.byKey(_submit));
    await settle(tester);
    expect(service.logins.last, 'mosi@example.org');
  });

  testWidgets('뒤로 가기는 창을 하나씩 닫고, 아무것도 안 적은 가입은 묻지 않는다', (tester) async {
    await open(tester);
    await openMail(tester);
    await tester.tap(find.byKey(const Key('login-sign-up-button')));
    await settle(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(RegisterScreen), findsNothing);
    expect(find.byKey(_submit), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(_submit), findsNothing);
    expect(find.byKey(_guest), findsOneWidget);
  });

  testWidgets('키보드가 올라와도 버튼까지 스크롤해 누를 수 있다', (tester) async {
    await open(tester, size: const Size(375, 667));
    await openMail(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    await tester.ensureVisible(find.byKey(_submit));
    await settle(tester);
    expect(tester.getRect(find.byKey(_submit)).bottom, lessThan(667 - 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('다시 보내기는 보내는 데 성공한 뒤에만 30초를 기다린다', (tester) async {
    var sent = 0;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: MosiAuthScaffold(
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return AuthResendButton(sentCount: sent, onPressed: () {});
            },
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text(AuthText.resend), findsOneWidget);
    update(() => sent = 1);
    await tester.pump();
    expect(find.text(AuthText.resendIn(30)), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text(AuthText.resendIn(20)), findsOneWidget);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text(AuthText.resend), findsOneWidget);
  });

  testWidgets('기다리는 버튼은 색을 유지하고 눌리지 않는다', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MosiAuthScaffold(
          child: PhonePrimaryButton(
            label: '보내기',
            busy: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.byType(LobbyBusyMark), findsOneWidget);
    await tester.tap(find.text('보내기'), warnIfMissed: false);
    expect(taps, 0);
  });
}

class _Service implements FirebaseAuthService {
  final Completer<void> guest = Completer<void>();
  int guests = 0;
  final List<String> logins = <String>[];

  @override
  Future<void> signInAsGuest() {
    guests++;
    return guest.future;
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    logins.add(email);
    throw const AuthServiceException('invalid-credential', '');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Onboarding implements OnboardingService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
