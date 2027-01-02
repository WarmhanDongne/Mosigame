import 'dart:async';

import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_games_pane.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_home_stage.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_settings_pane.dart';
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
import 'package:project00/platform/profile/services/phone_profile_setup.dart';
import 'package:project00/platform/theme/lobby_enter_button_tokens.dart';
import 'package:project00/platform/theme/lobby_phone_tokens.dart';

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
    this.readUser,
    this.collection,
  });

  /// 테스트에서 Firebase 대신 쓸 계정과 기록입니다.
  final User? Function()? readUser;
  final PhoneCollectionSession? collection;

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
  PhoneHomeView _view = PhoneHomeView.home;

  /// QR과 방 코드 입장이 함께 쓰는 진행 상태입니다. 입장하기 버튼과 카메라 위
  /// 표시가 모두 이 값을 따릅니다.
  PhoneEnterStatus _enter = PhoneEnterStatus.idle;
  Timer? _enterTimer;

  bool _profileOpen = false;
  bool _profileRequired = false;

  /// 처음 정하는 닉네임입니다. 빈칸에서 시작하고, 정하다 앱을 껐으면 그때 적은
  /// 이름부터 이어서 보여 줍니다.
  String _setupNickname = '';

  /// 서버가 내 것으로 잡아 준 닉네임입니다. 그대로 두면 다시 확인하지 않습니다.
  String? _reservedNickname;

  /// 처음 정한 프로필입니다. 서버가 받을 때까지 화면은 이 값을 보여 줍니다.
  PhoneProfileDraft? _setupDraft;
  String? _setupError;
  bool _sendingSetup = false;
  String? _enterError;
  bool _enterCheckCode = false;
  String _nickname = '';
  String _characterId = defaultRoomCharacterId;
  late final PhoneCollectionSession _collection =
      widget.collection ??
      PhoneCollectionSession(authService: widget.authService);
  bool _loadStarted = false;

  @override
  void initState() {
    super.initState();
    // 서버를 읽기 전에 방에 들어가도 이름이 비지 않게, 기기에 있는 이름부터 씁니다.
    _nickname = _resolveNickname(_user, ProfileUpdateController.instance);
    _characterId = ProfileUpdateController.instance.characterIdFor(_user?.uid);
    _collection.collection.addListener(_onCollection);
    _collection.games.addListener(_onCollection);
    if (widget.requireProfileSetup) _openSetup();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 게임 이름에 쓸 언어는 initState에서 읽을 수 없어 여기서 한 번만 시작합니다.
    if (_loadStarted) return;
    _loadStarted = true;
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _enterTimer?.cancel();
    _collection.collection.removeListener(_onCollection);
    _collection.games.removeListener(_onCollection);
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
      setState(_openSetup);
    }
  }

  /// 두 단계 설정 창을 엽니다. 다 정할 때까지 닫을 수 없습니다.
  void _openSetup() {
    _profileOpen = true;
    _profileRequired = true;
    if (_setupNickname.isEmpty) unawaited(_resumeNickname());
  }

  Future<void> _resumeNickname() async {
    final user = _user;
    if (user == null) return;
    final nickname = await PhoneProfileSetup.unfinishedNickname(user.uid);
    if (!mounted || nickname.isEmpty || _setupNickname.isNotEmpty) return;
    setState(() => _setupNickname = nickname);
  }

  /// '다음'을 눌렀을 때 다른 사람이 쓰는 닉네임인지 서버에 확인합니다. 쓸 수 있으면
  /// 서버가 바로 내 것으로 잡아 두고, 아니면 보여 줄 까닭을 돌려줍니다.
  Future<String?> _checkNickname(String nickname) async {
    _setupNickname = nickname;
    final user = _user;
    if (user == null || nickname == _reservedNickname) return null;
    await PhoneProfileSetup.begin(user.uid, nickname);
    try {
      await _auth.updateProfile(
        nickname: nickname,
        nicknameChanged: true,
        profileCharacterId: _characterId,
      );
      _reservedNickname = nickname;
      return null;
    } on Object catch (error) {
      return _setupMessage(error);
    }
  }

  String _setupMessage(Object error) {
    if (error is! AuthServiceException ||
        ProfileUpdateController.instance.shouldAutoRetry(error)) {
      return PhoneNicknameText.unreachable;
    }
    return error.code == 'already-exists'
        ? PhoneNicknameText.taken
        : error.message.localized;
  }

  /// 로비가 보여 주는 것을 바꿉니다. 프로필을 아직 정하지 않은 사람이 내 캐릭터를
  /// 누르면 두 단계 설정 창을 엽니다.
  Future<void> _show(PhoneHomeView view) async {
    _clearEnterError();
    if (view == PhoneHomeView.character &&
        await PhoneProfileSetup.needsSetup(_user)) {
      if (mounted) setState(_openSetup);
      return;
    }
    if (!mounted) return;
    setState(() => _view = view);
    if (view.isList) {
      unawaited(_collection.collection.refresh(_user?.uid));
    }
    if (view == PhoneHomeView.games) {
      _collection.loadGames(Localizations.maybeLocaleOf(context));
    }
  }

  /// 로비에서 바꾼 이름과 캐릭터를 저장합니다. 저장하지 못했으면 이름 칸 위에
  /// 보여 줄 까닭을 돌려줍니다.
  Future<String?> _saveCharacter(String nickname, String characterId) async {
    final updates = ProfileUpdateController.instance;
    final nicknameChanged = nickname != _nickname;
    final characterChanged = characterId != _characterId;
    if (!nicknameChanged && !characterChanged) return null;
    try {
      await updates.save(
        PendingProfileUpdate(
          ownerUid: _user?.uid,
          nickname: nickname,
          nicknameChanged: nicknameChanged,
          profileCharacterId: characterId,
          characterChanged: characterChanged,
        ),
        service: _auth,
      );
      if (!mounted) return null;
      setState(() {
        _nickname = nickname;
        // 닉네임만 바꿨으면 서버에 있던 캐릭터가 그대로 남아 있습니다.
        _characterId = updates.characterIdFor(_user?.uid);
      });
      MosiAlert.show(context, PhoneAccountText.saved, kind: MosiAlertKind.done);
      return null;
    } on Object catch (error) {
      if (!mounted) return null;
      // 연결이 끊긴 것이면 뒤에서 계속 다시 보냅니다. 그동안 화면도 새 값을 씁니다.
      if (updates.shouldAutoRetry(error)) {
        setState(() {
          _nickname = nickname;
          _characterId = characterId;
        });
        MosiAlert.show(
          context,
          PhoneAccountText.saveLater,
          kind: MosiAlertKind.unstable,
        );
        return null;
      }
      return error is AuthServiceException
          ? error.message.localized
          : PhoneAccountText.saveFailed;
    }
  }

  LobbyBirthday? get _birthday =>
      _setupDraft?.birthday ?? _collection.collection.value.birthday;

  User? get _user {
    if (widget.readUser case final read?) return read();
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
    final collected = _collection.collection.refresh(user?.uid);
    _collection.loadGames(Localizations.maybeLocaleOf(context));
    final updates = ProfileUpdateController.instance;
    final draft = user == null
        ? null
        : await PhoneProfileSetup.pending(user.uid);
    final unsaved = draft?.profileSaved ?? true ? null : draft;
    // 서버가 아직 모르는 프로필이면 서버에서 읽을 것이 없습니다.
    if (unsaved == null) await updates.ensureLoaded(user?.uid);
    if (!mounted) return;
    setState(() {
      _setupDraft = draft;
      _nickname = unsaved?.nickname ?? _resolveNickname(user, updates);
      _characterId = unsaved?.characterId ?? updates.characterIdFor(user?.uid);
    });
    // 지난번에 서버까지 가지 못한 설정이 있으면 이어서 보냅니다.
    if (user != null && draft != null) unawaited(_sendSetup(user, draft));
    await collected;
    await _celebrate();
  }

  /// 생일 축하는 홈에 있고 다른 창이 없을 때만 띄웁니다.
  Future<void> _celebrate() async {
    if (!mounted ||
        _view != PhoneHomeView.home ||
        _profileOpen ||
        _entering ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    await _collection.celebrate(
      context,
      uid: _user?.uid,
      guest: _user?.isAnonymous ?? true,
      nickname: _nickname,
      characterId: _characterId,
    );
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

  /// 카메라 권한을 거절한 사람을 기기 설정으로 보냅니다.
  Future<void> _askCameraPermission() async {
    final open = await showPhoneCameraPermissionDialog(context);
    if (open != true || !mounted) return;
    final opened = await CameraSettingsService.open();
    if (opened || !mounted) return;
    MosiAlert.show(
      context,
      PhoneLobbyText.cameraSettingsHint,
      kind: MosiAlertKind.failed,
    );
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
    // 입장 칸이 화면을 가득 채운 뒤 같은 색의 방 화면으로 이어집니다.
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(PhoneLobbySpec.fly);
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
      _view = PhoneHomeView.home;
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

  Future<void> _saveProfile(
    String nickname,
    String characterId,
    LobbyBirthday? birthday,
  ) async {
    final user = _user;
    final draft = PhoneProfileDraft(
      nickname: nickname,
      characterId: characterId,
      birthday: birthday,
    );
    setState(() {
      _nickname = nickname;
      _characterId = characterId;
      _setupDraft = draft;
      _setupError = null;
      _profileOpen = false;
      _profileRequired = false;
    });
    widget.onProfileSetupDone?.call();
    if (user == null) return;
    // 서버를 기다리지 않고 먼저 기기에 적습니다. 그래야 저장이 늦거나 끊겨도 이미
    // 정한 프로필을 다시 묻지 않습니다.
    await PhoneProfileSetup.remember(user.uid, draft);
    await _sendSetup(user, draft);
  }

  /// 처음 정한 프로필과 생일을 서버로 보냅니다. 연결이 끊기면 다시 보내고, 앱을
  /// 껐다 켜도 [_loadProfile]이 이어서 보냅니다.
  Future<void> _sendSetup(User user, PhoneProfileDraft draft) async {
    if (_sendingSetup) return;
    _sendingSetup = true;
    try {
      if (!draft.profileSaved) {
        await ProfileUpdateController.instance.saveUntilDone(
          PendingProfileUpdate(
            ownerUid: user.uid,
            nickname: draft.nickname,
            nicknameChanged: true,
            profileCharacterId: draft.characterId,
          ),
          service: _auth,
        );
        await PhoneProfileSetup.remember(user.uid, draft.onlyBirthday);
        unawaited(user.reload().catchError((_) {}));
      }
      await _sendBirthday(user.uid, draft.birthday);
    } on AuthServiceException catch (error) {
      // 로그아웃으로 끊긴 저장은 다음에 이어서 보냅니다.
      if (error.code == 'cancelled') return;
      await PhoneProfileSetup.reject(user.uid);
      if (!mounted) return;
      setState(() {
        _setupDraft = null;
        _setupError = _setupMessage(error);
        _setupNickname = draft.nickname;
        _reservedNickname = null;
        _openSetup();
      });
    } on Object catch (error) {
      debugPrint('처음 정한 프로필을 보내지 못했습니다: $error');
    } finally {
      _sendingSetup = false;
    }
  }

  /// 생일은 선택이라 저장하지 못해도 시작을 막지 않고 알리기만 합니다.
  Future<void> _sendBirthday(String uid, LobbyBirthday? birthday) async {
    final saved = birthday == null
        ? LobbyBirthdaySave.done
        : await _collection.saveBirthday(birthday);
    // 닿지 못한 생일은 남겨 두고 다음에 홈으로 돌아왔을 때 다시 보냅니다.
    if (saved != LobbyBirthdaySave.failed) await PhoneProfileSetup.finish(uid);
    if (!mounted) return;
    if (saved != LobbyBirthdaySave.failed) setState(() => _setupDraft = null);
    if (birthday == null) return;
    if (saved == LobbyBirthdaySave.done) return _celebrate();
    MosiAlert.show(
      context,
      LobbyBirthdayText.failed,
      kind: MosiAlertKind.failed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = LocaleSettingsScope.maybeOf(context);
    final uid = _user?.uid;
    return PhoneLobbyPrototype(
      step: PhoneLobbyStep.home,
      view: _view,
      onView: (view) => unawaited(_show(view)),
      nickname: _profileRequired ? _setupNickname : _nickname,
      characterId: _characterId,
      characters: _collection.collection.value.selectable,
      languageCode: settings?.language.name,
      enterStatus: widget.busy && _enter == PhoneEnterStatus.idle
          ? PhoneEnterStatus.preparing
          : _enter,
      enterError: _enterError,
      enterCheckCode: _enterCheckCode,
      showProfile: _profileOpen,
      profileError: _setupError,
      profileRequired: _profileRequired,
      scanner: PhoneScannerView(
        // 카메라는 입장을 눌렀을 때만 켭니다.
        enabled:
            !_profileRequired &&
            _view == PhoneHomeView.scan &&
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
      onSubmitCode: (code) => unawaited(_join(code)),
      onCodeChanged: _clearEnterError,
      onSaveCharacter: _saveCharacter,
      collection: _collection.collection.value,
      games: PhoneMyGames(
        _collection.collection.value,
        _collection.games.value,
      ).all,
      actions: _collection.actions(
        uid: uid,
        nickname: _nickname,
        onUsed: _onCharacterUsed,
      ),
      settings: PhoneSettingsPane(
        authService: _auth,
        readUser: widget.readUser,
        languageCode: settings?.language.name,
        onLanguage: (option) => _saveLanguage(settings, option),
        birthday: _birthday,
        onSaveBirthday: uid == null ? null : _collection.saveBirthday,
      ),
      onCloseProfile: () {
        if (!_profileRequired) setState(() => _profileOpen = false);
      },
      onCheckNickname: _checkNickname,
      onSaveProfile: (nickname, characterId, birthday) =>
          unawaited(_saveProfile(nickname, characterId, birthday)),
      birthday: _birthday,
      onLanguage: (option) => _saveLanguage(settings, option),
    );
  }

  void _saveLanguage(LocaleSettings? settings, LobbyLanguageOption option) =>
      unawaited(
        settings?.save(option.language, settings.region) ??
            Future<bool>.value(false),
      );
}
