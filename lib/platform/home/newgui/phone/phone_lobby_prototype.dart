import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_consent_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_legal_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_modals.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 휴대폰 시안의 화면 단계입니다.
enum PhoneLobbyStep {
  /// 게스트로 로그인하는 중입니다.
  boot,

  /// 처음 한 번 약관에 동의합니다.
  terms,

  /// 로비입니다. 무엇을 보고 있는지는 [PhoneHomeView]가 정합니다.
  home,
}

/// 시안 그대로의 휴대폰 화면입니다.
class PhoneLobbyPrototype extends StatefulWidget {
  const PhoneLobbyPrototype({
    super.key,
    required this.step,
    this.view = PhoneHomeView.home,
    this.onView,
    this.nickname = '',
    this.characterId = '',
    this.characters = roomCharacters,
    this.languages = LobbyLanguageOption.all,
    this.languageCode,
    this.codeLength = 5,
    this.scanner,
    this.profileRequired = false,
    this.showProfile = false,
    this.profileError,
    this.enterStatus = PhoneEnterStatus.idle,
    this.enterError,
    this.enterCheckCode = false,
    this.onAgreeTerms,
    this.onTermsBack,
    this.termsBusy = false,
    this.termsError,
    this.onSubmitCode,
    this.onCodeChanged,
    this.onLanguage,
    this.onCheckNickname,
    this.onSaveProfile,
    this.onCloseProfile,
    this.onSaveCharacter,
    this.collection = const LobbyCollection(),
    this.games = const <LobbyGameView>[],
    this.characterPrices = const <String, String>{},
    this.actions = const PhoneHomeActions(),
    this.settings,
    this.birthday,
  });

  final PhoneLobbyStep step;

  /// 로비가 지금 보여 주는 것과, 바꿔 달라는 요청입니다.
  final PhoneHomeView view;
  final ValueChanged<PhoneHomeView>? onView;
  final String nickname;
  final String characterId;
  final List<RoomCharacter> characters;
  final List<LobbyLanguageOption> languages;
  final String? languageCode;
  final int codeLength;

  /// 입장 칸이 커졌을 때의 카메라입니다. 이 화면 위에 팝업이 뜨면 [TickerMode]를 꺼서
  /// 카메라도 멈추게 합니다.
  final Widget? scanner;

  /// 프로필을 꼭 정해야 하는지입니다.
  final bool profileRequired;
  final bool showProfile;

  /// 서버가 닉네임을 거절한 까닭입니다. 닉네임 칸 아래에 보여 줍니다.
  final String? profileError;

  /// 방 코드로 입장하는 진행 상태와 실패한 이유입니다.
  final PhoneEnterStatus enterStatus;
  final String? enterError;

  /// 코드가 틀려서 실패했는지입니다.
  final bool enterCheckCode;

  /// 동의하고 시작합니다. [statistics]는 선택인 이용 통계까지 동의했는지입니다.
  final void Function({required bool statistics})? onAgreeTerms;

  /// 약관 화면에서 앞 화면으로 돌아갑니다. 없으면 뒤로 단추를 두지 않습니다.
  final VoidCallback? onTermsBack;

  /// 약관에 동의한 뒤 서버 응답을 기다리는 중인지와 실패한 이유입니다.
  final bool termsBusy;
  final String? termsError;
  final ValueChanged<String>? onSubmitCode;

  /// 코드를 고쳤습니다. 앞의 실패 안내를 지울 때 씁니다.
  final VoidCallback? onCodeChanged;
  final ValueChanged<LobbyLanguageOption>? onLanguage;

  /// 닉네임을 쓸 수 있는지 확인합니다. 쓸 수 없으면 보여 줄 까닭을 돌려주며, 그러면
  /// 다음 단계로 넘어가지 않습니다.
  final Future<String?> Function(String nickname)? onCheckNickname;
  final void Function(
    String nickname,
    String characterId,
    LobbyBirthday? birthday,
  )?
  onSaveProfile;
  final VoidCallback? onCloseProfile;

