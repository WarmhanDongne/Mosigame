import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/auth/services/auth_service.dart';
import 'package:project00/platform/home/room/services/player_room_session_store.dart';
import 'package:project00/platform/home/room/services/room_service.dart';

enum ProfileUpdateStatus { idle, saving, failed }

@immutable
class PendingProfileUpdate {
  const PendingProfileUpdate({
    required this.ownerUid,
    required this.nickname,
    required this.nicknameChanged,
    required this.profileCharacterId,
    this.characterChanged = true,
    this.imageBytes,
    this.imageName,
    this.imageType,
  });

  final String? ownerUid;
  final String nickname;
  final bool nicknameChanged;
  final String profileCharacterId;

  /// 닉네임만 바꿀 때는 false입니다. 그러면 [profileCharacterId]를 그대로 보내지
  /// 않고 서버에 저장된 캐릭터를 확인해 유지합니다.
  final bool characterChanged;
  final Uint8List? imageBytes;
  final String? imageName;
  final String? imageType;

  PendingProfileUpdate _with({
    String? nickname,
    bool? nicknameChanged,
    String? profileCharacterId,
    bool? characterChanged,
  }) => PendingProfileUpdate(
    ownerUid: ownerUid,
    nickname: nickname ?? this.nickname,
    nicknameChanged: nicknameChanged ?? this.nicknameChanged,
    profileCharacterId: profileCharacterId ?? this.profileCharacterId,
    characterChanged: characterChanged ?? this.characterChanged,
    imageBytes: imageBytes,
    imageName: imageName,
    imageType: imageType,
  );
}

/// 서버 응답을 기다리는 동안 프로필 초안을 화면에 먼저 반영합니다.
///
/// 단일 controller가 태블릿·휴대폰 머리글과 방 입장 기본 닉네임에 같은 값을
/// 제공해, 저장 직후 화면마다 새 이름과 옛 이름이 섞이지 않게 합니다.
class ProfileUpdateController extends ChangeNotifier {
  ProfileUpdateController._();

  static final ProfileUpdateController instance = ProfileUpdateController._();

  PendingProfileUpdate? _pending;
  ProfileUpdateStatus _status = ProfileUpdateStatus.idle;
  String? _errorMessage;
  Object? _lastError;
  FirebaseAuthService? _lastService;
  Future<void>? _activeSave;

  /// 앞선 저장이 끝나기를 기다리는 저장입니다. 그 사이 여러 번 고르면 마지막
  /// 초안 하나만 보내고, 기다리던 호출은 모두 그 결과를 받습니다.
  Completer<void>? _queuedSave;

  /// 아직 서버에 저장되지 않은 변경입니다. 저장이 끝나기 전에 다른 항목을 바꿔도
  /// 앞서 고른 값이 빠지지 않게 다음 저장에 함께 보냅니다.
  String? _unsavedNickname;
  String? _unsavedCharacterId;
  int? _retryScheduledRevision;
  int _revision = 0;
  final Map<String, String> _characterIds = <String, String>{};
  final Map<String, Future<void>> _loads = <String, Future<void>>{};

  ProfileUpdateStatus get status => _status;
  bool get isSaving => _status == ProfileUpdateStatus.saving;
  bool get hasFailed => _status == ProfileUpdateStatus.failed;
  String? get errorMessage => _errorMessage;

  PendingProfileUpdate? pendingFor(String? uid) {
    final pending = _pending;
    if (pending == null || pending.ownerUid != uid) return null;
    return _withUnsavedChanges(pending);
  }

  String characterIdFor(String? uid) {
    final pending = pendingFor(uid);
    if (pending != null && pending.characterChanged) {
      return pending.profileCharacterId;
    }
    return _characterIds[uid] ??
        pending?.profileCharacterId ??
        defaultRoomCharacterId;
  }

  /// 저장된 캐릭터를 읽어 둡니다. 읽지 못하면 기본 캐릭터로 확정하지 않고 다음에
  /// 부를 때 다시 읽습니다.
  Future<void> ensureLoaded(String? uid) async {
    if (uid == null || uid.isEmpty || _characterIds.containsKey(uid)) return;
    try {
      await _loadCharacterId(uid);
    } on Object catch (error) {
      debugPrint('Profile character load failed: $error');
    }
  }

  Future<void> _loadCharacterId(String uid) =>
      _loads[uid] ??= _readCharacterId(uid).whenComplete(() {
        _loads.remove(uid);
      });

  Future<void> _readCharacterId(String uid) async {
    final raw = await (readCharacterForTest ?? _readStoredCharacter)(uid);
    // 읽는 동안 저장이 끝났으면 방금 저장한 값이 더 최신입니다.
    _characterIds.putIfAbsent(
      uid,
      () => raw is String && isProfileCharacterId(raw)
          ? raw
          : defaultRoomCharacterId,
    );
    notifyListeners();
  }

  static Future<Object?> _readStoredCharacter(String uid) async {
    final snapshot = await FirebaseBackend.firestore
        .collection('users')
        .doc(uid)
        .get();
    return snapshot.data()?['profileCharacterId'];
  }

