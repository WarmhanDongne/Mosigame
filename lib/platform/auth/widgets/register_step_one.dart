import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/auth/models/password_policy.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 회원가입의 이메일·비밀번호 단계입니다.
class RegisterStepOne extends StatelessWidget {
  const RegisterStepOne({
    required this.email,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.step,
    required this.action,
    required this.onSendEmail,
    required this.onResendEmail,
    required this.onSetPassword,
    this.errorMessage,
    super.key,
  });

  final AuthEmailInput email;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final RegisterStep step;
  final RegisterAction? action;
  final String? errorMessage;
  final VoidCallback onSendEmail;
  final VoidCallback onResendEmail;
  final VoidCallback onSetPassword;

  bool get _emailEditable =>
      step == RegisterStep.passwordAccount ||
      step == RegisterStep.emailInput ||
      (step == RegisterStep.emailLinkFailed && email.address.isEmpty);

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final busy = action != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (step) {
        RegisterStep.settingPassword => _newPassword(m),
        RegisterStep.awaitingEmailLink => _waiting(m, busy),
        _ => _account(context, m, busy),
      },
    );
  }

  List<Widget> _newPassword(LobbyMetrics m) => <Widget>[
    MosiNotice(
      message:
          errorMessage ??
          (email.address.isEmpty ? _verified : _verifiedAddress(email.address)),
      tone: errorMessage != null
          ? MosiNoticeTone.error
          : MosiNoticeTone.success,
    ),
    SizedBox(height: m.px(16)),
    _passwords(
      label: GameLocale.select(
        ko: '다음',
        en: 'Next',
        zhHans: '下一步',
        zhHant: '下一步',
      ),
    ),
  ];

  List<Widget> _waiting(LobbyMetrics m, bool busy) => <Widget>[
    AuthMailSent(
      title: AuthText.verifyTitle,
      body: AuthText.verifyBody,
      email: email.address,
    ),
    SizedBox(height: m.px(18)),
    AuthWaitingStrip(
      action == RegisterAction.completeLink
          ? _checking
          : AuthText.verifyWaiting,
    ),
    ..._error(m),
    SizedBox(height: m.px(10)),
    _resendButton(busy),
  ];

  List<Widget> _account(BuildContext context, LobbyMetrics m, bool busy) {
    final failed = step == RegisterStep.emailLinkFailed;
    final withPassword = step == RegisterStep.passwordAccount;
    return <Widget>[
      MosiLabeledField(
        label: AuthText.email,
        child: MosiEmailField(
          input: email,
          enabled: _emailEditable && !busy,
          showDomains: _emailEditable,
        ),
      ),
      if (withPassword) ...<Widget>[
        SizedBox(height: m.px(16)),
        _passwords(label: AuthText.createSend, busyLabel: AuthText.creating),
      ] else ...<Widget>[
        if (failed && errorMessage == null) ...<Widget>[
          SizedBox(height: m.px(10)),
          MosiNotice(message: _linkFailed),
        ],
        ..._error(m),
        SizedBox(height: m.px(18)),
        if (failed && !_emailEditable)
          _resendButton(busy)
        else
          PhonePrimaryButton(
            key: const Key('register-send-email-button'),
            label: AuthText.createSend,
            busy: action == RegisterAction.sendEmail,
            onPressed: busy
                ? null
                : failed
                ? onResendEmail
                : onSendEmail,
          ),
      ],
    ];
  }

  Widget _passwords({required String label, String? busyLabel}) =>
      _PasswordFields(
        email: step == RegisterStep.passwordAccount ? email : null,
        passwordController: passwordController,
        confirmController: confirmPasswordController,
        errorMessage: step == RegisterStep.passwordAccount
            ? errorMessage
            : null,
        busy: action != null,
        saving: action == RegisterAction.setPassword,
        label: label,
        busyLabel: busyLabel ?? label,
        onSubmit: onSetPassword,
      );

  Widget _resendButton(bool busy) => AuthTextButton(
    key: const Key('register-send-email-button'),
    label: action == RegisterAction.resendEmail
        ? AuthText.sending
        : AuthText.resend,
    filled: true,
    onPressed: busy ? null : onResendEmail,
  );

  List<Widget> _error(LobbyMetrics m) => <Widget>[
    if (errorMessage case final message?) ...<Widget>[
      SizedBox(height: m.px(10)),
      MosiNotice(message: message),
    ],
  ];

  static String get _verified => GameLocale.select(
    ko: '이메일 인증이 끝났어요',
    en: 'Email verified',
    zhHans: '邮箱验证完成',
    zhHant: '電子郵件驗證完成',
  );
  static String _verifiedAddress(String address) => GameLocale.select(
    ko: '$address 인증이 끝났어요',
    en: '$address verified',
    zhHans: '$address 验证完成',
    zhHant: '$address 驗證完成',
  );
  static String get _checking => GameLocale.select(
    ko: '인증을 확인하는 중',
    en: 'Checking verification',
    zhHans: '正在确认验证',
    zhHant: '正在確認驗證',
  );
  static String get _linkFailed => GameLocale.select(
    ko: '인증하지 못했어요. 메일 주소와 링크를 확인해 주세요',
    en: 'Verification failed. Check the email address and link',
    zhHans: '验证失败。请检查邮箱地址和链接',
    zhHant: '驗證失敗。請檢查電子郵件地址和連結',
  );
}

