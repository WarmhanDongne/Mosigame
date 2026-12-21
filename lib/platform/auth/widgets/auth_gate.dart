import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/auth/screens/guest_setup_screen.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/auth/models/onboarding_state.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/screens/email_verification_screen.dart';
import 'package:project00/platform/auth/screens/profile_setup_screen.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/home/home.dart';
import 'package:project00/platform/notifications/push_notification_host.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/widgets/app_startup_surface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.onInitialViewReady,
    this.userChanges,
    this.emailLinks,
    this.initialEmailLink,
    this.onboardingService,
    this.authService,
    this.onAuthRestoreTimeout,
    this.gameCatalog = const EmptyGameCatalog(),
    this.showAnalyticsConsent = false,
  });

  final Stream<User?>? userChanges;
  final VoidCallback? onInitialViewReady;
  final Stream<Uri>? emailLinks;
  final Uri? initialEmailLink;
  final OnboardingService? onboardingService;
  final FirebaseAuthService? authService;
  final GameCatalog gameCatalog;

  /// 실제 앱에서만 최초 Analytics 동의 모달을 띄웁니다. 인증·화면 단위
  /// 테스트는 기존처럼 Home을 바로 검증할 수 있도록 기본값을 끕니다.
  final bool showAnalyticsConsent;

  /// 저장된 로그인 정보를 제때 복원하지 못했을 때 할 일입니다.
  ///
  /// 기본값은 세션 비우기(로그아웃)입니다. 시험에서 갈아 끼웁니다.
  final VoidCallback? onAuthRestoreTimeout;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const _automaticGuestLaunchKey =
      'auth.automaticGuestFirstLaunchConsumed';

  /// 첫 실행 안내를 끝까지 본 기기인지 저장하는 키입니다.
  static const _firstLaunchGuideKey = 'auth.firstLaunchGuideSeen';

  late final OnboardingService _onboardingService;
  FirebaseAuthService? _authService;
  late final Future<SharedPreferences> _preferences;

  /// 로그인 상태 스트림입니다. **반드시 한 번만 만들어 보관합니다.**
  ///
  /// 빌드마다 `userChanges()`를 새로 만들면 회전 같은 평범한 리빌드에도
  /// StreamBuilder가 구독을 갈아 끼우며 `waiting`으로 돌아가, 화면 전체가
  /// 스피너로 접혔다 펴집니다. 그 과정에서 아래 온보딩 구독이 다시 마운트되어
  /// `Bad state: Stream has already been listened to.`로 터졌습니다(회전 크래시).
  late final Stream<User?> _userChanges;

  StreamSubscription<Uri>? _emailLinkSubscription;
  Uri? _emailLink;
  String? _emailLinkError;
  String? _reauthenticationEmail;

  //=======================온보딩 구독==============================
  // 온보딩 스트림(`async*`)은 **한 번만 들을 수 있습니다.** StreamBuilder에
  // 캐시된 스트림을 넘기면 위젯이 다시 마운트되는 순간 두 번째 listen이 되어
  // 터집니다. 그래서 StreamBuilder 대신 여기서 직접 한 번 구독하고, 최근 값을
  // 상태로 들고 있다가 그립니다. 다시 마운트돼도 구독은 그대로입니다.
  String? _watchedOnboardingUid;
  StreamSubscription<UserOnboarding?>? _onboardingSubscription;
  UserOnboarding? _onboarding;
  bool _onboardingLoaded = false;
  bool _onboardingFailed = false;
  int _onboardingGeneration = 0;
  bool _isRestoringAuth = true;
  bool _guestSignInStarted = false;
  bool _showManualLogin = false;
  bool _wasSignedIn = false;
  int _guestSignInGeneration = 0;
  String? _guestSignInError;
  bool _automaticGuestLaunchLoaded = false;
  bool _automaticGuestLaunchConsumed = false;
  bool _automaticGuestFlowActive = false;

  //=======================첫 실행 안내==============================
  // 처음 설치한 기기(자동 게스트 로그인도, 안내도 아직 안 한 기기)에서만
  // 로그인 전에 단계 안내를 보여 줍니다. 이미 쓰던 기기는 그대로입니다.
  bool _firstLaunchGuideSeen = true;
  bool _firstLaunchGuideActive = false;

  /// 안내에서 넘어온 인증 화면이 등장 연출을 한 번 재생할지입니다.
  bool _authEntranceFromGuide = false;

  @override
  void initState() {
    super.initState();
    _onboardingService = widget.onboardingService ?? OnboardingService();
    _authService = widget.authService;
    _preferences = SharedPreferences.getInstance();
    _userChanges = widget.userChanges ?? FirebaseBackend.auth.userChanges();
    final initialLink = widget.initialEmailLink;
    if (initialLink != null &&
        _onboardingService.isEmailSignInLink(initialLink.toString())) {
      _emailLink = initialLink;
    }
    _subscribeToEmailLinks();
    unawaited(_loadAutomaticGuestLaunchState());
  }

  FirebaseAuthService get _resolvedAuthService =>
      _authService ??= FirebaseAuthService();

  @override
  void didUpdateWidget(covariant AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.emailLinks, widget.emailLinks)) return;
    unawaited(_emailLinkSubscription?.cancel());
    _subscribeToEmailLinks();
  }

  @override
  void dispose() {
    _onboardingGeneration++;
    _emailLinkSubscription?.cancel();
    _onboardingSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _userChanges,
      builder: (context, authSnapshot) {
        final view = _buildView(context, authSnapshot);
        if (view is _AppInitializingView) {
          return AppStartupSurface(child: view);
        }
        // 태블릿 로비는 방 복구·생성이 끝난 뒤에 시작 로고를 걷습니다.
        // 로그인·첫 안내와 휴대폰 화면은 준비되는 즉시 표시합니다.
        if (!isTabletLayout(context) || view is! AnalyticsConsentGate) {
          final onReady = widget.onInitialViewReady;
          if (onReady != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) onReady();
            });
          }
        }
        if (view is Home || view is AnalyticsConsentGate) {
          _authEntranceFromGuide = false;
        }
        return _AuthSurfaceTransition(
          child: KeyedSubtree(
            key: ValueKey(switch (view) {
              Home() || AnalyticsConsentGate() => 'home',
              FirstLaunchGuide() => 'guide',
              _ => 'auth',
            }),
            // 오류 화면은 보라 바탕 + 아래 시트를 직접 그리고, 첫 실행 안내는
            // 화면 전체를 쓰므로 틀 없이 둡니다.
            child:
                view is Home ||
                    view is AnalyticsConsentGate ||
                    view is _GateErrorView ||
                    view is FirstLaunchGuide
                ? view
                : MosiAuthScaffold(
                    entrance: _authEntranceFromGuide,
                    child: MosiAuthTransition(child: view),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildView(BuildContext context, AsyncSnapshot<User?> authSnapshot) {
    _isRestoringAuth = authSnapshot.connectionState == ConnectionState.waiting;
    if (_isRestoringAuth) {
      // 기기에 저장된 로그인 정보를 복원하는 중입니다. 여기서 멈추면
      // 저장된 세션을 읽지 못하는 상태이므로, 다시 로그인할 길을 엽니다.
      final generation = _onboardingGeneration;
      return _AppInitializingView(
        key: ValueKey(generation),
        step: '로그인 상태 확인',
        onTimeout: _handleAuthRestoreTimeout,
      );
    }
    final user = authSnapshot.data;
    if (user == null) {
      if (_wasSignedIn) {
        _wasSignedIn = false;
        _automaticGuestFlowActive = false;
        _guestSignInStarted = false;
        _guestSignInError = null;
      }
      unawaited(PushDeviceRegistration.clearSignedOutToken());
      _clearOnboardingWatch();
      final link = _emailLink;
      if (link != null) {
        return RegisterScreen(
          initialEmailLink: link,
          onEmailLinkHandled: _handleEmailLink,
          onboardingService: _onboardingService,
        );
      }
      if (_emailLinkError != null) {
        return RegisterScreen(
          initialStep: RegisterStep.emailLinkFailed,
          initialError: _emailLinkError,
          onCancel: () => setState(() => _emailLinkError = null),
          onboardingService: _onboardingService,
        );
      }
      if (_reauthenticationEmail != null) {
        return RegisterScreen(
          initialStep: RegisterStep.awaitingEmailLink,
          initialEmail: _reauthenticationEmail,
          onCancel: () => setState(() => _reauthenticationEmail = null),
          onboardingService: _onboardingService,
        );
      }
      if (!_automaticGuestLaunchLoaded) {
        return const _AppInitializingView(step: '앱 시작 준비');
      }
      _activateFirstLaunchGuideIfNeeded();
      if (_firstLaunchGuideActive) {
        if (!isTabletLayout(context)) {
          // 휴대폰은 안내를 보는 동안 게스트 로그인을 미리 해 둡니다.
          // '시작하기'를 누르면 기다림 없이 다음 화면으로 넘어갑니다.
          _automaticGuestFlowActive = true;
          _ensureGuestSignIn();
        }
        return _buildFirstLaunchGuide(context);
      }
      if (isTabletLayout(context)) {
        unawaited(_consumeAutomaticGuestLaunch());
        return LoginScreen(authService: _resolvedAuthService);
      }
      if (!_automaticGuestFlowActive) {
        if (_automaticGuestLaunchConsumed) {
          return LoginScreen(authService: _resolvedAuthService);
        }
        _automaticGuestFlowActive = true;
        unawaited(_consumeAutomaticGuestLaunch());
      }
      if (_showManualLogin) {
        return LoginScreen(authService: _resolvedAuthService);
      }
      final guestError = _guestSignInError;
      if (guestError != null) {
        return _AutomaticGuestSignInErrorView(
          message: guestError,
          onRetry: _retryGuestSignIn,
          onUseExistingAccount: () {
            setState(() => _showManualLogin = true);
          },
        );
      }
      _ensureGuestSignIn();
      return _AppInitializingView(
        key: const ValueKey('automatic-guest-sign-in'),
        step: '게스트 로그인',
        onTimeout: _handleGuestSignInTimeout,
      );
    }
    if (!_wasSignedIn) {
      _wasSignedIn = true;
      _automaticGuestFlowActive = false;
      _guestSignInGeneration++;
      _guestSignInStarted = false;
      _guestSignInError = null;
      _showManualLogin = false;
    }
    if (_emailLink != null) {
      return const _AppInitializingView(step: '이메일 링크 처리');
    }
    if (!_automaticGuestLaunchLoaded) {
      return const _AppInitializingView(step: '앱 시작 준비');
    }
    // iOS는 앱을 삭제해도 Keychain의 Firebase 로그인 세션을 복원할 수 있습니다.
    // 새 설치의 로컬 기록이 모두 비어 있으면 로그인 복원 여부와 관계없이 안내를
    // 먼저 보여 주되, 이미 로그인한 계정에는 익명 로그인을 다시 요청하지 않습니다.
    _activateFirstLaunchGuideIfNeeded();
    if (_firstLaunchGuideActive) return _buildFirstLaunchGuide(context);
    unawaited(_consumeAutomaticGuestLaunch());

    if (!user.emailVerified &&
        user.providerData.any(
          (provider) => provider.providerId == 'password',
        )) {
      _clearOnboardingWatch();
      return EmailVerificationScreen(
        key: ValueKey('verify-${user.uid}'),
        email: user.email ?? '',
        service: _onboardingService,
      );
    }

    _ensureOnboardingWatch(user.uid);
    // 안내를 보는 중에 미리 한 게스트 로그인이 끝나도 안내를 끝까지 보여 줍니다.
    if (_firstLaunchGuideActive) return _buildFirstLaunchGuide(context);
    if (_onboardingFailed) {
      return _GateErrorView(
        message: GameLocale.select(
          ko: '회원가입 상태를 불러오지 못했습니다.',
          en: 'Could not load your sign-up status.',
          zhHans: '无法加载注册状态。',
          zhHant: '無法載入註冊狀態。',
        ),
        onRetry: _retryOnboardingWatch,
      );
    }
    if (!_onboardingLoaded) {
      // 확정(2026-08): **끝나지 않는 스피너를 만들지 않습니다.** 회원가입
      // 상태가 제때 오지 않으면(규칙 거부·오프라인·문서 없음) 그대로 굳는
      // 대신 다시 시도할 화면을 보여 줍니다.
      final generation = _onboardingGeneration;
      return _AppInitializingView(
        key: ValueKey(generation),
        step: '회원가입 상태 확인',
        onTimeout: () {
          // 퇴장 애니메이션 중 남아 있는 이전 대기 화면의 타이머는 무시합니다.
          if (mounted &&
              generation == _onboardingGeneration &&
              !_onboardingLoaded &&
              _watchedOnboardingUid == user.uid) {
            setState(() => _onboardingFailed = true);
          }
        },
      );
    }
    final onboarding = _onboarding;
    if (user.isAnonymous && onboarding?.status != OnboardingStatus.complete) {
      return GuestSetupScreen(
        key: ValueKey('guest-${user.uid}'),
        service: _onboardingService,
      );
    }
    if (onboarding == null) {
      return _LegacyRecoveryView(service: _onboardingService);
    }
    return switch (onboarding.status) {
      OnboardingStatus.settingPassword => RegisterScreen(
        initialStep: RegisterStep.settingPassword,
        initialEmail: user.email,
        onReauthenticationStarted: (email) {
          setState(() => _reauthenticationEmail = email);
        },
        onboardingService: _onboardingService,
      ),
      OnboardingStatus.settingProfile => ProfileSetupScreen(
        passwordFirst: onboarding.provider == OnboardingProvider.legacyPassword,
      ),
      OnboardingStatus.complete => AnalyticsConsentGate(
        enabled: widget.showAnalyticsConsent,
        child: Home(
          gameCatalog: widget.gameCatalog,
          pushUid: user.uid,
          onInitialViewReady: widget.onInitialViewReady,
        ),
      ),
    };
  }

  Widget _buildFirstLaunchGuide(BuildContext context) => FirstLaunchGuide(
    key: const ValueKey('first-launch-guide'),
    forTablet: isTabletLayout(context),
    onFinished: _finishFirstLaunchGuide,
  );

  void _activateFirstLaunchGuideIfNeeded() {
    if (!_firstLaunchGuideActive &&
        !_firstLaunchGuideSeen &&
        !_automaticGuestLaunchConsumed) {
      _firstLaunchGuideActive = true;
    }
  }

  void _finishFirstLaunchGuide() {
    if (!mounted || !_firstLaunchGuideActive) return;
    setState(() {
      _firstLaunchGuideActive = false;
      _firstLaunchGuideSeen = true;
      _authEntranceFromGuide = true;
    });
    unawaited(() async {
      try {
        final preferences = await _preferences;
        await preferences.setBool(_firstLaunchGuideKey, true);
      } catch (_) {
        // 저장하지 못하면 다음 실행에 한 번 더 보일 뿐입니다.
      }
    }());
  }

  void _ensureGuestSignIn() {
    if (_guestSignInStarted || _guestSignInError != null || _showManualLogin) {
      return;
    }
    _guestSignInStarted = true;
    final generation = ++_guestSignInGeneration;
    scheduleMicrotask(() async {
      try {
        await _resolvedAuthService.signInAsGuest();
      } on AuthServiceException catch (error) {
        if (!mounted || generation != _guestSignInGeneration) return;
        setState(() {
          _guestSignInStarted = false;
          _guestSignInError = error.message;
        });
      }
    });
  }

  Future<void> _loadAutomaticGuestLaunchState() async {
    try {
      final preferences = await _preferences;
      final consumed = preferences.getBool(_automaticGuestLaunchKey) ?? false;
      final guideSeen = preferences.getBool(_firstLaunchGuideKey) ?? false;
      if (!mounted) return;
      setState(() {
        _automaticGuestLaunchLoaded = true;
        _automaticGuestLaunchConsumed =
            _automaticGuestLaunchConsumed || consumed;
        _firstLaunchGuideSeen = guideSeen;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _automaticGuestLaunchLoaded = true;
        _automaticGuestLaunchConsumed = true;
      });
    }
  }

  Future<void> _consumeAutomaticGuestLaunch() async {
    if (_automaticGuestLaunchConsumed) return;
    _automaticGuestLaunchConsumed = true;
    try {
      final preferences = await _preferences;
      await preferences.setBool(_automaticGuestLaunchKey, true);
    } catch (_) {
      // 저장할 수 없는 환경에서는 같은 실행 중 중복 자동 로그인을 막고,
      // 다음 실행은 안전하게 Firebase의 로그인 상태 복원 결과에 맡깁니다.
    }
  }

  void _handleGuestSignInTimeout() {
    if (!_guestSignInStarted || _wasSignedIn || !mounted) return;
    _guestSignInGeneration++;
    setState(() {
      _guestSignInStarted = false;
      _guestSignInError = GameLocale.select(
        ko: '게스트 로그인이 지연되고 있습니다. 다시 시도해주세요.',
        en: 'Guest sign-in is taking too long. Try again.',
        zhHans: '访客登录时间过长，请重试。',
        zhHant: '訪客登入時間過長，請重試。',
      );
    });
  }

  void _retryGuestSignIn() {
    _guestSignInGeneration++;
    setState(() {
      _guestSignInStarted = false;
      _guestSignInError = null;
      _showManualLogin = false;
    });
  }

  /// 이 uid의 온보딩 상태를 구독합니다. 이미 같은 uid를 듣고 있으면
  /// 아무것도 하지 않습니다. 빌드 중에 불러도 안전합니다 — listen 자체는
  /// 콜백을 즉시 부르지 않고, 값은 다음 이벤트 루프에서 setState로 반영됩니다.
  void _ensureOnboardingWatch(String uid) {
    if (_watchedOnboardingUid == uid && _onboardingSubscription != null) {
      return;
    }
    unawaited(_onboardingSubscription?.cancel());
    final generation = ++_onboardingGeneration;
    _watchedOnboardingUid = uid;
    _onboarding = null;
    _onboardingLoaded = false;
    _onboardingFailed = false;
    // 스트림은 매번 새로 만듭니다(async*는 한 번만 들을 수 있습니다).
    _onboardingSubscription = _onboardingService
        .watch(uid)
        .listen(
          (onboarding) {
            if (!mounted ||
                generation != _onboardingGeneration ||
                _watchedOnboardingUid != uid) {
              return;
            }
            setState(() {
              _onboarding = onboarding;
              _onboardingLoaded = true;
              _onboardingFailed = false;
            });
          },
          onError: (Object error) {
            debugPrint('온보딩 상태 수신 오류');
            if (!mounted ||
                generation != _onboardingGeneration ||
                _watchedOnboardingUid != uid) {
              return;
            }
            setState(() => _onboardingFailed = true);
          },
        );
  }

  /// 저장된 로그인 정보를 복원하지 못하고 멈춘 경우입니다.
  ///
  /// 기기 키체인에 남은 세션을 읽을 수 없을 때(앱 번들 id·서명 팀이 바뀐 뒤에
  /// 일어납니다) 스트림이 아무 값도 주지 않고 멈춥니다. 그대로 두면 영원히
  /// 스피너라, 세션을 비워 로그인 화면으로 되돌립니다.
  void _handleAuthRestoreTimeout() {
    if (!_isRestoringAuth) return;
    debugPrint('[auth_gate] 로그인 상태 복원이 지연됩니다. 저장된 세션을 비웁니다.');
    final onTimeout = widget.onAuthRestoreTimeout;
    if (onTimeout != null) {
      onTimeout();
      return;
    }
    unawaited(FirebaseBackend.auth.signOut());
  }

  void _retryOnboardingWatch() {
    _onboardingGeneration++;
    final uid = _watchedOnboardingUid;
    // 구독 자체를 새로 만들어야 다시 시도가 됩니다. uid를 지워 두면
    // 다음 빌드의 _ensureOnboardingWatch가 처음부터 다시 구독합니다.
    unawaited(_onboardingSubscription?.cancel());
    _onboardingSubscription = null;
    _watchedOnboardingUid = null;
    setState(() {});
    if (uid != null) _ensureOnboardingWatch(uid);
  }

  void _clearOnboardingWatch() {
    _onboardingGeneration++;
    unawaited(_onboardingSubscription?.cancel());
    _onboardingSubscription = null;
    _watchedOnboardingUid = null;
    _onboarding = null;
    _onboardingLoaded = false;
    _onboardingFailed = false;
  }

  void _subscribeToEmailLinks() {
    _emailLinkSubscription = widget.emailLinks?.listen(
      _handleIncomingEmailLink,
      onError: (Object error) {
        debugPrint('이메일 링크 수신 오류: $error');
      },
    );
  }

  void _handleIncomingEmailLink(Uri link) {
    if (!mounted) return;
    final value = link.toString();
    if (!_onboardingService.isEmailSignInLink(value)) {
      debugPrint(
        '이메일 인증이 아닌 링크를 무시했습니다: '
        '${link.scheme}://${link.host}${link.path}',
      );
      return;
    }
    if (_emailLink?.toString() == value) return;

    // 가입 중단 확인 등 열린 모달을 닫고, 같은 인증 shell의 내용만 갱신합니다.
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _guestSignInGeneration++;
      _guestSignInStarted = false;
      _guestSignInError = null;
      _showManualLogin = false;
      _emailLink = link;
      _emailLinkError = null;
    });
  }

  void _handleEmailLink(String? error) {
    if (!mounted) return;
    setState(() {
      _emailLink = null;
      _emailLinkError = error;
      if (error == null) _reauthenticationEmail = null;
    });
  }
}

