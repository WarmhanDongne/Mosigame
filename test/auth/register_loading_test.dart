import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/models/password_policy.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/auth/widgets/register_step_one.dart';
import 'package:project00/platform/auth/widgets/register_step_two.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() {
  testWidgets('최초 메일 발송 중에는 인증 버튼에 로더 하나만 표시한다', (tester) async {
    await _pumpStep(
      tester,
      step: RegisterStep.emailInput,
      action: RegisterAction.sendEmail,
    );

    expect(find.byType(LobbyBusyMark), findsOneWidget);
    expect(find.byType(PhoneLoadingDots), findsNothing);
  });

  testWidgets('인증 대기 중에는 안내 배너에 로더 하나만 표시한다', (tester) async {
    await _pumpStep(
      tester,
      step: RegisterStep.awaitingEmailLink,
      action: RegisterAction.completeLink,
    );

    expect(find.byType(PhoneLoadingDots), findsOneWidget);
  });

  testWidgets('메일을 기다리는 동안에도 바로 다시 보낼 수 있다', (tester) async {
    var resendCalls = 0;
    await _pumpStep(
      tester,
      step: RegisterStep.awaitingEmailLink,
      action: null,
      onResendEmail: () => resendCalls++,
    );
    final resend = find.byKey(const Key('register-send-email-button'));
    expect(tester.widget<AuthTextButton>(resend).label, AuthText.resend);
    await tester.tap(resend);
    expect(resendCalls, 1);
  });

  testWidgets('비밀번호 정책과 재입력 일치를 모두 충족해야 다음 버튼이 활성화된다', (tester) async {
    var setPasswordCalls = 0;
    await _pumpStep(
      tester,
      step: RegisterStep.settingPassword,
      action: null,
      onSetPassword: () => setPasswordCalls++,
    );

    PhonePrimaryButton nextButton() => tester.widget<PhonePrimaryButton>(
      find.widgetWithText(PhonePrimaryButton, '다음'),
    );

    expect(nextButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Abcdef1');
    await tester.enterText(find.byType(TextField).at(1), 'Abcdef1');
    await tester.pump();
    expect(PasswordPolicy.isValid('Abcdef1'), isFalse);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
    expect(nextButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Abcdef1!');
    await tester.enterText(find.byType(TextField).at(1), 'Abcdef1?');
    await tester.pump();
    expect(nextButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(1), 'Abcdef1!');
    await tester.pump();
    expect(PasswordPolicy.isValid('Abcdef1!'), isTrue);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(4));
    expect(nextButton().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(PhonePrimaryButton, '다음'));
    expect(setPasswordCalls, 1);
  });

  testWidgets('비밀번호와 비밀번호 확인의 눈 아이콘으로 표시 상태를 토글한다', (tester) async {
    await _pumpStep(tester, step: RegisterStep.settingPassword, action: null);
    await tester.enterText(find.byType(TextField).at(0), 'Abcdef1!');
    await tester.enterText(find.byType(TextField).at(1), 'Abcdef1!');

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).at(0));
    TextField confirmationField() =>
        tester.widget<TextField>(find.byType(TextField).at(1));

    expect(passwordField().obscureText, isTrue);
    expect(confirmationField().obscureText, isTrue);

    await tester.tap(find.byTooltip('비밀번호 보기').first);
    await tester.tap(find.byTooltip('비밀번호 보기').last);
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    expect(confirmationField().obscureText, isFalse);

    await tester.tap(find.byTooltip('비밀번호 숨기기').first);
    await tester.tap(find.byTooltip('비밀번호 숨기기').last);
    await tester.pump();
    expect(passwordField().obscureText, isTrue);
    expect(confirmationField().obscureText, isTrue);
  });

  testWidgets('프로필 작업 중에는 이미지 선택과 키보드 완료 동작이 비활성화된다', (tester) async {
    final nickname = TextEditingController(text: '테스트');
    addTearDown(nickname.dispose);
    var characterCalls = 0;
    var completeCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: PlatformTheme.light(),
        home: MosiAuthScaffold(
          child: RegisterStepTwo(
            nicknameController: nickname,
            isLoading: true,
            onPickProfileCharacter: () => characterCalls++,
            onSubmitted: () => completeCalls++,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(
      find.byKey(const Key('register-character-button')),
      warnIfMissed: false,
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
    field.onSubmitted?.call('테스트');

    expect(characterCalls, 0);
    expect(completeCalls, 0);
  });
}

Future<void> _pumpStep(
  WidgetTester tester, {
  required RegisterStep step,
  required RegisterAction? action,
  VoidCallback? onResendEmail,
  VoidCallback? onSetPassword,
}) async {
  final email = AuthEmailInput()..controller.text = 'msg@gmail.com';
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  addTearDown(() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
  });

  await tester.pumpWidget(
    MaterialApp(
      theme: PlatformTheme.light(),
      home: MosiAuthScaffold(
        child: RegisterStepOne(
          email: email,
          passwordController: password,
          confirmPasswordController: confirmPassword,
          step: step,
          action: action,
          onSendEmail: () {},
          onResendEmail: onResendEmail ?? () {},
          onSetPassword: onSetPassword ?? () {},
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}
