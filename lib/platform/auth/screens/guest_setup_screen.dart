import 'package:game_kit/firebase/firebase_backend.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/localization/locale_settings.dart';

/// Anonymous authentication alone does not grant room access. The server saves
/// consent and creates a guest profile before AuthGate opens the lobby.
class GuestSetupScreen extends StatefulWidget {
  const GuestSetupScreen({super.key, required this.service, this.onCompleted});

  final OnboardingService service;

  /// 서버가 가입을 마쳤다고 답한 순간 부릅니다. Firestore 알림을 기다리지 않습니다.
  final VoidCallback? onCompleted;

  @override
  State<GuestSetupScreen> createState() => _GuestSetupScreenState();
}

class _GuestSetupScreenState extends State<GuestSetupScreen> {
  /// 이용 통계 저장이 늦어도 이만큼만 기다리고 가입을 보냅니다.
  static const Duration _statisticsWait = Duration(seconds: 2);

  bool _busy = false;
  String? _error;

  Future<void> _start({required bool statistics}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // 선택 동의를 먼저 남겨, 가입이 끝나고 같은 것을 다시 묻지 않게 합니다.
      // 통계 도구가 답하지 않아도 가입은 막지 않습니다.
      await MosigameAnalytics.instance
          .setConsent(
            statistics ? AnalyticsConsent.granted : AnalyticsConsent.denied,
          )
          .timeout(_statisticsWait, onTimeout: () {});
      // 두 버튼 모두 필수 세 항목에 동의하는 버튼입니다.
      await widget.service.completeGuest(
        const SignupConsents(age14: true, terms: true, privacy: true),
      );
      widget.onCompleted?.call();
    } on AuthServiceException catch (error) {
      debugPrint('[guest_setup] 가입 실패: ${error.code}');
      if (error.code == OnboardingService.staleGuestCode) {
        await _restartGuest();
      } else if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (error, stackTrace) {
      // 어떤 오류든 말없이 처음 상태로 돌아가지 않게 합니다.
      debugPrint('[guest_setup] 가입 실패: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _error = _unknownFailure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String get _unknownFailure => GameLocale.select(
    ko: '시작하지 못했어요. 잠시 뒤 다시 눌러 주세요.',
    en: 'Could not start. Please try again shortly.',
    zhHans: '无法开始，请稍后再试。',
    zhHant: '無法開始，請稍後再試。',
  );

  /// 서버에서 지워진 게스트 인증이면 새 게스트로 바꿉니다. 아직 가입 전이라 잃을
  /// 기록이 없습니다. 바뀌면 AuthGate가 이 화면을 새로 만듭니다.
  Future<void> _restartGuest() async {
    try {
      await FirebaseBackend.auth.signOut();
      await FirebaseBackend.auth.signInAnonymously();
    } on FirebaseAuthException catch (error) {
      debugPrint('[guest_setup] 새 게스트 인증 실패: ${error.code}');
      if (mounted) setState(() => _error = _unknownFailure);
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await FirebaseBackend.auth.signOut();
    } on FirebaseAuthException catch (_) {
      if (mounted) {
        setState(
          () => _error = GameLocale.select(
            ko: '로그아웃하지 못했습니다. 다시 시도해주세요.',
            en: 'Could not log out. Try again.',
            zhHans: '无法退出登录，请重试。',
            zhHant: '無法登出，請重試。',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = LocaleSettingsScope.maybeOf(context);
    return Material(
      child: PhoneLobbyPrototype(
        step: PhoneLobbyStep.terms,
        players: const <LobbyPlayerView>[],
        languageCode: settings?.language.name,
        termsBusy: _busy,
        termsError: _error,
        onTermsBack: () => unawaited(_leave()),
        onAgreeTerms: ({required statistics}) =>
            unawaited(_start(statistics: statistics)),
        onLanguage: (option) => unawaited(
          settings?.save(option.language, settings.region) ??
              Future<bool>.value(false),
        ),
      ),
    );
  }
}
