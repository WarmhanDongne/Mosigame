import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/platform/auth/legal/signup_terms.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_brand.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_parts.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_consent_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_guide_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_legal_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_modals.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_lobby_steps.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_room_steps.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 휴대폰 시안의 화면 단계입니다.
enum PhoneLobbyStep {
  /// 게스트로 로그인하는 중입니다.
  boot,

  /// 처음 한 번 약관에 동의합니다.
  terms,

  /// QR을 비추는 홈입니다.
  home,

  /// 방 코드를 직접 넣습니다.
  code,

  /// 방에 들어와 태블릿을 기다립니다.
  wait,

  /// 자리 배치를 기다립니다.
  seat;

  bool get inRoom => this == PhoneLobbyStep.wait || this == PhoneLobbyStep.seat;
}

/// 시안 그대로의 휴대폰 화면입니다.
class PhoneLobbyPrototype extends StatefulWidget {
  const PhoneLobbyPrototype({
    super.key,
    required this.step,
    required this.players,
    this.roomCode = '',
    this.watchingGame,
    this.selectedGame,
    this.sideGames = const <LobbyGameView>[],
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
    this.onOpenCode,
    this.onBackToScan,
    this.onSubmitCode,
    this.onCodeChanged,
    this.onLeave,
    this.onLanguage,
    this.onCheckNickname,
    this.onSaveProfile,
    this.onOpenProfile,
    this.onCloseProfile,
    this.onTapWaitCard,
    this.collection,
    this.onOpenChallenges,
    this.onOpenStore,
    this.myGames = const <LobbyGameView>[],
    this.onOpenMyGames,
    this.birthday,
    this.guideGame,
    this.onCloseGuide,
  });

  final PhoneLobbyStep step;
  final List<LobbyPlayerView> players;
  final String roomCode;

  /// 태블릿이 지금 보고 있는 게임입니다.
  final LobbyGameView? watchingGame;

  /// 태블릿이 고른 게임입니다.
  final LobbyGameView? selectedGame;
  final List<LobbyGameView> sideGames;
  final String nickname;
  final String characterId;
  final List<RoomCharacter> characters;
  final List<LobbyLanguageOption> languages;
  final String? languageCode;
  final int codeLength;

  /// 네모 안의 카메라입니다. 이 화면 위에 팝업이 뜨면 [TickerMode]를 꺼서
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
  final VoidCallback? onOpenCode;
  final VoidCallback? onBackToScan;
  final ValueChanged<String>? onSubmitCode;

  /// 코드를 고쳤습니다. 앞의 실패 안내를 지울 때 씁니다.
  final VoidCallback? onCodeChanged;
  final VoidCallback? onLeave;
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
  final VoidCallback? onOpenProfile;
  final VoidCallback? onCloseProfile;
  final VoidCallback? onTapWaitCard;

  /// 플레이 기록과 모은 캐릭터입니다. 있으면 홈에 도전과제 카드를 보여 줍니다.
  final LobbyCollection? collection;
  final VoidCallback? onOpenChallenges;
  final VoidCallback? onOpenStore;

  /// 내가 가진 게임입니다. [onOpenMyGames]가 있으면 홈에 '내 게임' 카드를 둡니다.
  final List<LobbyGameView> myGames;
  final VoidCallback? onOpenMyGames;

  /// 있으면 이 게임의 설명 창을 띄웁니다.
  final LobbyGameView? guideGame;
  final VoidCallback? onCloseGuide;

  /// 이미 저장된 생일입니다. 프로필 설정 창에 미리 채웁니다.
  final LobbyBirthday? birthday;

  @override
  State<PhoneLobbyPrototype> createState() => _PhoneLobbyPrototypeState();
}

class _PhoneLobbyPrototypeState extends State<PhoneLobbyPrototype> {
  late PhoneLobbyStep _shown = widget.step;
  bool _fading = false;
  bool _leaveOpen = false;
  bool _languageOpen = false;

  /// 전문을 펼친 약관 항목입니다.
  int? _legalIndex;
  bool _foundSeat = false;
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
  final FocusNode _codeFocus = FocusNode();
  String _code = '';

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
    _codeFocus.dispose();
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

