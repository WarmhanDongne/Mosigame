/// 서버 `functions/src/yut/game.ts`와 같은 시간입니다.
abstract final class YutTiming {
  /// 한 번의 던지기·선택·말 옮기기 시간입니다(`YUT_TURN_MS`).
  static const turn = Duration(seconds: 30);

  /// 흔들기 시작하고 이 시간까지 화면에 5·4·3·2·1을 셉니다.
  static const countdown = Duration(seconds: 5);

  /// 이 시간을 넘게 흔들거나 누르면 낙입니다(`YUT_FALL_MS`).
  static const fall = Duration(seconds: 6);

  /// 이보다 짧은 움직임은 던지려고 흔든 것으로 보지 않습니다.
  static const minShake = Duration(milliseconds: 500);

  /// 흔들기를 멈췄다고 보는 시간입니다.
  static const shakeStop = Duration(milliseconds: 480);

  /// 태블릿에서 윷이 날아와 결과가 보일 때까지입니다. 휴대폰은 그동안 결과를 가립니다.
  static const reveal = Duration(milliseconds: 4600);

  /// 낙이 나서 윷이 판 밖으로 나갈 때까지입니다.
  static const fallReveal = Duration(milliseconds: 3200);

  /// 마감이 지난 뒤 태블릿이 시간 초과를 보내기까지 두는 여유입니다.
  static const timeoutGrace = Duration(milliseconds: 400);

  /// 시간 초과를 보냈는데 차례가 그대로일 때 다시 보내는 간격과 횟수입니다.
  static const timeoutRetry = Duration(seconds: 1);
  static const timeoutAttempts = 4;
}
