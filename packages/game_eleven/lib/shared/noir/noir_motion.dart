// [noir_motion.dart] 는 ELEVEN 시안 A 연출의 시작 시점·길이·곡선 상수 파일이다.
//
// - [Package] : ELEVEN
// - [Design] : docs/design/eleven/motion.md (MotionKitNoir 확정값 우선, S5-0b 결정 1–9)
//
// 공통 규칙(MotionKit 칸 10 원문):
// - 튐 곡선 cubic-bezier(.3,1.3,.6,1), 튐 폭 1.02–1.04배. 퇴장과 색 변화는 ease-out.
// - 기본 길이: 등장 0.3초 · 퇴장 0.2초.
// - 실제 앱에서는 상태가 바뀔 때 한 번만 재생. 재접속하면 애니메이션 없이 최종 상태.
// - 동작 줄이기 설정이면 이동·확대·흔들림 없이 색과 투명도만.
// - 진동은 차례 전환 때 1회만.
//
// 시점(`...At`)은 그 연출이 시작된 순간 기준 ms다. 프로토타입 한 바퀴의 대기 시간은
// 실제 게임 시간이 아니므로 연출 자체의 길이만 옮긴다(README 한계).

// ========================[ import ]==========================
import 'package:flutter/animation.dart';

// ============================================================

/// CSS 곡선을 Flutter [Cubic]으로 옮긴 값입니다.
abstract final class ElevenCurves {
  /// 튐 `cubic-bezier(.3,1.3,.6,1)`.
  static const bounce = Cubic(0.3, 1.3, 0.6, 1);

  /// CSS `ease-out` `cubic-bezier(0,0,.58,1)`. 퇴장·색 변화.
  static const easeOut = Cubic(0, 0, 0.58, 1);

  /// CSS `ease` `cubic-bezier(.25,.1,.25,1)`.
  static const ease = Cubic(0.25, 0.1, 0.25, 1);

  /// 왕관 낙하 `cubic-bezier(.5,0,1,1)`.
  static const fall = Cubic(0.5, 0, 1, 1);

  /// 선형. 시간 바와 프로토타입 키프레임 사이 보간.
  static const linear = Cubic(0, 0, 1, 1);
}

/// 9 게임 승패: 토스트가 끝난 뒤 왕관이 떨어지며 1회 튐 + 조각 6개, 진 쪽은 3px
/// 가라앉고 어두워짐. 진동 없음(`kNCrown`·`kNSp1-6`·`kNPillW`·`kNPillL`).
abstract final class ElevenGameEndMotion {
  /// 왕관(연출 시작 = 왕관 시작): 35ms 동안 나타나며 420ms 낙하(70px 위 → 0),
  /// 175ms 10px 튀어오름, 175ms 복귀.
  static const crownAppear = Duration(milliseconds: 35);
  static const crownFall = Duration(milliseconds: 420);
  static const crownFallFrom = -70.0;
  static const crownFallCurve = ElevenCurves.fall;
  static const crownBounceUp = Duration(milliseconds: 175);
  static const crownBounceDown = Duration(milliseconds: 175);
  static const crownBounceHeight = -10.0;
  static const crownBounceCurve = ElevenCurves.ease;

  /// 조각: 왕관 시작 490ms 뒤 출발해 980ms 동안 퍼지며 사라짐. 그중 처음 140ms에 나타난다.
  static const sparkDelay = Duration(milliseconds: 490);
  static const sparkFadeIn = Duration(milliseconds: 140);
  static const sparkTravel = Duration(milliseconds: 980);
  static const sparkCurve = ElevenCurves.ease;

  /// 조각 6개의 끝 위치(px)와 회전(도). 크림·빨강을 번갈아 쓴다.
  static const sparks = [
    (Offset(-44, -26), 160.0),
    (Offset(44, -26), -160.0),
    (Offset(-30, -46), 120.0),
    (Offset(30, -46), -120.0),
    (Offset(-50, 4), 90.0),
    (Offset(50, 4), -90.0),
  ];

  /// pill 연출은 왕관 시작 35ms 뒤 시작한다.
  static const pillDelay = Duration(milliseconds: 35);

  /// 승리 pill: 0.9배 → 1배, 385ms 튐.
  static const winPillFrom = 0.9;
  static const winPill = Duration(milliseconds: 385);
  static const winPillCurve = ElevenCurves.bounce;