  /// 로비에서 바꾼 이름과 캐릭터를 저장합니다. 저장하지 못했으면 보여 줄 까닭을
  /// 돌려줍니다.
  final Future<String?> Function(String nickname, String characterId)?
  onSaveCharacter;

  /// 플레이 기록과 모은 캐릭터입니다.
  final LobbyCollection collection;

  /// 로비의 '게임'에 보이는 게임입니다. 내 것이 먼저입니다.
  final List<LobbyGameView> games;
  final Map<String, String> characterPrices;
  final PhoneHomeActions actions;

  /// 설정의 내용입니다.
  final Widget? settings;

  /// 이미 저장된 생일입니다. 프로필 설정 창에 미리 채웁니다.
  final LobbyBirthday? birthday;

  @override
  State<PhoneLobbyPrototype> createState() => _PhoneLobbyPrototypeState();
}

class _PhoneLobbyPrototypeState extends State<PhoneLobbyPrototype> {
  late PhoneLobbyStep _shown = widget.step;
  bool _fading = false;
  bool _languageOpen = false;

  /// 전문을 펼친 약관 항목입니다.
  int? _legalIndex;
  int _profileStep = 1;
  bool _profileTouched = false;

  /// 닉네임을 확인하는 중인지와 쓸 수 없는 까닭입니다.
  bool _nicknameChecking = false;
  String? _nicknameError;
  String _draftNickname = '';
  String _draftCharacter = '';
  late LobbyBirthday? _draftBirthday = widget.birthday;
  final TextEditingController _nickController = TextEditingController();
  final FocusNode _nickFocus = FocusNode();

  /// 약관 항목 순서(나이·이용약관·개인정보)에 맞춘 전문입니다.
  static final Map<int, LegalDocument> _legalDocuments = <int, LegalDocument>{
    1: termsOfService,
    2: privacyPolicy,
  };

  static const Duration _fadeOut = LobbyMotion.swap;
  static const Duration _swap = LobbyMotion.move;

  @override
  void initState() {
    super.initState();
    _draftNickname = widget.nickname;
    _draftCharacter = widget.characterId.isEmpty
        ? widget.characters.first.id
        : widget.characterId;
    _nickController.text = _draftNickname;
  }

