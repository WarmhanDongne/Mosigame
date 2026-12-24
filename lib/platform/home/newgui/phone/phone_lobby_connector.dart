import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_account_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/phone_join_scanner.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/profile/widgets/phone_profile_setup_dialog.dart';

/// 시안 휴대폰 화면을 실제 방 입장·프로필에 연결합니다.
///
/// 카메라로 QR을 읽는 일은 이미 검증된 [PhoneJoinScanner]가 맡고, 방 코드
/// 입력과 프로필·언어는 이 위젯이 [RoomProvider]와 프로필 저장소에 바로
/// 연결합니다.
class NewGuiPhoneLobby extends StatefulWidget {
  const NewGuiPhoneLobby({
    super.key,
    required this.gameCatalog,
    required this.roomProvider,
    required this.onJoinFinished,
    this.busy = false,
    this.authService,
    this.requireProfileSetup = false,
    this.onProfileSetupDone,
  });

  /// 처음 들어온 사람이라 프로필(닉네임 → 캐릭터)을 정해야 합니다. 켜지면
  /// 닫을 수 없는 두 단계 설정 창을 띄웁니다.
  final bool requireProfileSetup;
  final VoidCallback? onProfileSetupDone;

  final GameCatalog gameCatalog;
  final RoomProvider roomProvider;

  /// 대기실에서 돌아왔을 때 알립니다.
  final VoidCallback onJoinFinished;
  final bool busy;
  final FirebaseAuthService? authService;

  @override
  State<NewGuiPhoneLobby> createState() => _NewGuiPhoneLobbyState();
}

class _NewGuiPhoneLobbyState extends State<NewGuiPhoneLobby> {
  late final FirebaseAuthService _auth =
      widget.authService ?? FirebaseAuthService();
  PhoneLobbyStep _step = PhoneLobbyStep.home;
  bool _joining = false;
  bool _profileOpen = false;
  bool _profileRequired = false;
  String? _message;
  bool _messageIsError = false;
  String _nickname = '';
  String _characterId = defaultRoomCharacterId;
  late final PhoneCollectionSession _collection = PhoneCollectionSession(
    authService: widget.authService,
  );

  @override
  void initState() {
    super.initState();
    _collection.collection.addListener(_onCollection);
    unawaited(_loadProfile());
    if (widget.requireProfileSetup) {
      _profileOpen = true;
      _profileRequired = true;
    }
  }

  @override
  void dispose() {
    _collection.collection.removeListener(_onCollection);
    _collection.dispose();
    super.dispose();
  }

