// [timing.dart] 는 ELEVEN 클라이언트 연출 시간을 모아 두는 파일이다.
//
// 계약 6절의 시험용 값이었고, S5-0b(2026-11-25)에서 docs/design/eleven/motion.md
// 프로토타입 흐름 기준으로 바꿨다. 각 값은 shared/noir/noir_motion.dart의 시점에서
// 계산한다. 서버 제출 제한(60초)은 서버 계약이라 여기에 두지 않고, 서버가 내려준
// `turnDeadlineAt`만 사용한다. 연출 시간은 서버 deadline을 늦추지 않는다(계약 3절).
//
// S5-0b 변경 기록(이전 → 현재, 근거):
// - roundResult 2000ms → 3200ms, drawReveal 600ms → 4700ms, roundIntro 800ms → 1400ms,
//   submit 300ms → 350ms (docs/design/eleven/motion.md 프로토타입).
//
// v2 새 UI 변경(2026-11-29, #248, 모션 키트 v2):
// - roundResult 3200ms → 2100ms: 라운드 결과 연출(04) 0.6–2.1s 끝. 다음 라운드 칸 이동(05)은
//   새 `firstSubmit`에서 겹쳐 그린다.
// - roundResult 2100ms → 2950ms(2026-11-29 카드 모으기 결과 연출): 카드가 제자리로 돌아와 사라진 뒤
//   다음 라운드를 요청한다(T07/T08-N-D k2 73.75%). 클라이언트 연출 시간만 바뀌고 서버 규칙은 그대로다.
// - drawReveal 4700ms → 1830ms: 두 칸 뒤집힘 0.4s + 딤 0.2s + '선공' 팝 0.13s + 유지 0.9s + 아웃 0.2s(06).
// - submit·roundIntro·finalWin 삭제: 옛 토스트 연출 전용이었다.

// ========================[ import ]==========================
import 'package:game_eleven/shared/noir/noir_motion.dart';

// ============================================================

abstract final class ElevenTiming {
  /// 태블릿 라운드 결과(T07/T08) 진입부터 `complete_phase`까지.
  static const roundResult = ElevenV2NextRoundMotion.resultEnd;

  /// 선공 뽑기 공개(T03-F4·T03-F4-D) 진입부터 `complete_phase`까지.
  static final drawReveal =
      ElevenV2DrawMotion.flip +
      ElevenV2DrawMotion.firstDimIn +
      ElevenV2DrawMotion.firstPop +
      ElevenV2DrawMotion.firstHold +
      ElevenV2DrawMotion.firstOut;

  /// 태블릿이 마감 뒤 `timeout_turn`을 보내기까지의 여유(계약 5절 "약 1초").
  static const controllerTimeoutGrace = Duration(seconds: 1);

  /// 승부 없이 끝난 뒤(퇴장·수동 종료·인원 부족) 태블릿이 안내를 보여 주고
  /// 게임 화면을 닫기까지의 시간. 파이널콜 태블릿과 같은 1초.
  static const closingRouteDelay = Duration(seconds: 1);

  /// 휴대폰 예비 `timeout_turn` 여유. 태블릿이 먼저 처리하도록 더 늦게 보낸다.
  static const playerTimeoutGrace = Duration(seconds: 3);
}