  /// 프로필을 저장합니다. 앞선 저장이 아직 끝나지 않았으면 끝난 뒤 이어서
  /// 보내고, 돌려준 Future는 이 초안까지 저장돼야 완료됩니다.
  Future<void> save(
    PendingProfileUpdate draft, {
    required FirebaseAuthService service,
  }) {
    if (_pending?.ownerUid != draft.ownerUid) _forgetUnsavedChanges();
    if (draft.nicknameChanged) _unsavedNickname = draft.nickname;
    if (draft.characterChanged) _unsavedCharacterId = draft.profileCharacterId;
    _pending = draft;
    _lastService = service;
    _status = ProfileUpdateStatus.saving;
    _errorMessage = null;
    final revision = ++_revision;
    notifyListeners();

    if (_activeSave == null) return _send(draft, service, revision);
    return (_queuedSave ??= Completer<void>()).future;
  }

  /// [save]와 같지만, 연결이 끊겨 스스로 다시 보내는 동안에도 끝까지 기다립니다.
  ///
  /// 서버가 받으면 끝나고, 거절하거나([shouldAutoRetry]가 아닌 오류) 로그아웃하면
  /// 오류로 끝납니다.
  Future<void> saveUntilDone(
    PendingProfileUpdate draft, {
    required FirebaseAuthService service,
  }) async {
    try {
      return await save(draft, service: service);
    } on Object catch (error) {
      if (!_isRetryable(error)) rethrow;
    }
    final done = Completer<void>();
    void check() {
      if (done.isCompleted) return;
      if (_lastService == null) {
        done.completeError(
          const AuthServiceException('cancelled', _saveFailedMessage),
        );
      } else if (hasFailed && !_isRetryable(_lastError!)) {
        done.completeError(_lastError!);
      } else if (pendingFor(draft.ownerUid) == null) {
        done.complete();
      }
    }

    addListener(check);
    check();
    try {
      await done.future;
    } finally {
      removeListener(check);
    }
  }

  Future<void> _send(
    PendingProfileUpdate draft,
    FirebaseAuthService service,
    int revision,
  ) {
    late final Future<void> operation;
    operation = _attempt(draft, service, revision).whenComplete(() {
      // clear()로 끊긴 저장이면 다음 사용자의 저장을 건드리지 않습니다.
      if (!identical(_activeSave, operation)) return;
      _activeSave = null;
      _sendQueued();
    });
    return _activeSave = operation;
  }

  void _sendQueued() {
    final queued = _queuedSave;
    final draft = _pending;
    final service = _lastService;
    if (queued == null || draft == null || service == null) return;
    _queuedSave = null;
    queued.complete(_send(draft, service, _revision));
  }

  Future<void> _attempt(
    PendingProfileUpdate draft,
    FirebaseAuthService service,
    int revision,
  ) async {
    final requested = _withUnsavedChanges(draft);
    try {
      final saved = await _persist(requested, service);
      final uid = saved.ownerUid;
      if (uid != null && uid.isNotEmpty) {
        _characterIds[uid] = saved.profileCharacterId;
      }
      _settleChanges(requested);
      if (revision != _revision) return;
      _pending = null;
      _status = ProfileUpdateStatus.idle;
      _errorMessage = null;
      notifyListeners();
    } on Object catch (error) {
      // 서버가 거절한 값은 다음 저장에 다시 섞어 보내지 않습니다.
      if (!_isRetryable(error)) _settleChanges(requested);
      if (revision == _revision) {
        _status = ProfileUpdateStatus.failed;
        _lastError = error;
        // 거절된 이름과 캐릭터를 계속 보여 주지 않고 저장된 값으로 되돌립니다.
        if (!_isRetryable(error)) _pending = null;
        _errorMessage = error is AuthServiceException
            ? error.message
            : _saveFailedMessage;
        notifyListeners();
        _scheduleAutomaticRetry(revision, error);
      }
      rethrow;
    }
  }

  static const _saveFailedMessage = '프로필을 저장하지 못했습니다.';

  PendingProfileUpdate _withUnsavedChanges(PendingProfileUpdate draft) =>
      draft._with(
        nickname: draft.nicknameChanged ? null : _unsavedNickname,
        nicknameChanged: draft.nicknameChanged || _unsavedNickname != null,
        profileCharacterId: draft.characterChanged ? null : _unsavedCharacterId,
        characterChanged: draft.characterChanged || _unsavedCharacterId != null,
      );

  void _settleChanges(PendingProfileUpdate sent) {
    if (_pending?.ownerUid != sent.ownerUid) return;
    if (sent.nicknameChanged && _unsavedNickname == sent.nickname) {
      _unsavedNickname = null;
    }
    if (sent.characterChanged &&
        _unsavedCharacterId == sent.profileCharacterId) {
      _unsavedCharacterId = null;
    }
  }

  void _forgetUnsavedChanges() {
    _unsavedNickname = null;
    _unsavedCharacterId = null;
  }