  /// 패배 pill: 385ms 나타난 뒤 420ms 동안 3px 가라앉고 밝기 60%.
  static const losePillAppear = Duration(milliseconds: 385);
  static const losePillSink = Duration(milliseconds: 420);
  static const losePillSinkY = 3.0;
  static const losePillBrightness = 0.6;
  static const losePillCurve = ElevenCurves.ease;
}

/// 휴대폰 게임 종료(P10/P11) 등장: 프로토타입 ⑥·⑦·⑧ 휴대폰 레이어(`kEA1`·`kEPcrown`·`kEPwin`).
/// 시점은 휴대폰이 결과 화면으로 넘어가는 순간(⑥은 3.7초, `gameEndRevealed`가 true가 되는 때) 기준이다.
/// MotionKit 칸 9(`ElevenGameEndMotion`)는 태블릿 왕관·조각·pill에 쓰고, 휴대폰은 이 값을 쓴다
/// (휴대폰에는 조각이 없다).
abstract final class ElevenPhoneEndMotion {
  /// 앞 화면(G7 등) → P10/P11 교차 전환. 진 쪽(B)은 프로토타입에서 300ms.
  static const crossFade = Duration(milliseconds: 250);
  static const crossFadeLoser = Duration(milliseconds: 300);

  /// 왕관: 100ms 뒤 50ms 동안 나타나고, 250ms 낙하(70px 위 → 0), 100ms 8px 튀어오름, 100ms 복귀.
  static const crownDelay = Duration(milliseconds: 100);
  static const crownAppear = Duration(milliseconds: 50);
  static const crownFall = Duration(milliseconds: 250);
  static const crownFallFrom = -70.0;
  static const crownBounceUp = Duration(milliseconds: 100);
  static const crownBounceDown = Duration(milliseconds: 100);
  static const crownBounceHeight = -8.0;

  /// WINNER: 400ms 뒤 0.9배·투명 → 250ms에 1.04배 → 100ms에 1배.
  static const winnerDelay = Duration(milliseconds: 400);
  static const winnerGrow = Duration(milliseconds: 250);
  static const winnerSettle = Duration(milliseconds: 100);
  static const winnerFrom = 0.9;
  static const winnerPeak = 1.04;

  /// 프로토타입 키프레임 사이 보간은 선형이다(motion.md 읽는 법).
  static const curve = ElevenCurves.linear;

  /// 전체 길이.
  static Duration get total => winnerDelay + winnerGrow + winnerSettle;
}

// ========================[ v2 · 새 UI ]======================
// docs/design/eleven/v2/README.md 2절(MotionKitV2.dc.html 확정값, #248).
// 옛 v1 토스트·차례·점수 연출 상수는 #248 정리에서 삭제했다.
// 시점(`...At`)은 그 연출이 시작된 순간 기준이다.

/// v2 곡선.
abstract final class ElevenV2Curves {
  /// 뽑기 → 본게임 카드 비행 `cubic-bezier(.6,0,.3,1)`.
  static const fly = Cubic(0.6, 0, 0.3, 1);

  /// 전적판 칸 열림 `cubic-bezier(.2,.9,.3,1.15)`.
  static const open = Cubic(0.2, 0.9, 0.3, 1.15);

  /// 차례 색·링은 linear.
  static const linear = ElevenCurves.linear;
}

/// 01 차례 전환 · 턴 색. 한 시계 t(0 = A 차례, 1 = B 차례).
abstract final class ElevenV2TurnMotion {
  static const duration = Duration(milliseconds: 500);

  /// 라운드 숫자는 칸 높이의 45% 위치에서 바뀐다.
  static const roundNumberAt = 0.45;

  /// 휴대폰 P-Turn 칩 흔들림 ±4px, 제출 버튼 팝 1.04.
  static const phoneShakeOffset = 4.0;
  static const phoneSubmitPop = 1.04;
}

/// 02 링 타이머.
abstract final class ElevenV2RingMotion {
  static const lap = Duration(seconds: 60);
  static const strokeWidth = 6.0;
  static const warnFrom = Duration(seconds: 10);
  static const warnColorChange = Duration(seconds: 1);
  static const warnStrokeFrom = 9.0;
  static const warnStrokeTo = 10.0;
  static const warnScales = [1.0, 1.04, 1.06];
  static const blinkSlow = Duration(milliseconds: 240);
  static const blinkSlowCount = 3;
  static const blinkFast = Duration(milliseconds: 120);
  static const blinkFastCount = 3;
}

