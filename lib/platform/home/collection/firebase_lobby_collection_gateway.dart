import 'package:game_kit/firebase/firebase_backend.dart';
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
          .timeout(const Duration(seconds: 8));
      return LobbyCollectionResult.done;
    } on Object {
      return LobbyCollectionResult.failed;
    }
  }
}
