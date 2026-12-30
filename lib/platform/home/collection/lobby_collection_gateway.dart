import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

/// 캐릭터 해금·구매와 결제 요청을 화면에서 분리하는 경계입니다.
///
/// 실제 구현은 서버가 기록·영수증을 확인한 뒤에만 [LobbyCollectionResult.done]을
/// 돌려줘야 합니다. 화면은 해금이나 소유권을 직접 쓰지 않습니다.
abstract interface class LobbyCollectionGateway {
  /// 목표를 이룬 도전과제의 캐릭터를 풉니다.
  Future<LobbyCollectionResult> claim(LobbyChallenge challenge);

  Future<LobbyCollectionResult> buyCharacter(String characterId);

  Future<LobbyCollectionResult> buyGame(String gameId);

  /// 생일을 적거나 바꾸거나(null이면) 지웁니다.
  Future<LobbyBirthdaySave> saveBirthday(LobbyBirthday? birthday);

  /// 생일 선물을 받습니다. 생일이 아니거나 서버에 닿지 못하면 null입니다.
  Future<LobbyBirthdayGift?> claimBirthdayGift();

  /// 방에 있는 한 사람의 휴대폰으로 게임 결제를 부탁합니다.
  /// 구독을 끊으면 요청을 거둡니다.
  Stream<LobbyPayRequestStatus> requestPayment({
    required String gameId,
    required String payerUid,
  });
}

/// 서버 해금 기록과 결제가 연결되기 전의 기본 구현입니다.
///
/// 아무것도 저장하지 않고 '아직 준비 중'만 알립니다. 현재 제품 정책인 비과금을
/// 코드로 고정합니다(`docs/engineering/PURCHASE_FOUNDATION.md`).
base class DisabledLobbyCollectionGateway implements LobbyCollectionGateway {
  const DisabledLobbyCollectionGateway();

  @override
  Future<LobbyCollectionResult> claim(LobbyChallenge challenge) async =>
      LobbyCollectionResult.unavailable;

  @override
  Future<LobbyCollectionResult> buyCharacter(String characterId) async =>
      LobbyCollectionResult.unavailable;

  @override
  Future<LobbyBirthdaySave> saveBirthday(LobbyBirthday? birthday) async =>
      LobbyBirthdaySave.failed;

  @override
  Future<LobbyBirthdayGift?> claimBirthdayGift() async => null;

  @override
  Future<LobbyCollectionResult> buyGame(String gameId) async =>
      LobbyCollectionResult.unavailable;

  @override
  Stream<LobbyPayRequestStatus> requestPayment({
    required String gameId,
    required String payerUid,
  }) => Stream<LobbyPayRequestStatus>.value(LobbyPayRequestStatus.unavailable);
}