  void _onCollection() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(NewGuiPhoneLobby oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requireProfileSetup && !oldWidget.requireProfileSetup) {
      setState(() {
        _profileOpen = true;
        _profileRequired = true;
      });
    }
  }

  /// 오른쪽 위 얼굴을 눌렀습니다. 프로필을 아직 정하지 않았으면 두 단계
  /// 설정 창을, 이미 정했으면 아래에서 올라오는 '내 정보' 시트를 엽니다.
  Future<void> _openProfile() async {
    final needsSetup = await PhoneProfileSetup.needsSetup(_user);
    if (!mounted) return;
    if (needsSetup) {
      setState(() => _profileOpen = true);
      return;
    }
    await showPhoneAccountSheet(
      context,
      authService: _auth,
      characters: _collection.collection.value.selectable,
    );
    if (mounted) await _loadProfile();
  }

  User? get _user {
    try {
      return FirebaseBackend.auth.currentUser;
    } on Object {
      // Preview·위젯 테스트처럼 Firebase가 없는 환경입니다.
      return null;
    }
  }

  /// 저장된 닉네임과 캐릭터를 읽어 화면에 보여 줍니다.
  Future<void> _loadProfile() async {
    final user = _user;
    unawaited(_collection.collection.refresh(user?.uid));
    final updates = ProfileUpdateController.instance;
    await updates.ensureLoaded(user?.uid);
    if (!mounted) return;
    setState(() {
      _nickname = _resolveNickname(user, updates);
      _characterId = updates.characterIdFor(user?.uid);
    });
  }

  String _resolveNickname(User? user, ProfileUpdateController updates) {
    final pending = updates.pendingFor(user?.uid)?.nickname.trim();
    if (pending != null && pending.isNotEmpty) return pending;
    final displayName = user?.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = user?.email?.split('@').first.trim();
    if (email != null && email.isNotEmpty) return email;
    return GameLocale.select(
      ko: '사용자',
      en: 'Player',
      zhHans: '玩家',
      zhHant: '玩家',
    );
  }

  void _onCharacterUsed(String characterId) {
    if (mounted) setState(() => _characterId = characterId);
  }

  void _openChallenges() => unawaited(
    _collection.openChallenges(
      context,
      uid: _user?.uid,
      nickname: _nickname,
      onUsed: _onCharacterUsed,
    ),
  );

  void _openStore() => unawaited(
    _collection.openStore(
      context,
      uid: _user?.uid,
      nickname: _nickname,
      onUsed: _onCharacterUsed,
    ),
  );

  Future<void> _openScanner() async {
    await Navigator.of(context).push<void>(
      PhoneFlowRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(
            child: PhoneJoinScanner(
              gameCatalog: widget.gameCatalog,
              busy: widget.busy,
              onJoinFinished: widget.onJoinFinished,
            ),
          ),
        ),
      ),
    );
    if (mounted) widget.onJoinFinished();
  }

  /// 방 코드를 확인하고 저장된 프로필로 바로 들어갑니다.
  Future<void> _join(String rawCode) async {
    if (_joining) return;
    final code = rawCode.trim().toUpperCase();
    if (code.length != 5) return;
    setState(() {
      _joining = true;
      _message = null;
      _messageIsError = false;
    });
    final provider = widget.roomProvider;
    final validated = await provider.validateRoomJoin(code);
    if (!mounted) return;
    if (!validated) {
      setState(() {
        _joining = false;
        _message = roomJoinFeedbackFor(provider.errorMessage).message;
        _messageIsError = true;
      });
      return;
    }
    final joined = await provider.joinRoom(
      code,
      _nickname,
      characterId: _characterId,
      analyticsSource: 'new_gui_code',
    );
    if (!mounted) return;
    if (!joined) {
      setState(() {
        _joining = false;
        _message = roomJoinFeedbackFor(provider.errorMessage).message;
        _messageIsError = true;
      });
      return;
    }
    setState(() => _joining = false);
    await Navigator.of(context).push<void>(
      PhoneFlowRoute<void>(
        builder: (_) => PhoneRoomWaiting(provider: provider),
      ),
    );
    if (!mounted) return;
    setState(() {
      _step = PhoneLobbyStep.home;
      _message = null;
    });
    // 방에서 놀고 온 사이 기록이나 캐릭터가 바뀌었을 수 있습니다.
    unawaited(_loadProfile());
    widget.onJoinFinished();
  }

  Future<void> _saveProfile(String nickname, String characterId) async {
    final user = _user;
    final ownerUid = user?.uid;
    setState(() {
      _nickname = nickname;
      _characterId = characterId;
      _profileOpen = false;
      _profileRequired = false;
    });
    widget.onProfileSetupDone?.call();
    if (ownerUid == null || ownerUid.isEmpty) return;
    final draft = PendingProfileUpdate(
      ownerUid: ownerUid,
      nickname: nickname,
      nicknameChanged: true,
      profileCharacterId: characterId,
    );
    await ProfileUpdateController.instance.save(draft, service: _auth);
    await PhoneProfileSetup.markDone(ownerUid);
    unawaited(user?.reload().catchError((_) {}) ?? Future<void>.value());
  }

  @override
  Widget build(BuildContext context) {
    final settings = LocaleSettingsScope.maybeOf(context);
    return PhoneLobbyPrototype(
      step: _step,
      players: const <LobbyPlayerView>[],
      nickname: _nickname,
      characterId: _characterId,
      languageCode: settings?.language.name,
      joining: _joining || widget.busy,
      codeMessage: _message,
      codeMessageIsError: _messageIsError,
      showProfile: _profileOpen,
      profileRequired: _profileRequired,
      onScan: () => unawaited(_openScanner()),
      onOpenCode: () => setState(() {
        _step = PhoneLobbyStep.code;
        _message = null;
      }),
      onBackToScan: () => setState(() {
        _step = PhoneLobbyStep.home;
        _message = null;
      }),
      onSubmitCode: (code) => unawaited(_join(code)),
      collection: _collection.collection.value,
      onOpenChallenges: _openChallenges,
      onOpenStore: _openStore,
      onOpenProfile: () => unawaited(_openProfile()),
      onCloseProfile: () {
        if (!_profileRequired) setState(() => _profileOpen = false);
      },
      onSaveProfile: (nickname, characterId) =>
          unawaited(_saveProfile(nickname, characterId)),
      onLanguage: (option) => unawaited(
        settings?.save(option.language, settings.region) ??
            Future<bool>.value(false),
      ),
    );
  }
}
