// [tutorial_progress_remote.dart] 는 튜토리얼 완료 기록을 서버에 저장하고 읽는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [TutorialProgressRemote] : 계정별 완료 버전의 서버 저장소
//
// 즉, 완료 여부 판단([TutorialSeenStore])이 저장 위치를 모르게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:game_kit/firebase/firebase_backend.dart';

// ============================================================

abstract interface class TutorialProgressRemote {
  /// 저장된 완료 버전입니다. 기록이 없으면 0입니다.
  Future<int> readVersion(String uid, String progressId);

  /// 예전 앱이 Realtime Database에 남긴 완료 버전입니다. 없으면 0입니다.
  Future<int> readLegacyVersion(String uid, String progressId);

  /// 더 높은 버전일 때만 저장합니다.
  Future<void> writeVersion(
    String uid,
    String progressId, {
    required int version,
    required String source,
  });
}

/// 계정 기록은 Firestore의 `tutorialProgress/{uid}/games/{progressId}`에 둡니다.
///
/// Realtime Database에는 방과 게임 상태만 남깁니다. 그곳의 옛 기록
/// (`tutorialProgress/{uid}/{progressId}`)은 읽기만 하고, 읽은 값은
/// [TutorialSeenStore]가 Firestore로 옮깁니다.
class FirebaseTutorialProgressRemote implements TutorialProgressRemote {
  const FirebaseTutorialProgressRemote();

  DocumentReference<Map<String, dynamic>> _ref(String uid, String progressId) =>
      FirebaseBackend.firestore
          .collection('tutorialProgress')
          .doc(uid)
          .collection('games')
          .doc(progressId);

  @override
  Future<int> readVersion(String uid, String progressId) async =>
      _version((await _ref(uid, progressId).get()).data());

  @override
  Future<int> readLegacyVersion(String uid, String progressId) async =>
      _version(
        (await FirebaseBackend.database
                .ref('tutorialProgress/$uid/$progressId')
                .get())
            .value,
      );

  @override
  Future<void> writeVersion(
    String uid,
    String progressId, {
    required int version,
    required String source,
  }) => FirebaseBackend.firestore.runTransaction((transaction) async {
    final ref = _ref(uid, progressId);
    if (_version((await transaction.get(ref)).data()) >= version) return;
    transaction.set(ref, {
      'version': version,
      'completedAt': FieldValue.serverTimestamp(),
      'source': source,
    });
  });

  static int _version(Object? value) => switch (value) {
    {'version': final num version} => version.toInt(),
    _ => 0,
  };
}