/// 03 시간 초과 자동 제출.
abstract final class ElevenV2AutoSubmitMotion {
  static const duration = Duration(milliseconds: 560);
  static const offsetY = 190.0;
  static const fadeIn = Duration(milliseconds: 120);
}

/// 04 결과 · 딤 → 문구 → 언딤 (08 공통 팝·딤 포함).
abstract final class ElevenV2ResultMotion {
  static const dimIn = Duration(milliseconds: 200);
  static const wordIn = Duration(milliseconds: 200);
  static const hold = Duration(milliseconds: 900);
  static const out = Duration(milliseconds: 200);
  static const total = Duration(milliseconds: 1500);
  static const popFrom = 0.94;
  static const popPeak = 1.04;
  static const exitScale = 0.97;
  static const wordSize = 132.0;
  static const wordStroke = 10.0;
}

/// 게임 끝 두 번째 장면(T10-N-D·T11-N-D 2.1–4.2s 기준): 결과 문구 뒤 0.6초 쉬고 딤 →
/// '게임 종료' 문구 팝 → 1.5초 유지 → 아웃. 끝나면 최종 화면(T13)으로 넘어간다.
abstract final class ElevenV2GameEndBannerMotion {
  static const start = Duration(milliseconds: 2100);
  static const end = Duration(milliseconds: 4200);

  /// 크림 132px(긴 문구 112px), 자간 14(긴 문구 10), 외곽선 10.
  static const size = 132.0;
  static const longSize = 112.0;
}

/// 05 다음 라운드 전환(roundResult 진입 기준).
abstract final class ElevenV2NextRoundMotion {
  static const resultAt = Duration(milliseconds: 600);
  static const resultEnd = Duration(milliseconds: 2100);
  static const slotMoveAt = Duration(milliseconds: 2500);
  static const slotMove = Duration(milliseconds: 600);
  static const creamOutAt = Duration(milliseconds: 3100);
  static const creamOut = Duration(milliseconds: 240);
  static const creamInAt = Duration(milliseconds: 3400);
  static const creamIn = Duration(milliseconds: 400);
  static const ringStartAt = Duration(milliseconds: 3800);
}

/// 06 첫 선공 뽑기 · 자리 띠.
abstract final class ElevenV2DrawMotion {
  /// 차례 쪽 화면 2/3이 크림으로 찬다.
  static const bandFraction = 2 / 3;
  static const bandIn = Duration(milliseconds: 300);
  static const bandOut = Duration(milliseconds: 240);
  static const bandInNext = Duration(milliseconds: 400);
  static const flip = Duration(milliseconds: 400);
  static const firstDimIn = Duration(milliseconds: 200);
  static const firstPop = Duration(milliseconds: 130);
  static const firstHold = Duration(milliseconds: 900);
  static const firstOut = Duration(milliseconds: 200);
}

/// 07 뽑기 → 본게임 연결(연결 시작 기준).
abstract final class ElevenV2DrawToGameMotion {
  static const foldAt = Duration(milliseconds: 1440);
  static const foldEnd = Duration(milliseconds: 2400);
  static const flyAt = Duration(milliseconds: 2640);
  static const flyEnd = Duration(milliseconds: 4560);
  static const flyStagger = Duration(milliseconds: 40);
  static const flattenEnd = Duration(milliseconds: 5280);
  static const openAt = Duration(milliseconds: 4800);
  static const openEnd = Duration(milliseconds: 6240);

  /// 크림 바탕이 사라지는 시간(38–46% → 4.56–5.52초).
  static const bgFade = Duration(milliseconds: 960);

  /// 남은 타일 표시·링: 열림이 끝난 뒤(6.24초) 0.24초 기다렸다 0.72초 동안 나타남(54–60%).
  static const extrasDelay = Duration(milliseconds: 240);
  static const extrasFade = Duration(milliseconds: 720);
}

/// 휴대폰 P06 시간 초과 표시 시간(1.5초 뒤 G6).
abstract final class ElevenV2PhoneMotion {
  static const timeoutHold = Duration(milliseconds: 1500);
}