/// 비밀번호 두 칸과 조건, 보내기 버튼입니다.
class _PasswordFields extends StatelessWidget {
  const _PasswordFields({
    required this.email,
    required this.passwordController,
    required this.confirmController,
    required this.errorMessage,
    required this.busy,
    required this.saving,
    required this.label,
    required this.busyLabel,
    required this.onSubmit,
  });

  /// 계정을 새로 만드는 단계면 주소까지 맞아야 버튼이 켜집니다.
  final AuthEmailInput? email;
  final TextEditingController passwordController;
  final TextEditingController confirmController;
  final String? errorMessage;
  final bool busy;
  final bool saving;
  final String label;
  final String busyLabel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(<Listenable?>[
      email,
      passwordController,
      confirmController,
    ]),
    builder: (context, _) {
      final m = LobbyMetrics.of(context);
      final password = passwordController.text;
      final confirmation = confirmController.text;
      final same = password == confirmation;
      // 다 적기 전에는 다르다고 나무라지 않습니다.
      final differs = !same && confirmation.length >= password.length;
      final ready =
          (email?.isValid ?? true) && PasswordPolicy.isValid(password) && same;
      final submit = ready && !busy ? onSubmit : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AuthPasswordField(
            label: AuthText.password,
            controller: passwordController,
            enabled: !busy,
            isNew: true,
            textInputAction: TextInputAction.next,
          ),
          SizedBox(height: m.px(10)),
          AuthPasswordRules(password: password),
          SizedBox(height: m.px(16)),
          AuthPasswordField(
            label: AuthText.passwordAgain,
            controller: confirmController,
            enabled: !busy,
            isNew: true,
            invalid: confirmation.isNotEmpty && differs,
            onSubmitted: submit,
          ),
          SizedBox(height: m.px(8)),
          Semantics(
            liveRegion: true,
            child: MosiText(
              confirmation.isEmpty
                  ? ' '
                  : same
                  ? AuthText.passwordsMatch
                  : differs
                  ? AuthText.passwordsDiffer
                  : ' ',
              style: LobbyProtoStyle.text(
                m.px(14),
                weight: FontWeight.w700,
                height: 1.43,
                color: same
                    ? LobbyProtoStyle.successText
                    : LobbyProtoStyle.fresh,
                locale: Localizations.maybeLocaleOf(context),
              ),
            ),
          ),
          if (errorMessage case final message?) ...<Widget>[
            SizedBox(height: m.px(6)),
            MosiNotice(message: message),
          ],
          SizedBox(height: m.px(12)),
          PhonePrimaryButton(
            key: const Key('register-password-button'),
            label: saving ? busyLabel : label,
            busy: saving,
            onPressed: submit,
          ),
        ],
      );
    },
  );
}
