import 'package:flutter/foundation.dart';
import 'package:game_kit/core/time/request_deadline.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

/// 내 플레이 기록과 모은 캐릭터를 `users/{uid}`에서 읽어 화면에 알립니다.
///
/// 읽기만 합니다. `playStats`·`unlockedCharacters`·`ownedCharacters`는 서버만
/// 쓰는 선택 필드이며, 없으면 기록 0과 빈 목록으로 봅니다.
class LobbyCollectionController extends ValueNotifier<LobbyCollection> {
  LobbyCollectionController() : super(const LobbyCollection());

  String? _uid;
  int _revision = 0;
  bool _disposed = false;
  final RequestDeadline _deadline = RequestDeadline();

  /// 서버 답보다 먼저 푼 것으로 보여 준 캐릭터입니다. 늦게 온 예전 기록이 다시
  /// 잠그지 않게 합니다.
  final Set<String> _early = <String>{};

  /// [uid]의 기록을 다시 읽습니다. 계정이 바뀌면 이전 값을 먼저 비웁니다.
  /// 새로 읽어 화면에 알렸으면 true입니다.
  Future<bool> refresh(String? uid) async {
    if (_disposed) return false;
    final revision = ++_revision;
    if (uid != _uid) {
      _uid = uid;
      _early.clear();
      value = const LobbyCollection();
    }
    if (uid == null || uid.isEmpty) return false;
    try {
      final snapshot = await _deadline.wait(
        FirebaseBackend.firestore.collection('users').doc(uid).get(),
        const Duration(seconds: 6),
      );
      if (_disposed || revision != _revision) return false;
      final read = parse(snapshot.data());
      value = read.copyWith(unlocked: {...read.unlocked, ..._early});
      return true;
    } on Object {
      // 읽지 못하면 마지막 값을 그대로 둡니다. 기본 캐릭터는 늘 쓸 수 있습니다.
      return false;
    }
  }

  /// 지금 사람의 기록을 다시 읽습니다.
  Future<void> reload() => refresh(_uid);

  /// 서버에 저장되기 전에 [characterId]를 푼 것으로 먼저 보여 줍니다.
  void showUnlocked(String characterId) {
    if (_disposed) return;
    _early.add(characterId);
    value = value.copyWith(unlocked: {...value.unlocked, characterId});
  }

  /// 해금 요청이 실패했을 때 서버 기록을 확인합니다. 답만 끊겼으면 true이고,
  /// 정말 풀리지 않았으면 다시 잠급니다.
  Future<bool> confirmUnlocked(String characterId) async {
    if (_disposed || !_early.remove(characterId)) return false;
    if (await refresh(_uid)) return value.unlocked.contains(characterId);
    if (!_disposed) {
      value = value.copyWith(
        unlocked: {...value.unlocked}..remove(characterId),
      );
    }
    return false;
  }

  /// `users/{uid}` 문서에서 기록과 모은 캐릭터를 읽습니다.
  static LobbyCollection parse(Map<String, dynamic>? data) => LobbyCollection(
    record: LobbyPlayRecord.fromMap(data?['playStats']),
    unlocked: _ids(data?['unlockedCharacters']),
    owned: _ids(data?['ownedCharacters']),
    games: _ids(data?['ownedGames']),
    giftedGames: switch (data?['giftedGames']) {
      final Map<Object?, Object?> gifts => Set<String>.unmodifiable(
        gifts.keys.whereType<String>(),
      ),
      _ => const <String>{},
    },
    birthday: LobbyBirthday.fromMap(data?['birthday']),
  );

  /// 서버에 저장한 생일을 다시 읽기 전에 먼저 보여 줍니다.
  void showBirthday(LobbyBirthday? birthday) =>
      value = value.copyWith(birthday: () => birthday);

  static Set<String> _ids(Object? raw) => raw is List
      ? Set<String>.unmodifiable(raw.whereType<String>())
      : const <String>{};

  @override
  void dispose() {
    _disposed = true;
    _deadline.cancel();
    super.dispose();
  }
}