  @override
  void didUpdateWidget(PhoneLobbyPrototype oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) _animateTo(widget.step);
    if (oldWidget.enterStatus != widget.enterStatus) {
      final sound = switch (widget.enterStatus) {
        PhoneEnterStatus.finding => AppSounds.send,
        PhoneEnterStatus.error => AppSounds.deny,
        _ => null,
      };
      if (sound != null) SoundEffects.play(context, sound);
    }
    // 창이 떠 있는 동안에는 사람이 적은 이름을 바꾸지 않습니다.
    final untouched = !_profileTouched && _draftNickname.isEmpty;
    if (oldWidget.nickname != widget.nickname &&
        (!widget.showProfile || untouched)) {
      _draftNickname = widget.nickname;
      _nickController.text = widget.nickname;
    }
    if (oldWidget.characterId != widget.characterId) {
      _draftCharacter = widget.characterId;
    }
    final reopened = oldWidget.showProfile != widget.showProfile;
    final rejected =
        widget.profileError != null &&
        oldWidget.profileError != widget.profileError;
    if ((reopened || rejected) && widget.showProfile) {
      _profileStep = 1;
      _profileTouched = false;
      _nicknameError = null;
      _draftNickname = widget.nickname;
      _nickController.text = widget.nickname;
    }
  }

  @override
  void dispose() {
    _nickController.dispose();
    _nickFocus.dispose();
    super.dispose();
  }

  /// 단계가 바뀌면 시안처럼 한 번 어두워졌다가 다음 화면이 나타납니다.
  void _animateTo(PhoneLobbyStep next) {
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _shown = next);
      return;
    }
    setState(() => _fading = true);
    Future<void>.delayed(_swap, () {
      if (!mounted) return;
      setState(() {
        _shown = next;
        _fading = false;
      });
    });
  }

  /// 약관 화면의 뒤로 가기는 열린 창부터 닫습니다.
  void _termsBack() {
    if (_legalIndex != null) {
      setState(() => _legalIndex = null);
    } else if (_languageOpen) {
      setState(() => _languageOpen = false);
    } else if (!widget.termsBusy) {
      widget.onTermsBack?.call();
    }
  }

  /// 닉네임을 적지 않았으면 입력칸으로 돌려보내고, 적었으면 쓸 수 있는지 확인한
  /// 뒤에만 캐릭터 고르기로 넘어갑니다.
  Future<void> _nextProfileStep() async {
    if (_nicknameChecking) return;
    if (!PhoneProfileModal.isValidNickname(_draftNickname)) {
      setState(() => _profileTouched = true);
      _nickFocus.requestFocus();
      return;
    }
    setState(() {
      _nicknameChecking = true;
      _nicknameError = null;
    });
    final error = await widget.onCheckNickname?.call(_draftNickname.trim());
    if (!mounted) return;
    setState(() {
      _nicknameChecking = false;
      _nicknameError = error;
      _profileTouched = false;
      if (error == null) _profileStep = 2;
    });
    if (error == null) {
      SoundEffects.play(context, AppSounds.select);
      _nickFocus.unfocus();
    } else {
      SoundEffects.play(context, AppSounds.deny);
    }
  }

  /// 꼭 정해야 하는 프로필 창이 떠 있는지입니다. 뒤로 가기로도 닫지 못합니다.
  bool get _profileLocked => widget.showProfile && widget.profileRequired;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.onTermsBack == null && !_profileLocked,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_profileLocked) return _termsBack();
        if (_profileStep == 2) setState(() => _profileStep = 1);
      },
      child: _buildScreen(context),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final legal = _legalDocuments[_legalIndex];
    return MosiTapSound(
      child: LobbyCanvas(
        design: LobbyProtoStyle.phoneCanvas,
        builder: (context, metrics) {
          final terms = _shown == PhoneLobbyStep.terms;
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: _fading ? 0 : 1,
                  duration: _fadeOut,
                  child: IgnorePointer(ignoring: _fading, child: _buildStep()),
                ),
              ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: _shown == PhoneLobbyStep.terms,
                  child: _shown == PhoneLobbyStep.terms
                      ? PhoneConsentSheet(
                          busy: widget.termsBusy,
                          errorMessage: widget.termsError,
                          onView: (index) =>
                              setState(() => _legalIndex = index),
                          onAgree: ({required statistics}) =>
                              widget.onAgreeTerms?.call(statistics: statistics),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              // 동의 창이 떠 있어도 언어를 바꾸거나 기존 계정으로 돌아갈 수 있습니다.
              if (terms)
                Positioned(
                  left: metrics.px(20),
                  right: metrics.px(20),
                  top: metrics.px(54),
                  height: metrics.px(48),
                  child: _TermsBar(
                    languageShort: _languageShort,
                    onLanguage: () => setState(() => _languageOpen = true),
                    onBack: widget.onTermsBack == null ? null : _termsBack,
                  ),
                ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: widget.showProfile,
                  child: widget.showProfile
                      ? Padding(
                          // 키보드가 올라오면 창이 그 위 가운데로 올라갑니다.
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.viewInsetsOf(context).bottom,
                          ),
                          child: PhoneProfileModal(
                            step: _profileStep,
                            nickname: _draftNickname,
                            characterId: _draftCharacter,
                            characters: widget.characters,
                            touched: _profileTouched,
                            mustSet: widget.profileRequired,
                            controller: _nickController,
                            focusNode: _nickFocus,
                            checking: _nicknameChecking,
                            nicknameError: _nicknameChecking
                                ? null
                                : _nicknameError ?? widget.profileError,
                            onNickname: (value) => setState(() {
                              _draftNickname = value;
                              _profileTouched = true;
                            }),
                            onCharacter: (character) {
                              if (character.id == _draftCharacter) return;
                              SoundEffects.play(context, AppSounds.pick);
                              setState(() => _draftCharacter = character.id);
                            },
                            onNext: () => unawaited(_nextProfileStep()),
                            onBack: () => setState(() => _profileStep = 1),
                            birthday: _draftBirthday,
                            onBirthday: (value) =>
                                setState(() => _draftBirthday = value),
                            onFinish: () => widget.onSaveProfile?.call(
                              _draftNickname.trim(),
                              _draftCharacter,
                              _draftBirthday,
                            ),
                            onClose: () => widget.onCloseProfile?.call(),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: _languageOpen,
                  child: _languageOpen
                      ? PhoneLanguageSheet(
                          options: widget.languages,
                          selected:
                              widget.languageCode ??
                              widget.languages.first.code,
                          onSelect: (option) {
                            setState(() => _languageOpen = false);
                            SoundEffects.play(context, AppSounds.select);
                            widget.onLanguage?.call(option);
                          },
                          onClose: () => setState(() => _languageOpen = false),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: legal != null,
                  child: legal != null
                      ? PhoneLegalSheet(
                          document: legal,
                          onClose: () => setState(() => _legalIndex = null),
                          onAgree: () => setState(() => _legalIndex = null),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String get _languageShort {
    final code = widget.languageCode;
    for (final option in widget.languages) {
      if (option.code == code) return option.short;
    }
    return widget.languages.first.short;
  }

  Widget? get _scanner {
    final scanner = widget.scanner;
    if (scanner == null) return null;
    final covered = widget.showProfile;
    return TickerMode(enabled: !covered, child: scanner);
  }

  Widget _buildStep() {
    if (_shown == PhoneLobbyStep.boot) return const PhoneBootStep();
    final terms = _shown == PhoneLobbyStep.terms;
    return PhoneHomeStage(
      view: terms ? PhoneHomeView.home : widget.view,
      onView: (view) {
        if (!terms) widget.onView?.call(view);
      },
      nickname: widget.nickname,
      characterId: widget.characterId.isEmpty
          ? widget.characters.first.id
          : widget.characterId,
      characters: widget.characters,
      collection: widget.collection,
      games: widget.games,
      characterPrices: widget.characterPrices,
      actions: widget.actions,
      scanner: _scanner,
      settings: widget.settings,
      codeLength: widget.codeLength,
      enterStatus: widget.enterStatus,
      enterError: widget.enterError,
      enterCheckCode: widget.enterCheckCode,
      onSubmitCode: widget.onSubmitCode,
      onCodeChanged: widget.onCodeChanged,
      onSaveCharacter: widget.onSaveCharacter,
    );
  }
}

/// 약관 화면의 위쪽 줄입니다. 기존 계정으로 돌아가거나 언어를 바꿉니다.
class _TermsBar extends StatelessWidget {
  const _TermsBar({
    required this.languageShort,
    required this.onLanguage,
    this.onBack,
  });

  final String languageShort;
  final VoidCallback onLanguage;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    return Row(
      children: <Widget>[
        if (onBack != null) ...<Widget>[
          LobbyRoundIconButton(
            key: const ValueKey('phone-terms-back'),
            icon: Icons.arrow_back_rounded,
            label: PhoneLobbyText.goBack,
            onPressed: onBack,
          ),
          SizedBox(width: m.px(12)),
        ],
        // 단추 글자가 긴 언어에서는 로고가 남은 폭에 맞춰 작아집니다.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: LobbyBrandMark(height: 26, label: PhoneLobbyText.logoAlt),
          ),
        ),
        SizedBox(width: m.px(8)),
        PhoneLanguageButton(short: languageShort, onPressed: onLanguage),
      ],
    );
  }
}
