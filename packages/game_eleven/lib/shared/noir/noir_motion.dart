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
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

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

/// P05-W · 10초 남음 경고(NoirPhoneTimeWarn). 태블릿 링, 화면 번쩍임, 휴대폰 타이머 칩이
/// 모두 [ElevenV2RingMotion.warnFrom] 한 값으로 같은 초에 켜진다(#291).
///
/// 남은 초가 바뀔 때마다 1회(1초 주기) 재생한다. 동작 줄이기 설정이면 움직이지 않고
/// 정적으로 보여 준다.
abstract final class ElevenV2TimeWarnMotion {
  /// 한 번의 번쩍임·맥박 길이(CSS `1s`).
  static const period = Duration(seconds: 1);

  /// 경고 구간인지입니다. 링·화면 번쩍임·휴대폰 칩이 모두 이 값만 봅니다.
  ///
  /// 화면에 보이는 초(올림)가 1–10일 때 켜집니다. 0:00(시간 초과, P06 자동 제출)에는
  /// 끕니다.
  static bool isWarning(Duration? remaining) {
    if (remaining == null || remaining <= Duration.zero) return false;
    return remaining <= ElevenV2RingMotion.warnFrom;
  }

  // ---- 화면 번쩍임 `.redFlash` · `rfP` (linear) ----
  /// 불투명도 0 → (8%) 1 → (42%) 0.
  static const flashPeakAt = 0.08;
  static const flashEndAt = 0.42;

  /// 채움 rgba(226,58,58,.16).
  static const flashFillAlpha = 0.16;

  /// 안쪽 테두리 8px #e23a3a.
  static const flashBorderWidth = 8.0;

  /// 안쪽 글로우 `inset 0 0 120px 30px rgba(226,58,58,.7)`.
  static const flashGlowBlur = 120.0;
  static const flashGlowSpread = 30.0;
  static const flashGlowAlpha = 0.7;

  /// 동작 줄이기 설정에서 고정으로 보여 주는 불투명도(시안은 정적 값을 정하지 않음).
  static const flashReducedOpacity = 0.5;

  // ---- 타이머 칩 `.tLeft` · `tPulse` (ease-out) ----
  /// 0%: 빨강 바탕·잉크 글자·1.12배 → 35% 이후: 잉크 바탕·크림 글자·1배.
  static const chipSettleAt = 0.35;
  static const chipPeakScale = 1.22;
  static const chipCurve = ElevenCurves.easeOut;
  static double flashOpacity(double t) {
    if (t <= 0 || t >= flashEndAt) return 0;
    if (t < flashPeakAt) return t / flashPeakAt;
    return 1 - (t - flashPeakAt) / (flashEndAt - flashPeakAt);
  }
}

/// P05-W 화면 번쩍임. [GameTurnCountdown.warningBuilder]에 넘기면 공용 오버레이가
/// 초마다 새로 붙여 정확히 한 번씩 번쩍입니다. 조작은 막지 않습니다.
class ElevenTimeWarningFlash extends StatefulWidget {
  const ElevenTimeWarningFlash({super.key});

  /// `GameTurnCountdown(warningBuilder: ElevenTimeWarningFlash.builder)` 용입니다.
  static Widget builder(BuildContext context, int secondsLeft) =>
      const ElevenTimeWarningFlash();

  @override
  State<ElevenTimeWarningFlash> createState() => _ElevenTimeWarningFlashState();
}

class _ElevenTimeWarningFlashState extends State<ElevenTimeWarningFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: ElevenV2TimeWarnMotion.period,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    const layers = _ElevenTimeWarningLayers();
    if (reduceMotion) {
      if (_controller.isAnimating) _controller.stop();
      return const IgnorePointer(
        child: Opacity(
          opacity: ElevenV2TimeWarnMotion.flashReducedOpacity,
          child: layers,
        ),
      );
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Opacity(
          opacity: ElevenV2TimeWarnMotion.flashOpacity(_controller.value),
          child: child,
        ),
        child: layers,
      ),
    );
  }
}

class _ElevenTimeWarningLayers extends StatelessWidget {
  const _ElevenTimeWarningLayers();

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: CustomPaint(painter: const _ElevenTimeWarningPainter()),
  );
}

