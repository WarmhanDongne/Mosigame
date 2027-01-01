import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/screens/email_verification_screen.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_landing.dart';
import 'package:project00/platform/auth/widgets/register_step_two.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/theme/platform_theme.dart';

/// Firebase 없이 휴대폰 로그인·회원가입 화면을 확인합니다.
///
/// 이메일 로그인은 비밀번호가 `test1!`이면 넘어가고, 다른 값이면 틀렸다고
/// 합니다. 게스트 시작은 잠깐 기다린 뒤 연결 실패로 끝납니다.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  final locale = AppLocalizations.supportedLocales.firstWhere(
    (locale) => locale.toLanguageTag() == query['lang'],
    orElse: () => const Locale('ko'),
  );
  GameLocale.current = locale;
  runApp(
    LoginPreview(
      locale: locale,
      initial: LoginPreviewState.values.asNameMap()[query['s']],
      textScale: double.tryParse(query['text'] ?? '') ?? 1,
    ),
  );
}

enum LoginPreviewState {
  landing('첫 화면'),
  offline('연결 실패'),
  verify('인증 메일'),
  profile('프로필');

  const LoginPreviewState(this.label);

  final String label;
}

class LoginPreview extends StatelessWidget {
  const LoginPreview({
    super.key,
    this.initial,
    this.locale = const Locale('ko'),
    this.textScale = 1,
  });

  final LoginPreviewState? initial;
  final Locale locale;
  final double textScale;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: PlatformTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: initial == null ? const _Menu() : _screen(initial!),
  );
}

class _Menu extends StatelessWidget {
  const _Menu();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('로그인 미리보기')),
    body: ListView(
      children: <Widget>[
        for (final state in LoginPreviewState.values)
          ListTile(
            title: Text(state.label),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => _screen(state)),
            ),
          ),
      ],
    ),
  );
}

Widget _screen(LoginPreviewState state) => switch (state) {
  LoginPreviewState.landing => LoginScreen(
    authService: _Auth(),
    onboardingService: _Onboarding(),
  ),
  LoginPreviewState.offline => LoginScreen(
    authService: _Auth(),
    onboardingService: _Onboarding(),
    guestFailure: const AuthLandingFailure(),
  ),
  LoginPreviewState.verify => EmailVerificationScreen(
    email: 'mosi@gmail.com',
    service: _Onboarding(),
  ),
  LoginPreviewState.profile => const _Profile(),
};

class _Profile extends StatefulWidget {
  const _Profile();

  @override
  State<_Profile> createState() => _ProfileState();
}

class _ProfileState extends State<_Profile> {
  final TextEditingController _nickname = TextEditingController(text: '팝콘');

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MosiAuthScaffold(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MosiAuthHeader(
          title: '계정 만들기',
          onBack: () => Navigator.of(context).maybePop(),
          steps: passwordSignupSteps,
          stepIndex: 3,
        ),
        const SizedBox(height: 12),
        RegisterStepTwo(
          nicknameController: _nickname,
          isLoading: false,
          onPickProfileCharacter: () {},
          onSubmitted: () {},
        ),
        const SizedBox(height: 18),
        PhonePrimaryButton(label: '가입 완료', onPressed: () {}),
      ],
    ),
  );
}

const Duration _wait = Duration(milliseconds: 1200);

class _Auth implements FirebaseAuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) async {
    await Future<void>.delayed(_wait);
    final password = invocation.positionalArguments.lastOrNull;
    if (invocation.memberName == #signInWithEmailAndPassword) {
      if (password == 'test1!') return null;
      throw const AuthServiceException('invalid-credential', '');
    }
    if (invocation.memberName == #sendPasswordResetEmail) return null;
    throw const AuthServiceException('network-request-failed', '');
  }
}

class _Onboarding implements OnboardingService {
  @override
  Future<bool> refreshEmailVerification() async {
    await Future<void>.delayed(_wait);
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) async {
    await Future<void>.delayed(_wait);
    debugPrint('미리보기: ${invocation.memberName}');
  }
}
