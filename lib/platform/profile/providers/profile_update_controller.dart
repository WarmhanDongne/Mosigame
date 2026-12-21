import 'dart:async';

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
    this.imageBytes,
    this.imageName,
    this.imageType,
  });

  final String? ownerUid;
  final String nickname;
  final bool nicknameChanged;
  final String profileCharacterId;
  final Uint8List? imageBytes;
  final String? imageName;
  final String? imageType;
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
  FirebaseAuthService? _lastService;
  Future<void>? _activeSave;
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
    return pending?.ownerUid == uid ? pending : null;
  }

  String characterIdFor(String? uid) {
    final pending = pendingFor(uid);
    return pending?.profileCharacterId ??
        _characterIds[uid] ??
        defaultRoomCharacterId;
  }

  Future<void> ensureLoaded(String? uid) {
    if (uid == null || uid.isEmpty || _characterIds.containsKey(uid)) {
      return Future<void>.value();
    }
    return _loads[uid] ??= _loadCharacterId(uid);
  }

  Future<void> _loadCharacterId(String uid) async {
    try {
      final snapshot = await FirebaseBackend.firestore
          .collection('users')
          .doc(uid)
          .get();
      final raw = snapshot.data()?['profileCharacterId'];
      if (raw is String &&
          roomCharacters.any((character) => character.id == raw)) {
        _characterIds[uid] = raw;
      } else {
        _characterIds[uid] = defaultRoomCharacterId;
      }
      notifyListeners();
    } catch (_) {
      _characterIds[uid] = defaultRoomCharacterId;
    } finally {
      _loads.remove(uid);
    }
  }

  Future<void> save(
    PendingProfileUpdate draft, {
    required FirebaseAuthService service,
  }) {
    final active = _activeSave;
    if (active != null) return active;

    _pending = draft;
    _lastService = service;
    _status = ProfileUpdateStatus.saving;
    _errorMessage = null;
    final revision = ++_revision;
    notifyListeners();

    late final Future<void> operation;
    operation = _persist(draft, service)
        .then(
          (_) {
            if (revision != _revision) return;
            final uid = draft.ownerUid;
            if (uid != null && uid.isNotEmpty) {
              _characterIds[uid] = draft.profileCharacterId;
            }
            _pending = null;
            _status = ProfileUpdateStatus.idle;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (revision == _revision) {
              _status = ProfileUpdateStatus.failed;
              _errorMessage = error is AuthServiceException
                  ? error.message
                  : '프로필을 저장하지 못했습니다.';
              notifyListeners();
              _scheduleAutomaticRetry(revision, error);
            }
            Error.throwWithStackTrace(error, stackTrace);
          },
        )
        .whenComplete(() {
          if (identical(_activeSave, operation)) _activeSave = null;
        });
    _activeSave = operation;
    return operation;
  }

  Future<void>? retry() {
    final draft = _pending;
    final service = _lastService;
    if (draft == null || service == null || _activeSave != null) return null;
    return save(draft, service: service);
  }

  /// 네트워크가 잠깐 끊긴 경우에는 사용자가 버튼을 누르지 않아도 복구될 때까지
  /// 재시도합니다. 중복 실행을 막기 위해 한 번의 프로필 초안에는 하나의 루프만
  /// 유지하고, 새 초안 저장이나 [clear]가 시작되면 이전 루프는 무효화됩니다.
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
        if (revision != _revision || _pending == null) return;
        final operation = retry();
        if (operation == null) return;
        try {
          await operation;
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
    notifyListeners();
  }

  Future<void> _persist(
    PendingProfileUpdate draft,
    FirebaseAuthService service,
  ) async {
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
  }

  @visibleForTesting
  void resetForTest() => clear();
}
