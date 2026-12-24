import 'package:flutter/foundation.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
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

  /// [uid]의 기록을 다시 읽습니다. 계정이 바뀌면 이전 값을 먼저 비웁니다.
  Future<void> refresh(String? uid) async {
    if (_disposed) return;
    final revision = ++_revision;
    if (uid != _uid) {
      _uid = uid;
      value = const LobbyCollection();
    }
    if (uid == null || uid.isEmpty) return;
    try {
      final snapshot = await FirebaseBackend.firestore
          .collection('users')
          .doc(uid)
          .get();
      if (_disposed || revision != _revision) return;
      value = parse(snapshot.data());
    } on Object {
      // 읽지 못하면 마지막 값을 그대로 둡니다. 기본 캐릭터는 늘 쓸 수 있습니다.
    }
  }

  /// `users/{uid}` 문서에서 기록과 모은 캐릭터를 읽습니다.
  static LobbyCollection parse(Map<String, dynamic>? data) => LobbyCollection(
    record: LobbyPlayRecord.fromMap(data?['playStats']),
    unlocked: _ids(data?['unlockedCharacters']),
    owned: _ids(data?['ownedCharacters']),
  );

  static Set<String> _ids(Object? raw) => raw is List
      ? Set<String>.unmodifiable(raw.whereType<String>())
      : const <String>{};

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