class _AutomaticGuestSignInErrorView extends StatelessWidget {
  const _AutomaticGuestSignInErrorView({
    required this.message,
    required this.onRetry,
    required this.onUseExistingAccount,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onUseExistingAccount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MosiAuthHeader(
        title: GameLocale.select(
          ko: '게스트로 시작하기',
          en: 'Continue as guest',
          zhHans: '以访客身份开始',
          zhHant: '以訪客身分開始',
        ),
      ),
      const SizedBox(height: 20),
      MosiNotice(message: message),
      const SizedBox(height: 20),
      MosiButton(
        key: const ValueKey('automatic-guest-retry'),
        label: '다시 시도'.localized,
        expand: true,
        background: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.lime,
        ),
        foreground: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        onPressed: onRetry,
      ),
      const SizedBox(height: 12),
      MosiButton(
        key: const ValueKey('automatic-guest-existing-login'),
        label: GameLocale.select(
          ko: '기존 계정으로 로그인',
          en: 'Sign in to an existing account',
          zhHans: '登录现有账号',
          zhHant: '登入現有帳號',
        ),
        expand: true,
        background: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        foreground: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.navy,
        ),
        onPressed: onUseExistingAccount,
      ),
    ],
  );
}

/// 홈 전체가 빠져나간 뒤 인증 화면이 들어옵니다. 인증 내부의 카드 교체는
/// 같은 scaffold를 유지하므로 입력·가입 단계가 다시 만들어지지 않습니다.
class _AuthSurfaceTransition extends StatelessWidget {
  const _AuthSurfaceTransition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final violet = MosiColors.resolve(context, MosiColors.violet);
    return ColoredBox(
      color: violet,
      child: AnimatedSwitcher(
        duration: reducedMotion ? Duration.zero : MosiTransitions.swap,
        reverseDuration: reducedMotion ? Duration.zero : MosiTransitions.swap,
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        transitionBuilder: (child, animation) => AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final exiting = animation.status == AnimationStatus.reverse;
            final progress = exiting
                ? Curves.easeOutCubic.transform(animation.value)
                : const Interval(
                    0.4,
                    1,
                    curve: Curves.easeOutCubic,
                  ).transform(animation.value);
            final blocked = animation.status != AnimationStatus.completed;
            return IgnorePointer(
              ignoring: blocked,
              child: ExcludeFocus(
                excluding: blocked,
                child: ExcludeSemantics(
                  excluding: blocked,
                  child: Opacity(
                    opacity: progress,
                    child: Transform.translate(
                      offset: Offset(0, (exiting ? -24 : 24) * (1 - progress)),
                      child: child,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        child: child,
      ),
    );
  }
}

class _LegacyRecoveryView extends StatefulWidget {
  const _LegacyRecoveryView({required this.service});

  final OnboardingService service;

  @override
  State<_LegacyRecoveryView> createState() => _LegacyRecoveryViewState();
}

class _LegacyRecoveryViewState extends State<_LegacyRecoveryView> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_recover());
  }

  Future<void> _recover() async {
    try {
      await widget.service.recoverLegacy();
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  /// 복구를 부르고도 상태가 바뀌지 않으면(문서를 앱이 못 읽는 값으로 쓰는 등)
  /// 여기서 멈춥니다. 그래서 시간 제한을 두고 다시 시도 화면으로 넘깁니다.
  bool _timedOut = false;

  @override
  Widget build(BuildContext context) {
    if (_error == null && !_timedOut) {
      return _AppInitializingView(
        step: '계정 상태 복구',
        onTimeout: () {
          if (mounted) setState(() => _timedOut = true);
        },
      );
    }
    final message = _error is AuthServiceException
        ? (_error! as AuthServiceException).message
        : GameLocale.select(
            ko: '계정 진행 상태를 복구하지 못했습니다.',
            en: 'Could not restore your account status.',
            zhHans: '无法恢复账号状态。',
            zhHant: '無法恢復帳號狀態。',
          );
    return _GateErrorView(
      message: _timedOut && _error == null
          ? GameLocale.select(
              ko: '계정 진행 상태를 확인하지 못했습니다. 다시 시도하거나 로그아웃해 주세요.',
              en: 'Could not verify your account status. Try again or log out.',
              zhHans: '无法确认账号状态，请重试或退出登录。',
              zhHant: '無法確認帳號狀態，請重試或登出。',
            )
          : message,
      onRetry: () {
        setState(() {
          _error = null;
          _timedOut = false;
        });
        unawaited(_recover());
      },
    );
  }
}

/// 계정·가입 상태를 불러오지 못했을 때의 화면입니다(시안 07-B).
///
/// 로비와 같은 보라 점무늬 바탕에 노란 느낌표 스티커와 큰 안내를 두고,
/// 아래 흰 시트에 원인 한 줄과 로그아웃 · 다시 시도 버튼을 나란히 둡니다.
class _GateErrorView extends StatelessWidget {
  const _GateErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final violet = MosiColors.resolve(context, MosiColors.violet);
    final sun = MosiColors.resolve(context, MosiColors.sun);
    final ink = MosiColors.resolve(context, MosiColors.ink);
    final navy = MosiColors.resolve(context, MosiColors.navy);
    final white = MosiColors.resolve(context, MosiColors.white);
    final cream = MosiColors.resolve(context, MosiColors.cream);
    final coral = MosiColors.resolve(context, MosiColors.coral);
    final red = MosiColors.resolve(context, MosiColors.red);
    return Material(
      color: violet,
      child: CustomPaint(
        painter: _GateDotsPainter(color: white.withValues(alpha: .13)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 48, 28, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Transform.rotate(
                          angle: -0.1,
                          child: Container(
                            width: 88,
                            height: 88,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sun,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: ink, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: navy,
                                  offset: PlatformUiEffects.shadow0x7,
                                ),
                              ],
                            ),
                            child: Text(
                              '!',
                              style: MosiFonts.sans(
                                size: PlatformUiDimensions.text52,
                                weight: FontWeight.w800,
                                color: ink,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        GameLocale.select(
                          ko: '계정 상태를\n불러오지 못했어요',
                          en: 'Couldn’t load\nyour account',
                          zhHans: '无法加载\n账号状态',
                          zhHant: '無法載入\n帳號狀態',
                        ),
                        style: MosiFonts.sans(
                          size: PlatformUiDimensions.text30,
                          weight: FontWeight.w700,
                          color: white,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        GameLocale.select(
                          ko: '잠깐 연결이 불안했을 수 있어요.\n로그인 정보는 지워지지 않았어요.',
                          en: 'The connection may have dropped for a moment.\nYou are still signed in.',
                          zhHans: '可能是网络短暂不稳定。\n登录信息没有被删除。',
                          zhHant: '可能是網路短暫不穩定。\n登入資訊沒有被刪除。',
                        ),
                        style: MosiFonts.sans(
                          size: PlatformUiDimensions.text15,
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            PlatformPaints.brandSoft,
                          ),
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(22, 22, 22, 24 + bottomInset),
              decoration: BoxDecoration(
                color: white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: ink, width: 4)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ink, width: 3),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              color: coral,
                              shape: BoxShape.circle,
                              border: Border.all(color: ink, width: 2),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: MosiBalancedText(
                              message,
                              maxLines: 4,
                              style: MosiFonts.sans(
                                size: PlatformUiDimensions.text13,
                                weight: FontWeight.w600,
                                color: navy,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: MosiButton(
                          label: '로그아웃'.localized,
                          expand: true,
                          height: PlatformUiDimensions.buttonHeight56,
                          radius: PlatformUiDimensions.buttonRadius14,
                          shadowOffset:
                              PlatformUiDimensions.buttonShadowOffset5,
                          background: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.white,
                          ),
                          foreground: red,
                          // 누를 때 찾습니다. 빌드할 때 찾으면 Firebase 준비가 늦거나 실패한
                          // 상황에서 **이 오류 화면 자체가 다시 터집니다.**
                          onPressed: () =>
                              unawaited(FirebaseBackend.auth.signOut()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 8,
                        child: MosiButton(
                          label: '다시 시도'.localized,
                          expand: true,
                          height: PlatformUiDimensions.buttonHeight56,
                          fontSize: PlatformUiDimensions.buttonFontSize17,
                          radius: PlatformUiDimensions.buttonRadius14,
                          shadowOffset:
                              PlatformUiDimensions.buttonShadowOffset5,
                          background: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.lime,
                          ),
                          foreground: ink,
                          onPressed: onRetry,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 로비와 같은 옅은 흰 점무늬입니다.
class _GateDotsPainter extends CustomPainter {
  const _GateDotsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const gap = 22.0;
    for (var y = gap / 2; y < size.height; y += gap) {
      for (var x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GateDotsPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 앱을 준비하는 동안 보여 주는 화면입니다.
///
/// [onTimeout]을 주면 [timeout] 뒤에 한 번 알려 줍니다. **스피너가 영원히 도는
/// 상태를 남기지 않기 위한 장치입니다** — 무엇을 기다리다 멈췄는지는 [step]으로
/// 화면에 적어, 기기에서 바로 원인을 알 수 있게 합니다.
class _AppInitializingView extends StatefulWidget {
  const _AppInitializingView({super.key, required this.step, this.onTimeout});

  /// 지금 기다리는 일입니다(예: `회원가입 상태 확인`).
  final String step;

  final VoidCallback? onTimeout;

  /// 이 시간이 지나면 기다리기를 멈춥니다.
  static const Duration timeout = Duration(seconds: 8);

  @override
  State<_AppInitializingView> createState() => _AppInitializingViewState();
}

class _AppInitializingViewState extends State<_AppInitializingView> {
  Timer? _timer;
  Timer? _slowTimer;

  /// 오래 걸리는 중임을 알리는 문구를 띄울지입니다.
  bool _isSlow = false;

  /// 문구를 띄우기까지 기다리는 시간입니다.
  static const Duration _slowAfter = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _startWaiting();
  }

  /// 기다리는 일이 바뀌면 **시계를 처음부터 다시 셉니다.**
  ///
  /// 같은 자리에 이 화면이 연달아 나오면(로그인 확인 → 회원가입 확인) Flutter가
  /// 같은 State를 그대로 씁니다. 그때 시계를 새로 세지 않으면 앞 단계에서 켠
  /// 시계가 다음 단계에서 터지고, 앞 단계의 할 일(세션 비우기)이 엉뚱하게
  /// 실행됩니다. 실제로 회원가입 상태를 기다리던 중에 로그아웃이 됐습니다.
  @override
  void didUpdateWidget(covariant _AppInitializingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.step == oldWidget.step) return;
    _timer?.cancel();
    _slowTimer?.cancel();
    _isSlow = false;
    _startWaiting();
  }

  void _startWaiting() {
    _slowTimer = Timer(_slowAfter, () {
      if (mounted) setState(() => _isSlow = true);
    });
    _timer = null;
    final onTimeout = widget.onTimeout;
    if (onTimeout == null) return;
    // 시계가 터지는 순간의 할 일을 씁니다(위젯이 갈아 끼워질 수 있습니다).
    _timer = Timer(
      _AppInitializingView.timeout,
      () => widget.onTimeout?.call(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slowTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final white = MosiColors.resolve(context, MosiColors.white);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosiLoadingDots(color: white, size: 10),
          if (_isSlow) ...[
            const SizedBox(height: 16),
            Text(
              GameLocale.select(
                ko: '${widget.step} 중…',
                en: '${widget.step.localized}…',
                zhHans: '${widget.step.localized}…',
                zhHant: '${widget.step.localized}…',
              ),
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text15,
                color: white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
