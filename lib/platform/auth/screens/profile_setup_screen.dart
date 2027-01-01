import 'package:game_kit/firebase/firebase_backend.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:image_picker/image_picker.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/auth/widgets/signup_terms_view.dart';
import 'package:project00/platform/auth/services/onboarding_service.dart';
import 'package:project00/platform/auth/widgets/register_step_two.dart';
import 'package:project00/platform/auth/models/nickname_policy.dart';
import 'package:project00/platform/auth/widgets/auth_design.dart';
import 'package:project00/platform/auth/widgets/auth_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/profile/widgets/profile_character_sheet.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    this.authService,
    this.onboardingService,
    this.imagePicker,
    this.consentStore,
    this.passwordFirst = false,
  });

  final FirebaseAuthService? authService;
  final OnboardingService? onboardingService;
  final ImagePicker? imagePicker;

  /// 약관 동의를 보관하는 곳입니다. 이메일 가입은 첫 단계에서 이미 동의해
  /// 여기 남아 있고, Google·Apple 가입은 이 화면에서 처음 동의합니다.
  final SignupConsentStore? consentStore;
  final bool passwordFirst;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late final OnboardingService _onboardingService;
  late final SignupConsentStore _consentStore;

  /// 가입을 마칠 때 서버에 함께 보낼 약관 동의입니다.
  SignupConsents? _consents;
  bool _checkingConsent = true;
  final _nicknameController = TextEditingController();
  String _profileCharacterId = defaultRoomCharacterId;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _onboardingService = widget.onboardingService ?? OnboardingService();
    _consentStore = widget.consentStore ?? SignupConsentStore();
    unawaited(_loadConsents());
    _nicknameController.text =
        FirebaseBackend.auth.currentUser?.displayName ?? '';
  }

  Future<void> _loadConsents() async {
    final consents = await _consentStore.read();
    if (!mounted) return;
    setState(() {
      _consents = consents;
      _checkingConsent = false;
    });
  }

  Future<void> _agreeToTerms(SignupConsents consents) async {
    await _consentStore.save(consents);
    if (!mounted) return;
    setState(() => _consents = consents);
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileCharacter() async {
    final picked = await showProfileCharacterSheet(
      context,
      currentId: _profileCharacterId,
    );
    if (picked != null && mounted) {
      setState(() => _profileCharacterId = picked);
    }
  }

  Future<void> _completeProfile() async {
    if (_isSaving) return;
    final nickname = _nicknameController.text.trim();
    final length = nickname.runes.length;
    if (length < nicknameMinLength || length > nicknameMaxLength) {
      setState(
        () => _errorMessage = GameLocale.select(
          ko: '닉네임은 $nicknameMinLength자 이상 $nicknameMaxLength자 이하로 입력해주세요.',
          en: 'Use $nicknameMinLength–$nicknameMaxLength characters for your nickname.',
          zhHans: '昵称需为 $nicknameMinLength–$nicknameMaxLength 个字符。',
          zhHant: '暱稱需為 $nicknameMinLength–$nicknameMaxLength 個字元。',
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await _onboardingService.completeProfile(
        nickname: nickname,
        profileCharacterId: _profileCharacterId,
        consents: _consents,
      );
      // 서버에 기록됐으니 기기에 남긴 동의는 지웁니다.
      await _consentStore.clear();
    } on AuthServiceException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _requestBack() async {
    if (_isSaving) return;
    final shouldLeave = await showMosiLeaveDialog(
      context,
      title: GameLocale.select(
        ko: '프로필 설정을 중단할까요?',
        en: 'Stop setting up your profile?',
        zhHans: '要暂停设置个人资料吗？',
        zhHant: '要暫停設定個人資料嗎？',
      ),
      message: GameLocale.select(
        ko: '다음에 로그인하면 프로필 설정부터 이어서 할 수 있어요.',
        en: 'You can continue profile setup the next time you sign in.',
        zhHans: '下次登录时可继续设置个人资料。',
        zhHant: '下次登入時可繼續設定個人資料。',
      ),
    );
    if (shouldLeave != true) return;
    await _consentStore.clear();
    await FirebaseBackend.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isSaving;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_requestBack());
      },
      child: MosiAuthScaffold(
        child: Builder(
          builder: (context) {
            final m = LobbyMetrics.of(context);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MosiAuthHeader(
                  title: AuthText.createTitle,
                  onBack: () => unawaited(_requestBack()),
                  steps: widget.passwordFirst
                      ? passwordSignupSteps
                      : signupSteps,
                  stepIndex: _consents == null ? 0 : 3,
                ),
                SizedBox(height: m.px(12)),
                if (_checkingConsent)
                  SizedBox(height: m.px(120))
                else if (_consents == null)
                  // Google·Apple 가입은 이메일 단계가 없어 여기서 처음 동의를
                  // 받습니다.
                  SignupTermsView(
                    onAgreed: (consents) => unawaited(_agreeToTerms(consents)),
                  )
                else ...<Widget>[
                  RegisterStepTwo(
                    nicknameController: _nicknameController,
                    isLoading: isBusy,
                    profileCharacterId: _profileCharacterId,
                    onPickProfileCharacter: _pickProfileCharacter,
                    onSubmitted: _completeProfile,
                  ),
                  if (_errorMessage case final message?) ...<Widget>[
                    SizedBox(height: m.px(10)),
                    MosiNotice(message: message),
                  ],
                  SizedBox(height: m.px(18)),
                  PhonePrimaryButton(
                    key: const Key('profile-setup-complete-button'),
                    label: GameLocale.select(
                      ko: '가입 완료',
                      en: 'Finish sign-up',
                      zhHans: '完成注册',
                      zhHant: '完成註冊',
                    ),
                    busy: _isSaving,
                    onPressed: isBusy ? null : _completeProfile,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