  bool get _codeLocked =>
      widget.enterStatus == PhoneEnterStatus.finding ||
      widget.enterStatus == PhoneEnterStatus.joining ||
      widget.enterStatus == PhoneEnterStatus.success;

  void _submitCode() {
    if (_code.length < widget.codeLength ||
        widget.enterStatus != PhoneEnterStatus.idle) {
      return;
    }
    widget.onSubmitCode?.call(_code);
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
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: _fading ? 0 : 1,
                  duration: _fadeOut,
                  child: IgnorePointer(
                    ignoring: _fading,
                    child: _buildStep(context, metrics),
                  ),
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
              if (_shown != PhoneLobbyStep.boot)
                Positioned(
                  left: metrics.px(20),
                  right: metrics.px(20),
                  top: metrics.px(54),
                  height: metrics.px(48),
                  child: _TopBar(
                    step: _shown,
                    languageShort: _languageShort,
                    characterAsset: _currentCharacter.assetPath,
                    onLanguage: () => setState(() => _languageOpen = true),
                    onLeave: () => setState(() => _leaveOpen = true),
                    onBack:
                        _shown == PhoneLobbyStep.terms &&
                            widget.onTermsBack != null
                        ? _termsBack
                        : null,
                    onProfile: widget.onOpenProfile,
                    challengeReady: widget.collection?.hasReady ?? false,
                    onChallenges: widget.onOpenChallenges,
                    onStore: widget.onOpenStore,
                  ),
                ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: widget.showProfile,
                  child: widget.showProfile
                      ? PhoneProfileModal(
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
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: widget.guideGame != null,
                  child: switch (widget.guideGame) {
                    null => const SizedBox.shrink(),
                    final game => PhoneGameGuideSheet(
                      game: game,
                      live: true,
                      onClose: () => widget.onCloseGuide?.call(),
                    ),
                  },
                ),
              ),
              Positioned.fill(
                child: LobbyModalPresence(
                  visible: _leaveOpen,
                  child: _leaveOpen
                      ? PhoneLeaveDialog(
                          onStay: () => setState(() => _leaveOpen = false),
                          onLeave: () {
                            setState(() => _leaveOpen = false);
                            widget.onLeave?.call();
                          },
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

  /// 해금·구매 캐릭터는 고르는 목록에 아직 없을 수 있어 전체에서 찾습니다.
  RoomCharacter get _currentCharacter => roomCharacterById(widget.characterId);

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
    final covered = widget.showProfile || _languageOpen || _leaveOpen;
    return TickerMode(enabled: !covered, child: scanner);
  }

  Widget _buildStep(BuildContext context, LobbyMetrics metrics) {
    switch (_shown) {
      case PhoneLobbyStep.boot:
        return const PhoneBootStep();
      case PhoneLobbyStep.terms:
        return PhoneScanStep(onEnterCode: () {});
      case PhoneLobbyStep.home:
        return PhoneScanStep(
          scanner: _scanner,
          message: widget.enterError,
          messageIsError: widget.enterError != null,
          onEnterCode: () => widget.onOpenCode?.call(),
          collection: widget.collection,
          onChallenges: widget.onOpenChallenges,
          myGames: widget.myGames,
          onMyGames: widget.onOpenMyGames,
        );
      case PhoneLobbyStep.code:
        return Stack(
          children: <Widget>[
            PhoneCodeStep(
              code: _code,
              length: widget.codeLength,
              status: widget.enterStatus,
              errorMessage: widget.enterError,
              checkCode: widget.enterCheckCode,
              onBack: () => widget.onBackToScan?.call(),
              onTapBoxes: () => _codeFocus.requestFocus(),
              onEnter: _submitCode,
            ),
            // 글자는 보이지 않는 입력칸이 받고, 위의 칸들이 그려 줍니다.
            Positioned(
              left: 0,
              top: 0,
              width: 1,
              height: 1,
              child: Opacity(
                opacity: 0,
                child: TextField(
                  focusNode: _codeFocus,
                  autofocus: true,
                  maxLength: widget.codeLength,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
                    TextInputFormatter.withFunction(
                      // 찾고 들어가는 동안에는 코드를 바꾸지 못합니다.
                      (oldValue, newValue) => _codeLocked
                          ? oldValue
                          : newValue.copyWith(
                              text: newValue.text.toUpperCase(),
                            ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == _code) return;
                    if (value.length == widget.codeLength) {
                      SoundEffects.play(context, AppSounds.select);
                    }
                    setState(() => _code = value);
                    widget.onCodeChanged?.call();
                  },
                  onSubmitted: (_) => _submitCode(),
                ),
              ),
            ),
          ],
        );
      case PhoneLobbyStep.wait:
        return PhoneWaitStep(
          players: widget.players,
          watching: widget.watchingGame,
          sideGames: widget.sideGames,
          roomCode: widget.roomCode,
          onTapCard: widget.onTapWaitCard,
        );
      case PhoneLobbyStep.seat:
        final game = widget.selectedGame ?? widget.watchingGame;
        if (game == null) return const SizedBox.shrink();
        return PhoneSeatStep(
          game: game,
          players: widget.players,
          found: _foundSeat,
          roomCode: widget.roomCode,
          onFindMe: () => setState(() => _foundSeat = !_foundSeat),
        );
    }
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.step,
    required this.languageShort,
    required this.characterAsset,
    required this.onLanguage,
    required this.onLeave,
    this.onBack,
    required this.onProfile,
    this.challengeReady = false,
    this.onChallenges,
    this.onStore,
  });

  final PhoneLobbyStep step;
  final String languageShort;
  final String characterAsset;
  final VoidCallback onLanguage;
  final VoidCallback onLeave;
  final VoidCallback? onBack;
  final VoidCallback? onProfile;
  final bool challengeReady;
  final VoidCallback? onChallenges;
  final VoidCallback? onStore;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final inRoom = step.inRoom;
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
        // 홈에는 아래에 큰 도전과제 카드가 있어 대기 화면에만 버튼을 둡니다.
        if (step == PhoneLobbyStep.wait && onChallenges != null) ...<Widget>[
          LobbyRoundIconButton(
            key: const ValueKey('phone-lobby-challenges'),
            icon: Icons.emoji_events_outlined,
            label: LobbyChallengeText.title,
            badge: challengeReady,
            onPressed: onChallenges,
          ),
          SizedBox(width: m.px(8)),
        ],
        if ((step == PhoneLobbyStep.home || step == PhoneLobbyStep.wait) &&
            onStore != null) ...<Widget>[
          LobbyRoundIconButton(
            key: const ValueKey('phone-lobby-store'),
            icon: Icons.shopping_bag_outlined,
            label: PhoneStoreText.title,
            onPressed: onStore,
          ),
          SizedBox(width: m.px(8)),
        ],
        if (!inRoom)
          PhoneLanguageButton(short: languageShort, onPressed: onLanguage),
        if (inRoom)
          LobbyPillButton(
            onPressed: onLeave,
            height: 44,
            horizontalPadding: 14,
            background: LobbyProtoStyle.surfaceA(.88),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.logout_rounded,
                  size: m.px(17),
                  color: LobbyProtoStyle.ink,
                ),
                SizedBox(width: m.px(6)),
                MosiText(
                  PhoneLobbyText.leave,
                  style: LobbyProtoStyle.text(m.px(14), locale: locale),
                ),
              ],
            ),
          ),
        if (step == PhoneLobbyStep.home && onProfile != null) ...<Widget>[
          SizedBox(width: m.px(8)),
          MosiPressable(
            onPressed: onProfile,
            semanticLabel: PhoneLobbyText.editProf,
            builder: (context, pressed) => SizedBox(
              width: m.px(44),
              height: m.px(44),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: m.px(44),
                    height: m.px(44),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      image: DecorationImage(
                        image: AssetImage(characterAsset),
                        fit: BoxFit.cover,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: LobbyProtoStyle.surface,
                          spreadRadius: m.px(3),
                        ),
                        BoxShadow(
                          color: LobbyProtoStyle.primaryA(.2),
                          blurRadius: m.px(12),
                          offset: Offset(0, m.px(4)),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: -m.px(5),
                    bottom: -m.px(5),
                    child: Container(
                      width: m.px(20),
                      height: m.px(20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LobbyProtoStyle.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: LobbyProtoStyle.surface,
                          width: m.px(2),
                        ),
                      ),
                      child: Icon(
                        Icons.edit_rounded,
                        size: m.px(11),
                        color: LobbyProtoStyle.surface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
