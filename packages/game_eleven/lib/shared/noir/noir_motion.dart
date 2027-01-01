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

/// 02 링 타이머.
abstract final class ElevenV2RingMotion {
  static const lap = Duration(seconds: 60);
  static const warnFrom = Duration(seconds: 10);
  static const blinkSlow = Duration(milliseconds: 240);
  static const blinkSlowCount = 3;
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

  /// 화면 가장자리만 붉다(v3 `.vg`: `inset 0 0 46px 14px rgba(224,36,40,.85)`).
  static const flashGlowBlur = 46.0;
  static const flashGlowSpread = 14.0;
  static const flashGlowAlpha = 0.85;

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

/// CSS `inset` box-shadow를 그립니다. Flutter에는 안쪽 그림자가
/// 없어서, 화면 밖을 크게 둘러싼 고리를 흐리게 칠한 뒤 화면 안으로 잘라 냅니다.
class _ElevenTimeWarningPainter extends CustomPainter {
  const _ElevenTimeWarningPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.save();
    canvas.clipRect(bounds);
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
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
  /// 가운데 더미에서 엎은 카드 11장이 양옆으로 펼쳐진다.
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

  /// 미는 소리: 두 번째로 힘주는 때(밀기 시작 기준)와, 마지막 밀기가 쿵보다 앞서는 시간.
  static const pushSecondAt = 0.72;
  static const pushLastLead = 0.4;

  /// 차례가 넘어갈 때 물결이 왼쪽에서 오른쪽으로 지나가는 시간.
  static const turnWave = 0.9;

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
  static const nextRoundWave = 0.35;
  static const nextRound = 1.6;

  /// 종료: 도장이 찍힌 뒤 2.5초를 채우고 물결 → 점수 룰렛 → 승패 → 버튼.
  static const endHold = 0.45;
  static const endWave = 1.3;
  static const endRollAt = 1.9;

  /// 숫자는 소리의 첫 톡에 맞춰 이만큼 먼저 굴러가기 시작한다.
  static const endRollLead = 0.5;

  /// 이긴 쪽이 밝아지기 시작하는 때. 도장이 찍힐 즈음 물결이 지나간다.
  static const endLight = 2.75;
  static const endReveal = 3.07;

  /// 도장 뒤 왕관이 내려오기 시작할 때까지.
  static const endCrownDelay = 0.1;
  static const endButtons = 4.13;
  static const end = 4.7;

  /// 연출 없이 결과만 보여 줄 때(재접속·동작 줄이기) 머무는 시간.
  static const stillHold = Duration(milliseconds: 2600);

  static Duration time(double seconds) => Duration(
    microseconds: (seconds * Duration.microsecondsPerSecond).round(),
  );
}

/// 손전등 빛이 지나는 한 지점입니다.
@immutable
class ElevenTorchKey {
  const ElevenTorchKey(this.at, this.center, this.radius);

  final double at;
  final Offset center;
  final double radius;
}

/// 게임 시작 인트로 '손전등 수색'(시안 A0)입니다. 태블릿과 휴대폰이 같은 시각표를 쓴다.
abstract final class ElevenIntroMotion {
  static const length = 4.4;

  /// 불이 꺼지고, 손전등이 켜졌다가 한 번 깜박인다.
  static const lightsOut = 0.2;
  static const torchOn = 0.3;
  static const flickerFrom = 0.36;
  static const flickerTo = 0.41;

  /// 좌석별로 손전등에 들키는 때, 얼어 있는 시간, 제자리로 달려가는 시간.
  static const caught = [1.15, 2.05];
  static const freeze = 0.62;
  static const runHome = 0.6;

  /// 얼어 있는 동안 눈을 한 번 깜박인다(들킨 뒤).
  static const gulpFrom = 0.42;
  static const gulpTo = 0.5;

