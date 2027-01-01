import 'package:cloud_functions/cloud_functions.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

/// 도전과제 해금을 서버에 연결한 구현입니다.
///
/// 구매와 결제 요청은 스토어 결제가 붙기 전까지 '준비 중'으로 둡니다
/// (`docs/engineering/PURCHASE_FOUNDATION.md`).
final class FirebaseLobbyCollectionGateway
    extends DisabledLobbyCollectionGateway {
  const FirebaseLobbyCollectionGateway();

  @override
  Future<LobbyCollectionResult> claim(LobbyChallenge challenge) async {
    try {
      await FirebaseBackend.functions
          .httpsCallable('claimChallengeCharacter')
          .call<void>({'challenge': challenge.name})
          .timeout(FirebaseBackend.requestTimeout);
      return LobbyCollectionResult.done;
    } on Object {
      return LobbyCollectionResult.failed;
    }
  }

  @override
  Future<LobbyBirthdaySave> saveBirthday(LobbyBirthday? birthday) async {
    try {
      await FirebaseBackend.functions
          .httpsCallable('saveUserBirthday')
          .call<void>({'birthday': birthday?.toMap()})
          .timeout(FirebaseBackend.requestTimeout);
      return LobbyBirthdaySave.done;
    } on FirebaseFunctionsException catch (error) {
      final details = error.details;
      return details is Map && details['reason'] == 'birthdayLocked'
          ? LobbyBirthdaySave.locked
          : LobbyBirthdaySave.failed;
    } on Object {
      return LobbyBirthdaySave.failed;
    }
  }

  /// 답을 못 받고 다시 불러도 서버가 같은 선물을 돌려줍니다.
  @override
  Future<LobbyBirthdayGift?> claimBirthdayGift() async {
    try {
      final result = await FirebaseBackend.functions
          .httpsCallable('claimBirthdayGift')
          .call<Map<Object?, Object?>>()
          .timeout(const Duration(seconds: 10));
      return switch (result.data['status']) {
        'gift' || 'already' => LobbyBirthdayGift(
          gameId: result.data['gameId'] as String?,
        ),
        'guest' => const LobbyBirthdayGift(needsAccount: true),
        'allOwned' => const LobbyBirthdayGift(),
        _ => null,
      };
    } on Object {
      return null;
    }
  }
}