  /// 네트워크가 잠깐 끊긴 경우에는 사용자가 버튼을 누르지 않아도 복구될 때까지
  /// 간격을 늘려 가며 재시도합니다. 중복 실행을 막기 위해 한 번의 프로필
  /// 초안에는 하나의 루프만 유지하고, 새 초안 저장이나 [clear]가 시작되면 이전
  /// 루프는 무효화됩니다.
  bool shouldAutoRetry(Object error) => _isRetryable(error);

  void _scheduleAutomaticRetry(int revision, Object error) {
    if (!_isRetryable(error) || _retryScheduledRevision == revision) return;
    _retryScheduledRevision = revision;
    unawaited(_retryUntilSuccess(revision));
  }

  Future<void> _retryUntilSuccess(int revision) async {
    const delays = <Duration>[
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 16),
      Duration(seconds: 30),
    ];
    var attempt = 0;
    try {
      while (revision == _revision && _pending != null) {
        if (_status != ProfileUpdateStatus.saving) {
          _status = ProfileUpdateStatus.saving;
          notifyListeners();
        }
        await Future<void>.delayed(delays[attempt.clamp(0, delays.length - 1)]);
        if (revision != _revision) return;
        final draft = _pending;
        final service = _lastService;
        if (draft == null || service == null || _activeSave != null) return;
        try {
          // 같은 revision으로 보내야 실패해도 이 루프의 간격이 이어집니다.
          await _send(draft, service, revision);
          return;
        } catch (error) {
          if (revision != _revision || !_isRetryable(error)) return;
          attempt++;
        }
      }
    } finally {
      if (_retryScheduledRevision == revision) {
        _retryScheduledRevision = null;
      }
    }
  }

  bool _isRetryable(Object error) {
    if (error is! AuthServiceException) return true;
    return switch (error.code) {
      'aborted' ||
      'deadline-exceeded' ||
      'internal' ||
      'network-request-failed' ||
      'resource-exhausted' ||
      'timeout' ||
      'unavailable' => true,
      _ => false,
    };
  }

  void clear() {
    _revision++;
    _pending = null;
    _status = ProfileUpdateStatus.idle;
    _errorMessage = null;
    _lastService = null;
    _activeSave = null;
    _retryScheduledRevision = null;
    _forgetUnsavedChanges();
    final queued = _queuedSave;
    _queuedSave = null;
    queued?.completeError(
      const AuthServiceException('cancelled', _saveFailedMessage),
    );
    notifyListeners();
  }

  /// 닉네임만 바꾸는 초안에 저장된 캐릭터를 채웁니다. 서버는 닉네임과 캐릭터를
  /// 함께 저장하므로, 확인하지 못한 채 기본 캐릭터를 보내면 원래 캐릭터를
  /// 덮어씁니다. 그래서 읽지 못하면 저장도 실패로 돌려 다시 시도하게 합니다.
  Future<PendingProfileUpdate> _withStoredCharacter(
    PendingProfileUpdate draft,
  ) async {
    final uid = draft.ownerUid;
    if (draft.characterChanged || uid == null || uid.isEmpty) return draft;
    if (!_characterIds.containsKey(uid)) {
      try {
        await _loadCharacterId(uid);
      } on FirebaseException catch (error) {
        throw AuthServiceException(error.code, _saveFailedMessage);
      }
    }
    return draft._with(profileCharacterId: _characterIds[uid]);
  }

  /// 서버에 저장하고 실제로 보낸 초안을 돌려줍니다.
  Future<PendingProfileUpdate> _persist(
    PendingProfileUpdate requested,
    FirebaseAuthService service,
  ) async {
    final draft = await _withStoredCharacter(requested);
    await service.updateProfile(
      nickname: draft.nickname,
      nicknameChanged: draft.nicknameChanged,
      profileCharacterId: draft.profileCharacterId,
    );

    // 방에 참가 중인 휴대폰은 로컬 세션을 기준으로 같은 공개 프로필을
    // 참가자 노드에도 즉시 반영합니다. 이 실패가 계정 프로필 저장 자체를
    // 되돌리지는 않지만, 다음 방 구독 갱신으로 최종 상태를 맞춥니다.
    try {
      final session = await PlayerRoomSessionStore.instance.load();
      final uid = FirebaseBackend.auth.currentUser?.uid;
      if (session != null && uid != null && session.uid == uid) {
        await RoomService().updateRoomPlayerProfile(
          session.roomCode,
          draft.nickname,
          characterId: draft.profileCharacterId,
        );
        await PlayerRoomSessionStore.instance.save(
          uid: uid,
          roomCode: session.roomCode,
          nickname: draft.nickname,
          characterId: draft.profileCharacterId,
        );
      }
    } catch (error) {
      debugPrint('Active room profile sync failed: $error');
    }
    return draft;
  }

  /// 테스트에서 저장된 캐릭터를 읽는 부분만 바꿔 끼웁니다.
  @visibleForTesting
  Future<Object?> Function(String uid)? readCharacterForTest;

  @visibleForTesting
  void resetForTest() {
    readCharacterForTest = null;
    _characterIds.clear();
    _loads.clear();
    clear();
  }
}