/// CSS `background` + `inset` box-shadow 두 겹을 그립니다. Flutter에는 안쪽 그림자가
/// 없어서, 화면 밖을 크게 둘러싼 고리를 흐리게 칠한 뒤 화면 안으로 잘라 냅니다.
class _ElevenTimeWarningPainter extends CustomPainter {
  const _ElevenTimeWarningPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
    // 채움.
    canvas.drawRect(
      bounds,
      Paint()
        ..color = ElevenNoirColors.accentRed.withValues(
          alpha: ElevenV2TimeWarnMotion.flashFillAlpha,
        ),
    );
    // 안쪽 글로우: spread만큼 줄인 구멍 바깥을 blur로 칠합니다(blur 반지름 = 2σ).
    const blur = ElevenV2TimeWarnMotion.flashGlowBlur;
    final hole = bounds.deflate(ElevenV2TimeWarnMotion.flashGlowSpread);
    if (!hole.isEmpty) {
      final ring = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(bounds.inflate(blur * 2))
        ..addRect(hole);
      canvas.drawPath(
        ring,
        Paint()
          ..color = ElevenNoirColors.accentRed.withValues(
            alpha: ElevenV2TimeWarnMotion.flashGlowAlpha,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, blur / 2),
      );
    } else {
      canvas.drawRect(
        bounds,
        Paint()
          ..color = ElevenNoirColors.accentRed.withValues(
            alpha: ElevenV2TimeWarnMotion.flashGlowAlpha,
          ),
      );
    }
    // 안쪽 테두리 8px.
    const border = ElevenV2TimeWarnMotion.flashBorderWidth;
    canvas.drawRect(
      bounds.deflate(border / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = border
        ..color = ElevenNoirColors.accentRed,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 03 시간 초과 자동 제출.
abstract final class ElevenV2AutoSubmitMotion {
  static const duration = Duration(milliseconds: 560);
  static const offsetY = 190.0;
  static const fadeIn = Duration(milliseconds: 120);
}

/// 04 결과 문구 공통값(08 공통 팝 포함). 태블릿 결과 연출의 시점은 [ElevenV2ResultTimeline]이다.
///
/// [total]은 휴대폰 G6 안내가 쓰는 결과 표시 길이라 그대로 둔다.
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

/// 게임 끝 문구('게임 조기 종료'·'게임 종료'): 크림 112px, 자간 10(T10/T11-N-D `.g2`).
abstract final class ElevenV2GameEndBannerMotion {
  static const size = 112.0;
  static const letterSpacing = 10.0;
}

/// 태블릿 라운드 결과 연출의 종류(같은 시계, 다른 구간).
enum ElevenResultTimeline {
  /// T07-N-D·T08-N-D: 카드 모으기 → 문구 → 복귀 (4.0초).
  round,

  /// T10-N-D·T11-N-D 전체: 위 연출 뒤 '게임 조기 종료'/'게임 종료' (5.6초).
  end,

  /// 같은 라운드 결과를 방금 `roundResult`에서 본 태블릿: 2.7초부터 이어서 종료 문구만.
  endTail,
}

/// 라운드 결과 '카드 모으기' 연출의 한 시계(보드 T07/T08/T10/T11-N-D keyframes k1–k5,
/// 모두 linear).
///
/// 시점은 결과 진입 기준 ms다. 딤·카드·문구를 모두 이 시계 하나에서 계산해 어긋나지 않는다.
abstract final class ElevenV2ResultTimeline {
  static const roundTotal = Duration(milliseconds: 4000);
  static const endTotal = Duration(milliseconds: 5600);

  /// 이어 재생([ElevenResultTimeline.endTail])의 시작점: 딤이 0.4로 내려가는 구간.
  static const tailStart = Duration(milliseconds: 2700);

  /// 카드가 제자리로 돌아와 사라진 때. 태블릿이 다음 라운드를 요청한다.
  static const roundSettled = Duration(milliseconds: 2950);

  /// 종료 문구가 걷힌 때. 최종 결과(T13)로 넘어간다.
  static const endSettled = Duration(milliseconds: 4800);

  /// 카드가 딤 위로 다 올라온 때(효과음).
  static const liftAt = Duration(milliseconds: 800);

  /// 딤 최대 투명도(#0e0d0c 86%)와 종료 문구 전 잠깐 내려가는 값.
  static const dimMax = 0.86;
  static const dimDip = 0.4;

  /// 카드가 모이는 중심 x: A(아래) 330, B(위) 864(거울 대칭).
  static const gatherCenterA = 330.0;
  static const gatherCenterB = 864.0;

  /// 라운드 문구 상자 640×160의 중심: A (790, 625), B (404, 208)·180° 회전.
  static const wordWidth = 640.0;
  static const wordHeight = 160.0;
  static const wordCenterA = Offset(790, 625);
  static const wordCenterB = Offset(404, 208);

  /// 종료 문구 상자 1100×160의 중심: (597, 625), 위쪽 (597, 208)·180° 회전.
  static const bannerWidth = 1100.0;
  static const bannerCenterA = Offset(597, 625);
  static const bannerCenterB = Offset(597, 208);

  static const _dimRound = [
    (0, 0.0),
    (600, 0.0),
    (800, dimMax),
    (2700, dimMax),
    (2900, 0.0),
  ];
  static const _dimEnd = [
    (0, 0.0),
    (600, 0.0),
    (800, dimMax),
    (2700, dimMax),
    (2900, dimDip),
    (3100, dimDip),
    (3300, dimMax),
    (4600, dimMax),
    (4800, 0.0),
  ];
  static const _dimTail = [
    (2700, 0.0),
    (2900, dimDip),
    (3100, dimDip),
    (3300, dimMax),
    (4600, dimMax),
    (4800, 0.0),
  ];
  static const _cardOpacity = [
    (600, 0.0),
    (800, 1.0),
    (2900, 1.0),
    (2950, 0.0),
  ];
  static const _cardGather = [
    (800, 0.0),
    (1200, 1.0),
    (2500, 1.0),
    (2900, 0.0),
  ];
  static const _wordOpacity = [
    (1200, 0.0),
    (1330, 1.0),
    (2300, 1.0),
    (2500, 0.0),
  ];
  static const _wordScale = [
    (1200, ElevenV2ResultMotion.popFrom),
    (1330, ElevenV2ResultMotion.popPeak),
    (1400, 1.0),
    (2300, 1.0),
    (2500, ElevenV2ResultMotion.exitScale),
  ];
  static const _bannerOpacity = [
    (3300, 0.0),
    (3430, 1.0),
    (4400, 1.0),
    (4600, 0.0),
  ];
  static const _bannerScale = [
    (3300, ElevenV2ResultMotion.popFrom),
    (3430, ElevenV2ResultMotion.popPeak),
    (3500, 1.0),
    (4400, 1.0),
    (4600, ElevenV2ResultMotion.exitScale),
  ];

  static Duration total(ElevenResultTimeline timeline) =>
      timeline == ElevenResultTimeline.round ? roundTotal : endTotal;

  /// 시계 시작 위치(0–1). 이어 재생은 2.7초부터다.
  static double startFraction(ElevenResultTimeline timeline) =>
      timeline == ElevenResultTimeline.endTail
      ? tailStart.inMilliseconds / endTotal.inMilliseconds
      : 0;

  /// 결과 진입 뒤 [ms]의 딤 투명도(0–0.86).
  static double dim(double ms, ElevenResultTimeline timeline) =>
      _at(ms, switch (timeline) {
        ElevenResultTimeline.round => _dimRound,
        ElevenResultTimeline.end => _dimEnd,
        ElevenResultTimeline.endTail => _dimTail,
      });

  /// 딤 위로 띄운 두 제출 카드의 투명도. 이어 재생에서는 카드가 이미 제자리라 0이다.
  static double cardOpacity(double ms, ElevenResultTimeline timeline) =>
      timeline == ElevenResultTimeline.endTail ? 0 : _at(ms, _cardOpacity);

  /// 카드가 제자리(0)에서 모이는 자리(1)까지 간 정도.
  static double cardGather(double ms) => _at(ms, _cardGather);

  /// 라운드 문구(승리·패배·동점) 투명도와 크기.
  static double wordOpacity(double ms, ElevenResultTimeline timeline) =>
      timeline == ElevenResultTimeline.endTail ? 0 : _at(ms, _wordOpacity);
  static double wordScale(double ms) => _at(ms, _wordScale);

  /// 종료 문구 투명도와 크기. 라운드 연출에는 없다.
  static double bannerOpacity(double ms, ElevenResultTimeline timeline) =>
      timeline == ElevenResultTimeline.round ? 0 : _at(ms, _bannerOpacity);
  static double bannerScale(double ms) => _at(ms, _bannerScale);

  /// 시점 표 사이를 직선으로 잇는다(CSS keyframes linear). 표 밖은 양 끝 값이다.
  static double _at(double ms, List<(int, double)> keys) {
    if (ms <= keys.first.$1) return keys.first.$2;
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (ms <= t1) {
        // 시점과 딱 맞으면 표의 값을 그대로 돌려준다(부동소수 오차 없이 0.4 등).
        if (ms == t1) return v1;
        final (t0, v0) = keys[i - 1];
        return v0 + (v1 - v0) * (ms - t0) / (t1 - t0);
      }
    }
    return keys.last.$2;
  }
}

/// 05 다음 라운드 전환. 새 라운드(`firstSubmit`) 진입 기준 간격은 이전과 같다(칸 이동 0.4s,
/// 크림 걷힘 1.0s, 차오름 1.3s, 링 1.7s). 결과 연출이 카드 모으기로 2.95초가 되어
/// [resultEnd]와 그 뒤 시점만 0.85초씩 늦췄다(2026-11-29 #248).
abstract final class ElevenV2NextRoundMotion {
  static const resultAt = Duration(milliseconds: 600);
  static const resultEnd = ElevenV2ResultTimeline.roundSettled;
  static const slotMoveAt = Duration(milliseconds: 3350);
  static const slotMove = Duration(milliseconds: 600);
  static const creamOutAt = Duration(milliseconds: 3950);
  static const creamOut = Duration(milliseconds: 240);
  static const creamInAt = Duration(milliseconds: 4250);
  static const creamIn = Duration(milliseconds: 400);
  static const ringStartAt = Duration(milliseconds: 4650);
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

  /// 뽑힌 두 덱 자리: 점선이 16–20%(1.92–2.40초)에 사라지고, 같은 때 뽑은 카드 뒷면이
  /// scaleX 0→1로 돌아온다(16–21% → 2.52초). 돌아온 카드는 24%(2.88초)에 출발한다
  /// (DrawToGameV2 `.c.gone`·`.c.ret`).
  static const returnAt = Duration(milliseconds: 1920);
  static const returnGapFade = Duration(milliseconds: 480);
  static const returnEnd = Duration(milliseconds: 2520);
  static const returnFlyAt = Duration(milliseconds: 2880);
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

// ========================[ v3 · 원목 책상 연출 ]======================
// 근거: docs/design/eleven/v3/README.md 시간표. 시점은 그 장면이 시작된 순간 기준이다.

/// 구간·곡선 계산입니다. 화면은 시간(초)에서 바로 자세를 구한다.
abstract final class ElevenEase {
  /// [v]가 [from]–[to] 사이 어디인지(0–1).
  static double seg(double v, double from, double to) =>
      ((v - from) / (to - from)).clamp(0.0, 1.0);

  static double smooth(double t) => t * t * (3 - 2 * t);
  static double outCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();
  static double inCubic(double t) => t * t * t;
  static double outBack(double t) {
    const c = 1.7;
    final u = t - 1;
    return 1 + (c + 1) * u * u * u + c * u * u;
  }

  /// 0 → 1 → 0.
  static double hump(double t) => math.sin(t.clamp(0.0, 1.0) * math.pi);
  static double mix(double a, double b, double t) => a + (b - a) * t;
}

/// 태블릿 장면별 길이(초)와 안쪽 시점입니다.
abstract final class ElevenDeskMotion {
  /// 엎은 카드 11장이 깔린다.
  static const deal = 1.0;

  /// 뽑기: 캐릭터가 뛰어가 카드를 낚아채 자기 땅으로 가져온다. 뒤이어 차례가 넘어간다.
  static const pickRun = 0.8;
  static const pickGrab = 1.15;
  static const pickBack = 2.0;
  static const pickSettle = 2.4;
  static const pickTurn = 3.2;

  /// 공개: 갈색 물결이 남은 카드를 쓸고, 두 카드가 돌며 숫자가 나오고, 선공 쪽이 밝아진다.
  static const revealWave = 1.5;
  static const revealFlipAt = 1.6;
  static const revealFlipEnd = 2.7;
  static const revealStamp = 3.2;
  static const reveal = 5.2;

  /// 선공 결정 → 1라운드 판.
  static const toBoardClear = 0.55;
  static const toBoard = 2.3;

  /// 밀기: 휴대폰에서 카드가 나갈 때까지 기다린 뒤 태블릿에서 이어 민다.
  static const pushLead = 1.2;
  static const pushSlam = 2.5;
  static const autoLead = 0.6;
  static const autoSlam = 1.05;
  static const pushRest = 0.7;
  static const turnWave = 1.1;

  /// 라운드 결과: 카드끼리 부딪치기.
  static const bumpWaveEnd = 0.9;
  static const bumpHit = 1.45;
  static const bumpShoveEnd = 2.07;
  static const bumpTieEnd = 2.13;
  static const bumpStampDelay = 0.1;
  static const bumpReturnAt = 2.6;
  static const bumpReturnEnd = 3.05;
  static const bumpHomeEnd = 3.75;
  static const bump = 4.2;

  /// 다음 라운드: 큰 칸이 옮겨 가고 선공 쪽만 밝아진다.
  static const nextRoundMove = 0.7;
  static const nextRoundLeave = 1.0;
  static const nextRound = 1.6;

  /// 종료: 도장이 찍힌 뒤 2.5초를 채우고 물결 → 점수 룰렛 → 승패 → 버튼.
  static const endHold = 0.45;
  static const endWave = 1.3;
  static const endRollAt = 1.9;

  /// 이긴 쪽이 밝아지기 시작하는 때. 도장이 찍힐 즈음 물결이 지나간다.
  static const endLight = 2.75;
  static const endReveal = 3.07;
  static const endButtons = 4.13;
  static const end = 4.7;

  /// 연출 없이 결과만 보여 줄 때(재접속·동작 줄이기) 머무는 시간.
  static const stillHold = Duration(milliseconds: 2600);

  static Duration time(double seconds) => Duration(
    microseconds: (seconds * Duration.microsecondsPerSecond).round(),
  );
}

/// 휴대폰 장면 길이(초)입니다.
abstract final class ElevenRoomMotion {
  static const push = 1.75;
  static const pushCardOut = 1.6;
  static const autoPush = 0.86;
  static const arrive = 0.7;

  /// 차례가 와도 캐릭터는 태블릿에서 걸어 나간 뒤에 휴대폰에 내려온다(태블릿 장면 기준).
  static const arriveAfterDraw = 1.7;
  static const arriveAfterRound = 1.4;
  static const arriveAfterPush =
      ElevenDeskMotion.pushLead +
      ElevenDeskMotion.pushSlam +
      ElevenDeskMotion.pushRest +
      ElevenDeskMotion.turnWave -
      0.1;
  static const arriveAfterAuto =
      ElevenDeskMotion.autoLead +
      ElevenDeskMotion.autoSlam +
      ElevenDeskMotion.pushRest +
      ElevenDeskMotion.turnWave -
      0.1;

  /// 두 번째 사람이 뽑은 뒤 태블릿에서 두 숫자가 공개되는 시각.
  static const drawResultAt =
      ElevenDeskMotion.pickSettle + ElevenDeskMotion.revealStamp;
  static const autoNote = Duration(milliseconds: 2600);
  static const slideTravel = 176.0;
  static const slideCommit = 0.85;
  static const peekDelay = Duration(milliseconds: 150);
  static const tileMove = Duration(milliseconds: 250);
  static const tileLift = Duration(milliseconds: 160);
  static const tileCurve = Cubic(0.22, 0.8, 0.3, 1);
  static const slideBack = Duration(milliseconds: 220);
  static const nudge = Duration(milliseconds: 420);
  static const noteIn = Duration(milliseconds: 320);
  static const scorePop = Duration(milliseconds: 300);
  static const footerDots = Duration(milliseconds: 1500);

  /// 끝난 화면: 안내 → 점수 룰렛 → 승패 공개(태블릿 [ElevenDeskMotion]의 종료와 같은 시각).
  static const endRollAt =
      ElevenDeskMotion.endHold + ElevenDeskMotion.endRollAt;
  static const endReveal =
      ElevenDeskMotion.endHold + ElevenDeskMotion.endReveal + 0.1;
  static const endFooter = endReveal + 1.1;
  static const end = endFooter + 0.6;
}
