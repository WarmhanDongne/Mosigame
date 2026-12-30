/// 서버 `functions/src/yut/game.ts`와 같은 시간입니다.
abstract final class YutTiming {
  /// 한 번의 던지기·선택·말 옮기기 시간입니다(`YUT_TURN_MS`).
  static const turn = Duration(seconds: 30);

  /// 흔들기 시작하고 이 시간까지 화면에 3·2·1을 셉니다.
  static const countdown = Duration(seconds: 3);

  /// 이 시간을 넘게 흔들거나 누르면 낙입니다(`YUT_FALL_MS`).
  static const fall = Duration(seconds: 3);

  /// 이보다 짧은 움직임은 던지려고 흔든 것으로 보지 않습니다.
  static const minShake = Duration(milliseconds: 500);

  /// 흔들기를 멈췄다고 보는 시간입니다.
  static const shakeStop = Duration(milliseconds: 480);

  /// 태블릿에서 윷이 날아와 결과가 보일 때까지입니다. 휴대폰은 그동안 결과를 가립니다.
  static const reveal = Duration(milliseconds: 4600);

  /// 낙이 나서 윷이 판 밖으로 나갈 때까지입니다.
  static const fallReveal = Duration(milliseconds: 3200);

  /// 말이 천국·지옥 칸까지 걸어가서 태블릿 장면이 끝날 때까지입니다.
  static const fateReveal = Duration(milliseconds: 5000);
}
