import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/auth/screens/guest_setup_screen.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/auth/models/onboarding_state.dart';
import 'package:project00/platform/auth/screens/login_screen.dart';
import 'package:project00/platform/auth/screens/email_verification_screen.dart';
import 'package:project00/platform/auth/screens/profile_setup_screen.dart';
import 'package:project00/platform/auth/screens/register_screen.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_landing.dart';
import 'package:project00/platform/auth/widgets/auth_stage.dart';
import 'package:project00/platform/auth/widgets/first_launch_guide.dart';
import 'package:project00/platform/auth/widgets/guest_sign_in_error_view.dart';
import 'package:project00/platform/home/home.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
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
  bool _wasSignedIn = false;
  int _guestSignInGeneration = 0;
  AuthLandingFailure? _guestSignInError;

  /// 자동 게스트 로그인이 실패해 로그인 첫 화면을 보여 주는 중인지입니다. 다시
  /// 시도하는 동안에도 그 화면에 머뭅니다.
  bool _guestLoginShown = false;
  Timer? _guestRetryTimer;
  bool _automaticGuestLaunchLoaded = false;
  bool _automaticGuestLaunchConsumed = false;
  bool _automaticGuestFlowActive = false;

  //=======================첫 실행 안내==============================
  // 처음 설치한 기기(자동 게스트 로그인도, 안내도 아직 안 한 기기)에서만
  // 로그인 전에 단계 안내를 보여 줍니다. 이미 쓰던 기기는 그대로입니다.
  bool _firstLaunchGuideSeen = true;
  bool _firstLaunchGuideActive = false;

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
    _guestRetryTimer?.cancel();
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
        return _AuthSurfaceTransition(
          child: KeyedSubtree(
            key: ValueKey(switch (view) {
              Home() || AnalyticsConsentGate() => 'home',
              FirstLaunchGuide() => 'guide',
              GuestSetupScreen() => 'guest',
              LoginScreen() => 'login',
              _GateErrorView() => 'error',
              _ => 'auth',
            }),
            // 로그인·오류·첫 실행 안내·게스트 시작은 화면 전체를 스스로 그립니다.
            child:
                view is Home ||
                    view is AnalyticsConsentGate ||
                    view is _GateErrorView ||
                    view is LoginScreen ||
                    view is FirstLaunchGuide ||
                    view is GuestSetupScreen
                ? view
                : MosiAuthScaffold(child: MosiAuthTransition(child: view)),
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
    if (isTabletLayout(context)) return _buildTabletView(user);
    if (user == null) {
      _markSignedOut();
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
        // 안내를 보는 동안 게스트 로그인을 미리 해 둡니다. '시작하기'를 누르면
        // 기다림 없이 다음 화면으로 넘어갑니다.
        _automaticGuestFlowActive = true;
        _ensureGuestSignIn();
        return _buildFirstLaunchGuide(context);
      }
      if (!_automaticGuestFlowActive) {
        if (_automaticGuestLaunchConsumed) {
          return LoginScreen(
            authService: _resolvedAuthService,
            onboardingService: _onboardingService,
          );
        }
        _automaticGuestFlowActive = true;
        unawaited(_consumeAutomaticGuestLaunch());
      }
      if (_guestLoginShown) {
        if (_guestSignInError == null) _ensureGuestSignIn();
        return LoginScreen(
          authService: _resolvedAuthService,
          onboardingService: _onboardingService,
          guestFailure: _guestSignInError,
          guestBusy: _guestSignInError == null,
          onGuest: _retryGuestSignIn,
        );
      }
      _ensureGuestSignIn();
      return _AppInitializingView(
        key: const ValueKey('automatic-guest-sign-in'),
        step: '게스트 로그인',
        onTimeout: _handleGuestSignInTimeout,
      );
    }
    _markSignedIn();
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
        onCompleted: () => _finishGuestSetup(user.uid),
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
      OnboardingStatus.complete => _buildHome(user),
    };
  }

  /// 태블릿에는 로그인이 없습니다. 서버가 방을 진행하는 태블릿을 알아보도록
  /// 보이지 않는 익명 인증만 하고 곧바로 로비를 엽니다.
  ///
  /// 이미 로그인된 기기는 로그아웃시키지 않고 그 인증을 그대로 씁니다. 펼친
  /// 폴더블도 태블릿 배치라, 로그아웃하면 휴대폰 게스트 계정을 잃습니다.
  Widget _buildTabletView(User? user) {
    // 가입하던 흔적이 남으면 접었을 때 끝나지 않는 이메일 처리 화면에 갇힙니다.
    _emailLink = null;
    _emailLinkError = null;
    _reauthenticationEmail = null;
    if (user == null) {
      _markSignedOut();
    } else {
      _markSignedIn();
      // 로비를 막지는 않습니다. 접어서 휴대폰 배치가 될 때 바로 쓰려고 듣습니다.
      _ensureOnboardingWatch(user.uid);
    }
    if (!_automaticGuestLaunchLoaded) {
      return const _AppInitializingView(step: '앱 시작 준비');
    }
    _activateFirstLaunchGuideIfNeeded();
    if (user == null) {
      _automaticGuestFlowActive = true;
      _ensureGuestSignIn();
    }
    if (_firstLaunchGuideActive) return _buildFirstLaunchGuide(context);
    unawaited(_consumeAutomaticGuestLaunch());
    if (user != null) return _buildHome(user);
    if (_guestSignInError != null) {
      return GuestSignInErrorView(onRetry: _retryGuestSignIn);
    }
    return _AppInitializingView(
      key: const ValueKey('automatic-guest-sign-in'),
      step: '서버 연결',
      onTimeout: _handleGuestSignInTimeout,
    );
  }

  Widget _buildHome(User user) => AnalyticsConsentGate(
    enabled: widget.showAnalyticsConsent,
    child: Home(
      gameCatalog: widget.gameCatalog,
      pushUid: user.uid,
      onInitialViewReady: widget.onInitialViewReady,
    ),
  );

  void _markSignedOut() {
    if (_wasSignedIn) {
      _wasSignedIn = false;
      _automaticGuestFlowActive = false;
      _resetGuestSignIn();
    }
    unawaited(PushDeviceRegistration.clearSignedOutToken());
    _clearOnboardingWatch();
  }

  void _markSignedIn() {
    if (_wasSignedIn) return;
    _wasSignedIn = true;
    _automaticGuestFlowActive = false;
    _guestSignInGeneration++;
    _resetGuestSignIn();
  }

  void _resetGuestSignIn() {
    _guestRetryTimer?.cancel();
    _guestSignInStarted = false;
    _guestSignInError = null;
    _guestLoginShown = false;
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
    if (_guestSignInStarted || _guestSignInError != null) return;
    _guestSignInStarted = true;
    final generation = ++_guestSignInGeneration;
    scheduleMicrotask(() async {
      try {
        await _resolvedAuthService.signInAsGuest();
      } on AuthServiceException catch (error) {
        if (!mounted || generation != _guestSignInGeneration) return;
        _failGuestSignIn(AuthLandingFailure.from(error));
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
    _failGuestSignIn(const AuthLandingFailure());
  }

  void _failGuestSignIn(AuthLandingFailure failure) {
    _guestRetryTimer?.cancel();
    setState(() {
      _guestSignInStarted = false;
      _guestSignInError = failure;
      _guestLoginShown = true;
    });
  }

  void _retryGuestSignIn() {
    _guestSignInGeneration++;
    _guestRetryTimer?.cancel();
    _guestRetryTimer = Timer(
      _AppInitializingView.timeout,
      _handleGuestSignInTimeout,
    );
    setState(() {
      _guestSignInStarted = false;
      _guestSignInError = null;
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

  /// 서버가 게스트 가입을 마쳤으면 Firestore 알림이 늦어도 로비를 엽니다.
  void _finishGuestSetup(String uid) {
    if (!mounted || _watchedOnboardingUid != uid) return;
    setState(() {
      _onboarding = UserOnboarding(
        uid: uid,
        status: OnboardingStatus.complete,
        provider: OnboardingProvider.anonymous,
      );
      _onboardingLoaded = true;
      _onboardingFailed = false;
    });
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
    // 태블릿에는 로그인이 없으므로 하던 게임을 닫지 않고 링크를 무시합니다.
    if (isTabletLayout(context)) return;

    // 가입 중단 확인 등 열린 모달을 닫고, 같은 인증 shell의 내용만 갱신합니다.
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _guestSignInGeneration++;
      _resetGuestSignIn();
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

/// 홈 전체가 빠져나간 뒤 인증 화면이 들어옵니다. 인증 내부의 카드 교체는
/// 같은 scaffold를 유지하므로 입력·가입 단계가 다시 만들어지지 않습니다.
class _AuthSurfaceTransition extends StatelessWidget {
  const _AuthSurfaceTransition({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return ColoredBox(
      color: LobbyProtoStyle.canvasTint,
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

/// 계정·가입 상태를 불러오지 못했을 때의 화면입니다.
///
/// 로그인 첫 화면과 같은 바탕에 까닭 한 줄과 다시 시도·로그아웃을 둡니다.
class _GateErrorView extends StatelessWidget {
  const _GateErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AuthStage(
    landing: Builder(
      builder: (context) {
        final m = LobbyMetrics.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthHeadline(
              GameLocale.select(
                ko: '계정 상태를\n불러오지 못했어요',
                en: 'Couldn’t load\nyour account',
                zhHans: '无法加载\n账号状态',
                zhHant: '無法載入\n帳號狀態',
              ),
            ),
            SizedBox(height: m.px(8)),
            AuthBody(
              GameLocale.select(
                ko: '로그인 정보는 지워지지 않았어요',
                en: 'You are still signed in',
                zhHans: '登录信息没有被删除',
                zhHant: '登入資訊沒有被刪除',
              ),
            ),
            SizedBox(height: m.px(14)),
            AuthFailureCard(AuthLandingFailure(message: message)),
            SizedBox(height: m.px(18)),
            PhonePrimaryButton(label: '다시 시도'.localized, onPressed: onRetry),
            SizedBox(height: m.px(8)),
            AuthTextButton(
              label: '로그아웃'.localized,
              // 누를 때 찾습니다. 빌드할 때 찾으면 Firebase 준비가 늦거나 실패한
              // 상황에서 **이 오류 화면 자체가 다시 터집니다.**
              onPressed: () => unawaited(FirebaseBackend.auth.signOut()),
            ),
          ],
        );
      },
    ),
  );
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
            MosiText(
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