  /// ELEVEN 글자가 보이기 시작하는 때와 사라지는 구간.
  static const titleFrom = 2.5;
  static const titleOutFrom = 4.05;
  static const titleOutTo = 4.35;

  /// 켜지기 직전 한 번 깜박이고 불이 켜진다.
  static const flashFrom = 3.38;
  static const flashTo = 3.44;
  static const lightsOn = 3.5;
  static const glowOut = 0.2;
  static const shake = 0.3;

  /// 태블릿(1194×834): 왼쪽 → 아래 사람 → 위 사람 → 가운데에서 커진다.
  static const deskTorch = [
    ElevenTorchKey(torchOn, Offset(103, 664), 125),
    ElevenTorchKey(.72, Offset(232, 452), 125),
    ElevenTorchKey(1.15, Offset(397, 717), 142),
    ElevenTorchKey(1.62, Offset(403, 714), 142),
    ElevenTorchKey(2.05, Offset(797, 120), 142),
    ElevenTorchKey(2.52, Offset(791, 123), 142),
    ElevenTorchKey(2.95, Offset(597, 417), 142),
    ElevenTorchKey(3.4, Offset(597, 417), 309),
  ];

  /// 휴대폰(844×390): 종이를 훑다가 안내 전체를 비춘다.
  static const roomTorch = [
    ElevenTorchKey(torchOn, Offset(60, 330), 70),
    ElevenTorchKey(.62, Offset(190, 160), 78),
    ElevenTorchKey(1.35, Offset(650, 150), 78),
    ElevenTorchKey(1.8, Offset(422, 152), 277),
    ElevenTorchKey(2.95, Offset(422, 152), 277),
    ElevenTorchKey(3.4, Offset(422, 165), 341),
  ];

  /// 방 불이 켜져 있는지(켜지기 직전의 깜박임 포함).
  static bool lit(double t) => t >= lightsOn || (t > flashFrom && t < flashTo);

  /// 화면을 덮는 어둠의 진하기(0이면 그리지 않는다).
  static double darkness(double t) {
    if (t >= lightsOn) {
      return ElevenIntroColors.afterglow *
          (1 - ElevenEase.seg(t, lightsOn, lightsOn + glowOut));
    }
    if (lit(t)) return ElevenIntroColors.flickerShade;
    return ElevenIntroColors.darkness * ElevenEase.seg(t, 0, lightsOut);
  }

  /// 손전등 빛의 자리와 크기. 꺼져 있으면 null이다.
  static (Offset, double)? torch(List<ElevenTorchKey> path, double t) {
    if (t < torchOn || lit(t) || (t > flickerFrom && t < flickerTo)) {
      return null;
    }
    var from = path.first;
    for (final to in path.skip(1)) {
      if (t < to.at) {
        final k = ElevenEase.smooth(ElevenEase.seg(t, from.at, to.at));
        return (
          Offset.lerp(from.center, to.center, k)!,
          ElevenEase.mix(from.radius, to.radius, k),
        );
      }
      from = to;
    }
    return (from.center, from.radius);
  }

  /// 손에 든 빛이 흔들리는 만큼([reach]는 가장 멀리 벗어나는 거리).
  static Offset sway(double t, double reach) =>
      Offset(math.sin(t * 9), math.cos(t * 7)) * reach;
}

/// 휴대폰 장면 길이(초)입니다.
abstract final class ElevenRoomMotion {
  static const push = 1.75;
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
  static const peekDelay = Duration(milliseconds: 150);
  static const tileMove = Duration(milliseconds: 250);
  static const tileCurve = Cubic(0.22, 0.8, 0.3, 1);
  static const noteIn = Duration(milliseconds: 320);

  /// 정렬 칸이 펼쳐지는 시간, 왼쪽에서 밀려 나오는 거리와 처음 크기.
  static const sortOpen = Duration(milliseconds: 160);
  static const sortCurve = Curves.easeOut;
  static const sortSlide = 14.0;
  static const sortScale = 0.92;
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
