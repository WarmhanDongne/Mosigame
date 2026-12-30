// [game_flow_copy.dart] 는 여러 게임이 함께 사용하는 게임의 공통 단계·안내·종료 흐름을 정의하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Copy] : 게임의 공통 단계·안내·종료 흐름을 정의함
//
// 즉, 각 게임이 같은 화면 전환 규칙과 예외 처리를 공유하기 위해 필요한 파일이다.

import 'package:game_kit/localization/game_locale.dart';

/// 여러 게임에서 같은 의미로 사용하는 기본 화면 문구입니다.
abstract final class GameFlowCopy {
  static const gameStart = 'GAME START';
  static const preparingGame = '';
  static const insufficientPlayers = '인원 부족으로 게임을 종료합니다';

  /// 결과 화면에서 참가자가 나가 다시 시작할 수 없게 되어 서버가 방을
  /// 대기실로 되돌렸을 때 태블릿이 잠시 보여 주는 문구입니다(#365).
  static const insufficientPlayersReturnToLobby = '인원 부족으로 로비로 이동합니다';
  static const interruptionVoteExpired = '계속 진행 동의를 얻지 못해 게임을 종료합니다';
  static const gameFinished = '게임이 종료되었습니다.';
  static const authenticationRequired = '게임에 참여하려면 사용자 인증이 필요합니다.';
  static const gameOpenFailed = '게임을 열 수 없습니다.';
  static const leaveFailed = '게임에서 퇴장하지 못했습니다.';
  static const waitingForGameData = '게임 준비를 기다리는 중...';
  static const leaveGame = '게임과 그룹 나가기';

  //=======================인원 부족 즉시 종료 (C-11)==============================
  /// 남은 인원이 부족할 때 60초 카운트다운을 기다리지 않고 끝내는 버튼입니다.
  /// 휴대폰과 태블릿이 같은 문구를 씁니다.
  static const interruptionFinishNow = '게임 종료하기';
  static const interruptionFinishNowCancel = '취소';
  static const interruptionFinishNowAccept = '종료';
  static const interruptionFinishNowFailed = '게임을 종료하지 못했습니다.';

  //=======================자리 배치 중 참가자 변경 (C-13)==============================
  /// 자리 배치·역할 구성 중 참가자가 바뀌어 준비를 처음부터 다시 해야 합니다.
  ///
  /// 낡은 배치를 유지하면 서버가 좌석 저장을 거부하므로(UID 집합 일치 검사)
  /// 진행자에게는 원인을 알 수 없는 실패로 보입니다.
  static const seatingRosterChanged = '참가자가 변경되어 자리 배치를 다시 진행해주세요.';

  /// 휴대폰 결과 화면에서 다음 버튼이 태블릿에 있음을 알립니다.
  static String get resultButtonsOnTablet => GameLocale.select(
    ko: '다시 하기와 로비로 나가기는\n태블릿에서 눌러 주세요',
    en: 'Use the tablet to play again\nor go back to the lobby',
    zhHans: '请在平板上选择\n再来一局或返回大厅',
    zhHant: '請在平板上選擇\n再來一局或返回大廳',
  );

  static String round(int value) => 'ROUND $value';

  /// 즉시 종료 확인 문구입니다.
  ///
  /// 이탈자가 60초 안에 돌아오면 서버가 중단을 취소하고 게임이 그대로
  /// 이어집니다(직접 나간 경우도 마찬가지입니다). 그 기회를 없애는 조작이므로
  /// 남은 시간을 알려 주고 사람이 판단하게 합니다.
  static String interruptionFinishNowConfirm(String nickname, int seconds) =>
      '지금 종료하면 $nickname가 돌아올 수 있는 $seconds초가 사라집니다. 종료할까요?';
}
