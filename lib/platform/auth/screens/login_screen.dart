import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/gen/assets.gen.dart';
import 'package:project00/platform/auth/providers/auth_provider.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_landing.dart';
import 'package:project00/platform/auth/widgets/auth_stage.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

enum _LoginAction { password, passwordReset, google, apple, guest }

/// 첫 화면 위로 올라오는 창입니다. 창이 없으면 첫 화면입니다.
enum _LoginSheet { signIn, reset, resetSent, register }

/// 빨갛게 표시할 입력칸입니다.
enum _Field { email, password }

/// 로그인 첫 화면과, 그 위로 올라오는 이메일 로그인·비밀번호 찾기·회원가입
/// 창입니다(디자인 캔버스 '로그인').
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.authService,
    this.onboardingService,
    this.guestFailure,
    this.guestBusy = false,
    this.onGuest,
  });

  final FirebaseAuthService? authService;
  final OnboardingService? onboardingService;

  /// 자동으로 하던 게스트 로그인이 실패한 까닭입니다. 있으면 안내와 함께 엽니다.
  final AuthLandingFailure? guestFailure;

  /// 자동 게스트 로그인을 다시 하는 중인지입니다.
  final bool guestBusy;

  /// 게스트 버튼이 할 일입니다. 없으면 이 화면이 직접 게스트로 로그인합니다.
  final VoidCallback? onGuest;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final FirebaseAuthService _authService;
  late final AuthProvider _authProvider;
  final AuthEmailInput _email = AuthEmailInput();
  final TextEditingController _passwordController = TextEditingController();
  late AuthLandingFailure? _guestFailure = widget.guestFailure;
  String? _errorMessage;
  _LoginAction? _action;
  _LoginSheet? _sheet;
  _Field? _invalid;
  int _resetSentCount = 0;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? FirebaseAuthService();
    _authProvider = AuthProvider(authService: _authService);
  }

  @override
  void didUpdateWidget(LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.guestFailure != oldWidget.guestFailure) {
      _guestFailure = widget.guestFailure;
    }
  }

  @override
  void dispose() {
    _authProvider.dispose();
    _email.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  //===========================[ 기본 로그인 ]======================
  Future<void> _signIn() async {
    if (_action != null) return;
    _email.complete();
    final email = _email.address;
    final password = _passwordController.text;
    if (!_email.isValid) return _reject(AuthText.emailIncomplete);
    if (password.isEmpty) {
      return _reject(AuthText.passwordMissing, email: false);
    }
    _begin(_LoginAction.password);
    try {
      await _authService.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // 미인증 계정도 AuthGate의 이메일 확인 화면에서 가입을 이어갑니다.
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      final (message, field) = switch (error.code) {
        'invalid-credential' => (AuthText.credentialsWrong, _Field.password),
        'invalid-email' => (context.l10n.invalidEmail, _Field.email),
        'network-request-failed' => (context.l10n.checkNetwork, null),
        _ => (error.message, null),
      };
      setState(() {
        _errorMessage = message;
        _invalid = field;
      });
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  void _begin(_LoginAction action) => setState(() {
    _action = action;
    _errorMessage = null;
    _guestFailure = null;
    _invalid = null;
  });

  bool get _busy => _action != null || widget.guestBusy;

  void _reject(String message, {bool email = true}) => setState(() {
    _errorMessage = message;
    _invalid = email ? _Field.email : _Field.password;
  });

  Future<void> _signInAsGuest() async {
    if (_busy) return;
    final onGuest = widget.onGuest;
    if (onGuest != null) return onGuest();
    _begin(_LoginAction.guest);
    try {
      await _authService.signInAsGuest();
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(() => _guestFailure = AuthLandingFailure.from(error));
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  //===========================[ 창 열고 닫기 ]======================
  void _show(_LoginSheet? sheet) {
    if (_action != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sheet = sheet;
      _errorMessage = null;
      _invalid = null;
      if (sheet == null) _passwordController.clear();
    });
  }

  //=========================[ 비밀번호 재설정 ]======================
  Future<void> _sendPasswordResetEmail() async {
    if (_action != null) return;
    _email.complete();
    final email = _email.address;
    if (!_email.isValid) return _reject(AuthText.emailIncomplete);
    FocusScope.of(context).unfocus();
    _begin(_LoginAction.passwordReset);
    try {
      await _authService.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      setState(() {
        _sheet = _LoginSheet.resetSent;
        _resetSentCount++;
      });
    } on AuthServiceException catch (error) {
      if (!mounted) return;
      setState(
        () => _errorMessage = switch (error.code) {
          'invalid-email' => context.l10n.invalidEmail,
          'network-request-failed' => context.l10n.checkNetwork,
          'too-many-requests' => context.l10n.tooManyRequests,
          _ => context.l10n.passwordResetFailed,
        },
      );
    } finally {
      if (mounted) setState(() => _action = null);
    }
  }

  //===========================[ 구글 로그인 ]======================
  Future<void> _signInWithGoogle() async {
    if (_action != null) return;
    _begin(_LoginAction.google);
    final credential = await _authProvider.signInWithGoogle();
    if (!mounted) return;
    setState(() {
      // 사용자가 계정 선택 창을 닫으면 errorMessage가 비어 있어 문구를 띄우지
      // 않습니다. 그 밖의 실패는 원인별 문구를 보여 줍니다.
      if (credential == null && _authProvider.errorMessage != null) {
        _errorMessage = _authProvider.errorMessage!.localized;
      }
      _action = null;
    });
  }

  //==========================[ 애플 로그인 ]======================
  Future<void> _signInWithApple() async {
    if (_action != null) return;
    _begin(_LoginAction.apple);
    final credential = await _authProvider.signInWithApple();
    if (!mounted) return;
    setState(() {
      // 사용자가 창을 닫은 경우에는 errorMessage가 비어 있어 문구를 띄우지 않습니다.
      if (credential == null && _authProvider.errorMessage != null) {
        _errorMessage = _authProvider.errorMessage!.localized;
      }
      _action = null;
    });
  }

  // Apple 로그인 버튼을 표시할지 결정할 때 사용
  // Android·웹에서 쓰려면 sign_in_with_apple의 webAuthenticationOptions 설정이
  // 추가로 필요합니다.
  bool get _isAppleSignInAvailable =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  Widget build(BuildContext context) {
    final sheet = _sheet;
    final onLanding = sheet == null;
    return PopScope(
      // 가입 단계는 RegisterScreen이 스스로 뒤로 가기를 묻습니다.
      canPop: onLanding || sheet == _LoginSheet.register,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || sheet == _LoginSheet.register) return;
        _show(sheet == _LoginSheet.signIn ? null : _LoginSheet.signIn);
      },
      child: AuthStage(
        landing: AuthLanding(
          failure:
              _guestFailure ??
              (onLanding && _errorMessage != null
                  ? AuthLandingFailure(message: _errorMessage)
                  : null),
          guestFailed: _guestFailure != null,
          guestBusy: widget.guestBusy || _action == _LoginAction.guest,
          busy: _busy,
          onGuest: _signInAsGuest,
          accounts: <Widget>[
            AuthAccountButton(
              key: const Key('login-google-button'),
              label: 'Google',
              semanticLabel: AuthText.google,
              icon: Assets.images.logo.googleG.svg(width: 20, height: 20),
              busy: _action == _LoginAction.google,
              onPressed: _busy ? null : _signInWithGoogle,
            ),
            if (_isAppleSignInAvailable)
              AuthAccountButton(
                key: const Key('login-apple-button'),
                label: 'Apple',
                semanticLabel: AuthText.apple,
                icon: Icon(Icons.apple, size: 24, color: LobbyProtoStyle.ink),
                busy: _action == _LoginAction.apple,
                onPressed: _busy ? null : _signInWithApple,
              ),
            AuthAccountButton(
              key: const Key('login-email-button'),
              label: AuthText.mail,
              semanticLabel: AuthText.mailLogin,
              icon: Icon(
                Icons.mail_outline_rounded,
                size: 21,
                color: LobbyProtoStyle.primary,
              ),
              onPressed: _busy ? null : () => _show(_LoginSheet.signIn),
            ),
          ],
        ),
        sheetLabel: switch (sheet) {
          _LoginSheet.signIn => AuthText.signInTitle,
          _LoginSheet.reset || _LoginSheet.resetSent => AuthText.forgot,
          _LoginSheet.register => AuthText.createTitle,
          null => '',
        },
        onDismissSheet: sheet == _LoginSheet.register
            ? null
            : () => _show(null),
        sheet: sheet == null
            ? null
            : Builder(
                builder: (context) => MosiAuthTransition(
                  child: switch (sheet) {
                    _LoginSheet.signIn => _signInForm(context),
                    _LoginSheet.reset => _resetForm(context),
                    _LoginSheet.resetSent => _resetSent(context),
                    _LoginSheet.register => RegisterScreen(
                      key: const ValueKey('register'),
                      onboardingService: widget.onboardingService,
                      onCancel: () => _show(_LoginSheet.signIn),
                    ),
                  },
                ),
              ),
      ),
    );
  }

  Widget _signInForm(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final busy = _action != null;
    return Column(
      key: const ValueKey('login'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MosiAuthHeader(title: AuthText.signInTitle, onClose: () => _show(null)),
        SizedBox(height: m.px(14)),
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _emailField(busy: busy),
              SizedBox(height: m.px(16)),
              AuthPasswordField(
                fieldKey: const Key('login-password-field'),
                visibilityKey: const Key('login-password-visibility-button'),
                label: AuthText.password,
                controller: _passwordController,
                enabled: !busy,
                invalid: _invalid == _Field.password,
                onSubmitted: _signIn,
              ),
            ],
          ),
        ),
        ..._errorLine(m),
        SizedBox(height: m.px(18)),
        PhonePrimaryButton(
          key: const Key('login-submit-button'),
          label: _action == _LoginAction.password
              ? AuthText.signInBusy
              : AuthText.signIn,
          busy: _action == _LoginAction.password,
          onPressed: busy ? null : _signIn,
        ),
        SizedBox(height: m.px(8)),
        Row(
          children: <Widget>[
            Expanded(
              child: AuthTextButton(
                key: const Key('forgot-password-button'),
                label: AuthText.forgot,
                onPressed: busy ? null : () => _show(_LoginSheet.reset),
              ),
            ),
            SizedBox(width: m.px(8)),
            Expanded(
              child: AuthTextButton(
                key: const Key('login-sign-up-button'),
                label: AuthText.signUp,
                filled: true,
                onPressed: busy ? null : () => _show(_LoginSheet.register),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _resetForm(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final busy = _action != null;
    return Column(
      key: const ValueKey('password-reset-request'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _resetHeader(),
        SizedBox(height: m.px(10)),
        AuthBody(AuthText.resetBody),
        SizedBox(height: m.px(16)),
        _emailField(
          busy: busy,
          action: TextInputAction.done,
          onSubmitted: _sendPasswordResetEmail,
        ),
        ..._errorLine(m),
        SizedBox(height: m.px(18)),
        PhonePrimaryButton(
          key: const Key('send-password-reset-button'),
          label: busy ? AuthText.sending : AuthText.resetSend,
          busy: busy,
          onPressed: busy ? null : _sendPasswordResetEmail,
        ),
      ],
    );
  }

  Widget _resetSent(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Column(
      key: const ValueKey('password-reset-sent'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _resetHeader(),
        AuthMailSent(
          title: AuthText.sentTitle,
          body: AuthText.sentBody,
          email: _email.address,
          emailKey: const Key('password-reset-target-email'),
        ),
        ..._errorLine(m),
        SizedBox(height: m.px(20)),
        PhonePrimaryButton(
          key: const Key('back-to-login-button'),
          label: AuthText.backToSignIn,
          onPressed: _action == null ? () => _show(_LoginSheet.signIn) : null,
        ),
        SizedBox(height: m.px(10)),
        AuthResendButton(
          key: const Key('resend-password-reset-button'),
          sentCount: _resetSentCount,
          onPressed: _action == null ? _sendPasswordResetEmail : null,
        ),
      ],
    );
  }

  Widget _resetHeader() => MosiAuthHeader(
    title: AuthText.forgot,
    onBack: () => _show(_LoginSheet.signIn),
    onClose: () => _show(null),
  );

  Widget _emailField({
    required bool busy,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onSubmitted,
  }) => MosiLabeledField(
    label: AuthText.email,
    child: MosiEmailField(
      input: _email,
      enabled: !busy,
      invalid: _invalid == _Field.email,
      textInputAction: action,
      onSubmitted: onSubmitted,
    ),
  );

  List<Widget> _errorLine(LobbyMetrics m) => <Widget>[
    if (_errorMessage case final message?) ...<Widget>[
      SizedBox(height: m.px(10)),
      MosiNotice(message: message),
    ],
  ];
}
