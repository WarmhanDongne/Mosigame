// [timing.dart] 는 ELEVEN 클라이언트 연출 시간을 모아 두는 파일이다.
//
// 서버 제출 제한(60초)은 서버 계약이라 여기에 두지 않고, 서버가 내려준 `turnDeadlineAt`만
// 사용한다. 연출 시간은 서버 deadline을 늦추지 않는다(계약 3절). 화면 연출의 시간은
// shared/noir/noir_motion.dart의 ElevenDeskMotion·ElevenRoomMotion이 가진다.

import 'package:game_kit/core/time/server_clock.dart';

abstract final class ElevenTiming {
  /// 시작한 지 이보다 오래된 판에 들어오면 막 시작한 판으로 보지 않는다(재접속).
  static const freshStart = Duration(seconds: 15);

  /// 막 시작한 판인지. 두 기기가 시작 인트로를 틀지 정할 때 쓴다. 서버 시각을 아직 모르면 막
  /// 시작한 것으로 본다.
  static bool justStarted(int? startedAt) =>
      startedAt == null ||
      !ServerClock.hasSynced ||
      ServerClock.nowMillis() - startedAt < freshStart.inMilliseconds;

  /// 태블릿이 마감 뒤 `timeout_turn`을 보내기까지의 여유(계약 5절 "약 1초").
  static const controllerTimeoutGrace = Duration(seconds: 1);

  /// 승부 없이 끝난 뒤(퇴장·수동 종료·인원 부족) 태블릿이 안내를 보여 주고
  /// 게임 화면을 닫기까지의 시간. 파이널콜 태블릿과 같은 1초.
  static const closingRouteDelay = Duration(seconds: 1);

  /// 휴대폰 예비 `timeout_turn` 여유. 태블릿이 먼저 처리하도록 더 늦게 보낸다.
  static const playerTimeoutGrace = Duration(seconds: 3);
}
