import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_account_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_camera_permission_dialog.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_enter_button.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_collection_session.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_prototype.dart';
import 'package:project00/platform/home/phone/models/room_join_feedback.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/services/camera_settings_service.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';
import 'package:project00/platform/profile/widgets/phone_profile_setup_dialog.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';

/// 시안 휴대폰 화면을 실제 방 입장·프로필에 연결합니다.
///
/// QR은 네모 안의 [PhoneScannerView]가 읽습니다. 읽은 코드와 직접 넣은 방 코드는
/// 같은 [RoomProvider] 입장 흐름을 타고, 프로필·언어는 이 위젯이 저장소에 바로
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
    this.scanMemory,
  });

  /// 마지막으로 쓴 QR입니다. 로비가 다시 그려져도 남도록 바깥이 가집니다.
  final PhoneScanMemory? scanMemory;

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

  /// QR과 방 코드 입장이 함께 쓰는 진행 상태입니다. 입장하기 버튼과 네모 안의
  /// 표시가 모두 이 값을 따릅니다.
  PhoneEnterStatus _enter = PhoneEnterStatus.idle;
  Timer? _enterTimer;

  /// 프로필을 정한 뒤에만 카메라를 켭니다. 처음 온 사람에게 권한 창이 프로필
  /// 창과 겹쳐 뜨지 않게 합니다.
  bool _cameraReady = false;
  bool _profileOpen = false;
  bool _profileRequired = false;
  String? _enterError;
  bool _enterCheckCode = false;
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
    unawaited(_prepareCamera());
    if (widget.requireProfileSetup) {
      _profileOpen = true;
      _profileRequired = true;
    }
  }

  @override
  void dispose() {
    _enterTimer?.cancel();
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

  Future<void> _prepareCamera() async {
    final needsSetup = await PhoneProfileSetup.needsSetup(_user);
    if (mounted && !needsSetup) setState(() => _cameraReady = true);
  }

  /// 카메라 권한을 거절한 사람을 기기 설정으로 보냅니다.
  Future<void> _askCameraPermission() async {
    final open = await showPhoneCameraPermissionDialog(context);
    if (open != true || !mounted) return;
    final opened = await CameraSettingsService.open();
    if (opened || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(PhoneLobbyText.cameraSettingsHint)));
  }

  /// 방 코드를 확인하고 저장된 프로필로 바로 들어갑니다. [source]는 QR과 직접
  /// 입력 중 무엇으로 들어왔는지 통계에 남깁니다.
  Future<void> _join(String rawCode, {String source = 'new_gui_code'}) async {
    if (_entering) return;
    final code = rawCode.trim().toUpperCase();
    if (code.length != 5) return;
    _enterTimer?.cancel();
    setState(() {
      _enter = PhoneEnterStatus.finding;
      _enterError = null;
    });
    final provider = widget.roomProvider;
    final validated = await provider.validateRoomJoin(code);
    if (!mounted) return;
    if (!validated) return _failEnter(provider.errorMessage);
    setState(() => _enter = PhoneEnterStatus.joining);
    final joined = await provider.joinRoom(
      code,
      _nickname,
      characterId: _characterId,
      analyticsSource: source,
    );
    if (!mounted) return;
    if (!joined) return _failEnter(provider.errorMessage);
    setState(() => _enter = PhoneEnterStatus.success);
    // 방 코드 화면은 버튼의 '입장했어요'를 잠깐 보여 준 뒤 넘어갑니다.
    if (_step == PhoneLobbyStep.code &&
        !MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(LobbyEnterButtonSpec.successHold);
      if (!mounted) return;
    }
    await Navigator.of(context).push<void>(
      PhoneFlowRoute<void>(
        builder: (_) => PhoneRoomWaiting(provider: provider),
      ),
    );
    if (!mounted) return;
    setState(() {
      _enter = PhoneEnterStatus.idle;
      _enterError = null;
      _step = PhoneLobbyStep.home;
    });
    // 방에서 놀고 온 사이 기록이나 캐릭터가 바뀌었을 수 있습니다.
    unawaited(_loadProfile());
    widget.onJoinFinished();
  }

  /// 찾거나 들어가는 중이거나 막 들어간 상태입니다. 실패한 뒤에는 바로 다시
  /// 시도할 수 있습니다.
  bool get _entering =>
      _enter != PhoneEnterStatus.idle && _enter != PhoneEnterStatus.error;

  /// 실패를 잠깐 보여 준 뒤 버튼을 되돌립니다. 이유는 코드를 고치거나 다시
  /// 누를 때까지 칸 아래에 남습니다.
  void _failEnter(String? rawMessage) {
    final feedback = roomJoinFeedbackFor(rawMessage);
    setState(() {
      _enter = PhoneEnterStatus.error;
      _enterError = feedback.message;
      _enterCheckCode = feedback.checkCode;
    });
    _enterTimer = Timer(LobbyEnterButtonSpec.errorHold, () {
      if (mounted) setState(() => _enter = PhoneEnterStatus.idle);
    });
  }

  /// 코드를 고치거나 화면을 옮기면 앞의 실패를 지웁니다. 입장 중에는 그대로 둡니다.
  void _clearEnterError() {
    if (_enterError == null && _enter != PhoneEnterStatus.error) return;
    _enterTimer?.cancel();
    setState(() {
      if (_enter == PhoneEnterStatus.error) _enter = PhoneEnterStatus.idle;
      _enterError = null;
    });
  }

  Future<void> _saveProfile(String nickname, String characterId) async {
    final user = _user;
    final ownerUid = user?.uid;
    setState(() {
      _nickname = nickname;
      _characterId = characterId;
      _profileOpen = false;
      _profileRequired = false;
      _cameraReady = true;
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
      enterStatus: widget.busy && _enter == PhoneEnterStatus.idle
          ? PhoneEnterStatus.preparing
          : _enter,
      enterError: _enterError,
      enterCheckCode: _enterCheckCode,
      showProfile: _profileOpen,
      profileRequired: _profileRequired,
      scanner: PhoneScannerView(
        enabled:
            _cameraReady &&
            !_profileRequired &&
            _step == PhoneLobbyStep.home &&
            !_entering &&
            !widget.busy,
        phase: switch (_enter) {
          PhoneEnterStatus.joining ||
          PhoneEnterStatus.success => PhoneScannerPhase.found,
          PhoneEnterStatus.finding => PhoneScannerPhase.joining,
          _ => PhoneScannerPhase.scanning,
        },
        memory: widget.scanMemory,
        onCode: (code) => unawaited(_join(code, source: 'new_gui_qr')),
        onPermissionDenied: () => unawaited(_askCameraPermission()),
      ),
      onOpenCode: () {
        _clearEnterError();
        setState(() => _step = PhoneLobbyStep.code);
      },
      onBackToScan: () {
        _clearEnterError();
        setState(() => _step = PhoneLobbyStep.home);
      },
      onSubmitCode: (code) => unawaited(_join(code)),
      onCodeChanged: _clearEnterError,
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
