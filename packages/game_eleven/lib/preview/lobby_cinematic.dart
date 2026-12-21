import 'package:game_kit/mosi_ui/mosi_design.dart';
// [lobby_cinematic.dart] 는 로비 1인칭 규칙 연출에서 바닥에 놓인 태블릿 화면을 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 32초 반복 태블릿 보드(선공 뽑기 → 제출 → 승패 → 동점 → 최종 결과)
//
// 디자인 시안 "ELEVEN 로비 1인칭 연출 · 프로토타입 (32초 반복)"의 HTML 연출 보드
// (F4B · T06-N-A · T09-N-R · T08 동점 · T13-N)를 같은 좌표·시간으로 옮겼다.
// 태블릿 판은 연출 쪽에서 44° 눕혀 세로로 0.719배 눌린다. 시안 방식 ③에 맞춰
// 판 위의 칸·카드·글자만 자기 중심에서 세로로 다시 늘려 원래 비율로 보이게 한다.
// 실제 게임 상태와 연결되지 않는 그림이므로 서버 값을 읽지 않는다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_dashed_box.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';

// ============================================================

/// 연출 태블릿 보드의 논리 크기입니다(실제 태블릿 화면과 같음).
const elevenCinematicTabletSize = Size(1194, 834);

/// 연출 한 바퀴 길이(초)입니다.
const elevenCinematicLoop = 32.0;

/// 각 장면 레이어의 키입니다. 테스트가 장면 전환을 확인할 때 씁니다.
const elevenCinematicLayerKeys = [
  ValueKey('eleven-cinematic-draw'),
  ValueKey('eleven-cinematic-submit'),
  ValueKey('eleven-cinematic-result'),
  ValueKey('eleven-cinematic-tie'),
  ValueKey('eleven-cinematic-final'),
];

/// 판 눌림(44° → 세로 0.719배)을 되돌리는 세로 배율입니다.
const _upright = 1.391;

const _line = ElevenNoirColors.greyBeige;
const _turnInk = ElevenV2Colors.turnInk;
const _cream = ElevenNoirColors.creamCard;
const _ink = ElevenNoirColors.ink;
const _paper = ElevenNoirColors.cream;

//=======================시간 보간==============================
/// (초, 값) 키프레임을 선형으로 잇습니다. 시안의 `linear` 키프레임과 같습니다.
double _track(List<(double, double)> keys, double t) {
  if (t <= keys.first.$1) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    final (t1, v1) = keys[i];
    if (t <= t1) {
      final (t0, v0) = keys[i - 1];
      if (t1 <= t0) return v1;
      return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
  }
  return keys.last.$2;
}

/// [from]에서 [to]초까지 0 → 1로 오르는 값입니다.
double _ramp(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// 잠깐 나타났다 사라지는 값입니다(들어옴 [inA]–[inB], 나감 [outA]–[outB]).
double _pulse(double t, double inA, double inB, double outA, double outB) =>
    math.min(_ramp(t, inA, inB), 1 - _ramp(t, outA, outB));

/// 크림(1)과 잉크(0) 사이 색입니다. 시안의 `--ca`·`--cb` 섞기와 같습니다.
Color _onCream(double cream) => Color.lerp(_paper, _ink, cream)!;

/// 승리 장면(레이어 2)이 다 사라지는 시각(초)입니다. [ElevenCinematicTablet.layerOpacity]와 같습니다.
const _resultHoldEnd = 19.6;

/// 승리 장면의 정리된 판을 처음 값으로 돌리는 시각(초)입니다(시안 61.3%).
const _resultResetAt = 19.616;

//=======================공개 위젯==============================
/// 로비 1인칭 연출의 태블릿 화면입니다. [t]초(0–32) 장면을 그립니다.
class ElevenCinematicTablet extends StatelessWidget {
  const ElevenCinematicTablet({
    super.key,
    required this.t,
    this.upright = true,
  });

  final double t;

  /// 바닥에 눕힌 태블릿(로비 1인칭 연출)이면 true입니다. 판 위 칸·카드·글자를
  /// 세로로 늘려 판 눌림을 되돌립니다(시안 방식 ③). 튜토리얼처럼 화면을 똑바로
  /// 보여 줄 때는 false로 두어 원래 시안 크기 그대로 그립니다.
  final bool upright;

  /// 레이어별 보이는 정도(시안 `z1`–`z5`, 0.2초 교차)입니다.
  static double layerOpacity(int index, double t) => switch (index) {
    0 => math.max(1 - _ramp(t, 7.6, 7.8), _ramp(t, 31.8, 32)),
    1 => _pulse(t, 7.4, 7.6, 12.8, 13.0),
    2 => _pulse(t, 12.6, 12.8, 19.4, 19.6),
    3 => _pulse(t, 19.2, 19.4, 22.6, 22.8),
    _ => _ramp(t, 22.4, 22.6),
  };

  @override
  Widget build(BuildContext context) {
    final t = this.t % elevenCinematicLoop;
    final layers = <Widget Function()>[
      () => _DrawLayer(t: t),
      () => _SubmitLayer(t: t),
      () => _ResultLayer(t: t),
      () => _TieLayer(t: t),
      () => const _FinalLayer(),
    ];
    return _UprightScope(
      enabled: upright,
      child: SizedBox.fromSize(
        size: elevenCinematicTabletSize,
        child: ClipRect(
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: _turnInk)),
              for (var i = 0; i < layers.length; i++)
                if (layerOpacity(i, t) > 0)
                  Positioned.fill(
                    key: elevenCinematicLayerKeys[i],
                    child: Opacity(
                      opacity: layerOpacity(i, t),
                      child: layers[i](),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

//=======================공통 부품==============================
/// 판 눌림을 되돌리도록 자기 중심에서 늘립니다(시안 `scale`).
class _Upright extends StatelessWidget {
  const _Upright({required this.child, this.sx = 1, this.sy = _upright});

  final Widget child;
  final double sx;
  final double sy;

  @override
  Widget build(BuildContext context) {
    if (!_UprightScope.enabledOf(context)) return child;
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(sx, sy, 1),
      child: child,
    );
  }
}

/// 판 눌림 보정([_Upright])을 켤지 알려 줍니다.
class _UprightScope extends InheritedWidget {
  const _UprightScope({required this.enabled, required super.child});

  final bool enabled;

  static bool enabledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_UprightScope>()?.enabled ??
      true;

  @override
  bool updateShouldNotify(_UprightScope oldWidget) =>
      oldWidget.enabled != enabled;
}

/// 가운데 좌표([cx], [cy])에 [size] 상자를 둡니다.
Positioned _centered(double cx, double cy, Size size, Widget child) =>
    Positioned(
      left: cx - size.width / 2,
      top: cy - size.height / 2,
      width: size.width,
      height: size.height,
      child: child,
    );

/// 왼쪽 위 좌표([left], [top])에 [size] 상자를 둡니다.
Positioned _at(double left, double top, Size size, Widget child) => Positioned(
  left: left,
  top: top,
  width: size.width,
  height: size.height,
  child: child,
);

/// 뒤집어 놓인 카드 뒷면(빨간 빗금)입니다.
class _CardBack extends StatelessWidget {
  const _CardBack({this.radius = 10});

  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _paper, width: 3),
      boxShadow: const [
        BoxShadow(color: Color(0x73000000), offset: Offset(0, 5)),
        BoxShadow(color: _ink, spreadRadius: 2),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius - 3),
      child: const CustomPaint(painter: _StripePainter()),
    ),
  );
}

/// 45° 빨간 빗금 무늬입니다(8px 간격).
class _StripePainter extends CustomPainter {
  const _StripePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ElevenNoirColors.backStripeDark,
    );
    // `repeating-linear-gradient(45deg, 어두운 8px, 밝은 8px)`: 줄은 왼쪽 위 →
    // 오른쪽 아래로 흐르고, 줄에 수직인 주기 16px은 가로로 16√2 간격입니다.
    final paint = Paint()
      ..color = ElevenNoirColors.backStripeLight
      ..strokeWidth = 8;
    const step = 16 * math.sqrt2;
    for (var d = -size.height; d < size.width + step; d += step) {
      canvas.drawLine(
        Offset(d - 8, -8),
        Offset(d + size.height + 8, size.height + 8),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => false;
}

/// 판 위의 타일입니다. 흑([black] true)·백 앞면, 또는 점선 빈칸입니다.
class _Tile extends StatelessWidget {
  const _Tile.filled({required this.black, this.big = false, this.win = false})
    : number = null,
      numberColor = null,
      fontSize = null,
      filled = true;

  const _Tile.empty({
    required this.number,
    required this.numberColor,
    required this.fontSize,
    this.big = false,
  }) : black = false,
       win = false,
       filled = false;

  final bool filled;
  final bool black;
  final bool big;
  final bool win;
  final String? number;
  final Color? numberColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = big ? 16.0 : 10.0;
    if (!filled) {
      return CustomPaint(
        painter: ElevenDashedBorderPainter(
          radius: radius,
          width: 2,
          color: _line,
        ),
        child: Center(
          child: Text(
            number!,
            maxLines: 1,
            softWrap: false,
            style: ElevenNoirText.number(
              fontSize!,
              color: numberColor!,
              height: 1,
            ),
          ),
        ),
      );
    }
    final tile = Container(
      decoration: BoxDecoration(
        color: black ? ElevenNoirColors.blackTile : _paper,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: black ? _paper : _ink, width: 3),
        boxShadow: [
          const BoxShadow(color: _ink, offset: Offset(0, 4)),
          if (black) const BoxShadow(color: _ink, spreadRadius: 2),
          if (win)
            const BoxShadow(color: ElevenNoirColors.winGlow, spreadRadius: 16),
        ],
      ),
      child: big
          ? Padding(
              padding: const EdgeInsets.all(7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: black
                        ? const Color(0x59F7F0E4)
                        : const Color(0x80141414),
                  ),
                ),
              ),
            )
          : null,
    );
    if (!win) return tile;
    // 시안 `.lift.win{outline:5px; outline-offset:4px}`: 카드 바깥 4px 띄워 5px 선.
    return _WinOutline(radius: radius, offset: 4, width: 5, child: tile);
  }
}

/// 승리 강조 빨간 테두리입니다. 시안 CSS `outline`처럼 카드 바깥에
/// [offset]만큼 띄워 [width] 두께로 그리고, 모서리는 카드 반지름을 따라 둥급니다.
class _WinOutline extends StatelessWidget {
  const _WinOutline({
    required this.radius,
    required this.offset,
    required this.width,
    required this.child,
  });

  final double radius;
  final double offset;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final outset = offset + width;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          left: -outset,
          top: -outset,
          right: -outset,
          bottom: -outset,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius + outset),
                border: Border.all(
                  color: ElevenNoirColors.accentRed,
                  width: width,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 남은 시간 링입니다. [left]는 남은 비율(1 = 가득), 위 가운데에서 시계 방향.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.left, required this.color});

  final double left;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 시안 svg viewBox 184×240, 선 6, 모서리 22.
    canvas.scale(size.width / 184, size.height / 240);
    final rect = RRect.fromLTRBR(3, 3, 181, 237, const Radius.circular(22));
    final path = Path()
      ..moveTo(92, 3)
      ..lineTo(159, 3)
      ..arcToPoint(const Offset(181, 25), radius: const Radius.circular(22))
      ..lineTo(181, 215)
      ..arcToPoint(const Offset(159, 237), radius: const Radius.circular(22))
      ..lineTo(25, 237)
      ..arcToPoint(const Offset(3, 215), radius: const Radius.circular(22))
      ..lineTo(3, 25)
      ..arcToPoint(const Offset(25, 3), radius: const Radius.circular(22))
      ..close();
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = ElevenV2Colors.ringTrackOnCream,
    );
    if (left <= 0) return;
    final progress = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * left), progress);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.left != left || old.color != color;
}

/// 외곽 획과 아래 그림자가 있는 큰 글자입니다(시안 `-webkit-text-stroke`).
class _StrokeText extends StatelessWidget {
  const _StrokeText(
    this.text, {
    required this.size,
    required this.color,
    required this.letterSpacing,
  });

  final String text;
  final double size;
  final Color color;
  final double letterSpacing;

  TextStyle _style(Color? fill, {Paint? stroke}) => ElevenNoirText.body(
    size,
    weight: FontWeight.w900,
    letterSpacing: letterSpacing,
    height: 1,
  ).copyWith(color: stroke == null ? fill : null, foreground: stroke);

  @override
  Widget build(BuildContext context) {
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeJoin = StrokeJoin.round
      ..color = _ink;
    Text line(TextStyle style) =>
        Text(text, maxLines: 1, softWrap: false, style: style);
    return Padding(
      // 글자 사이 간격이 끝에도 붙으므로 왼쪽을 같은 만큼 띄워 가운데를 맞춥니다.
      padding: EdgeInsets.only(left: letterSpacing),
      child: Stack(
        children: [
          Transform.translate(
            offset: const Offset(0, 8),
            child: line(_style(null, stroke: outline)),
          ),
          Transform.translate(
            offset: const Offset(0, 8),
            child: line(_style(_ink)),
          ),
          line(_style(null, stroke: outline)),
          line(_style(color)),
        ],
      ),
    );
  }
}

/// 큰 결과 문구 하나(시안 `.rtx` 640×160)입니다. B 쪽은 뒤집어 그립니다.
Widget _banner(
  double cx,
  double cy, {
  required String text,
  required Color color,
  required double opacity,
  required double scale,
  bool flipped = false,
}) {
  Widget child = _Upright(
    child: Center(
      child: Transform.scale(
        scale: scale,
        child: _StrokeText(text, size: 132, color: color, letterSpacing: 14),
      ),
    ),
  );
  if (flipped) child = RotatedBox(quarterTurns: 2, child: child);
  return _centered(
    cx,
    cy,
    const Size(640, 160),
    IgnorePointer(
      child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
    ),
  );
}

/// 결과 문구의 들어옴·나감입니다(시안 `ly2k20` 모양). [at]은 나타나는 시각.
(double, double) _bannerMotion(double t, double at, double hold) {
  final opacity = _track([
    (at, 0),
    (at + .13, 1),
    (at + .13 + hold, 1),
    (at + .33 + hold, 0),
  ], t);
  final scale = _track([
    (at, .94),
    (at + .13, 1.04),
    (at + .2, 1),
    (at + .13 + hold, 1),
    (at + .33 + hold, .97),
  ], t);
  return (opacity, scale);
}

//=======================판(본 게임) 공통==============================
/// 본 게임 판의 위·아래 크림 바탕입니다(차례인 쪽이 크림).
///
/// 시안의 `clip-path: inset()`과 같습니다. 아래(A) 크림은 아래 끝에, 위(B) 크림은
/// 위 끝에 붙은 채 보이는 높이만 바뀝니다.
class _TurnHalves extends StatelessWidget {
  const _TurnHalves({required this.a, required this.b});

  /// 아래(A) 크림이 보이는 비율(1 = 전부)입니다.
  final double a;

  /// 위(B) 크림이 보이는 비율입니다.
  final double b;

  @override
  Widget build(BuildContext context) {
    final aHeight = 417 * a;
    return Stack(
      children: [
        if (b > 0)
          Positioned(
            left: 0,
            top: 0,
            width: 1194,
            height: 417 * b,
            child: const ColoredBox(color: _cream),
          ),
        if (a > 0)
          Positioned(
            left: 0,
            top: 834 - aHeight,
            width: 1194,
            height: aHeight,
            child: const ColoredBox(color: _cream),
          ),
        const Positioned(
          left: 0,
          top: 415,
          width: 1194,
          height: 4,
          child: ColoredBox(color: _line),
        ),
      ],
    );
  }
}

/// 전적 칸 아래 WIN·LOSE 표기입니다.
Widget _resultLabel(
  double cx, {
  required bool forA,
  required bool win,
  required double cream,
  double opacity = 1,
}) {
  Widget label = _Upright(
    child: Center(
      child: Text(
        win ? ElevenScreenCopy.resultWin : ElevenScreenCopy.resultLose,
        maxLines: 1,
        softWrap: false,
        style: ElevenNoirText.number(
          22,
          letterSpacing: 1,
          height: 1,
          color: win ? ElevenNoirColors.accentRed : _onCream(cream),
        ),
      ),
    ),
  );
  if (!forA) label = RotatedBox(quarterTurns: 2, child: label);
  // 시안 `.wl.a{top:691; translate 25}` · `.wl.b{top:120; translate -25}`.
  return _at(
    cx - 50,
    forA ? 716 : 95,
    const Size(100, 22),
    Opacity(opacity: opacity, child: label),
  );
}

/// 작은 칸 크기(84×112)와 큰 칸 크기(168×224)입니다.
const _small = Size(84, 112);
const _big = Size(168, 224);

/// 칸 가운데 높이입니다. A는 아래, B는 위.
double _slotCenterY({required bool forA, required bool big}) =>
    forA ? (big ? 513.5 + 112 : 569.5 + 56) : (big ? 96.5 + 112 : 152.5 + 56);

/// 흑백 앞면으로 놓인(지난 라운드) 작은 칸 한 줄입니다.
List<Widget> _playedColumn(
  double cx, {
  required bool bBlack,
  required bool aBlack,
  required bool aWin,
  required double ca,
  required double cb,
}) => [
  _centered(
    cx,
    _slotCenterY(forA: false, big: false),
    _small,
    _Upright(child: _Tile.filled(black: bBlack)),
  ),
  _centered(
    cx,
    _slotCenterY(forA: true, big: false),
    _small,
    _Upright(child: _Tile.filled(black: aBlack)),
  ),
  _resultLabel(cx, forA: true, win: aWin, cream: ca),
  _resultLabel(cx, forA: false, win: !aWin, cream: cb),
];

/// 아직 쓰지 않은 라운드 번호 칸 한 줄입니다.
List<Widget> _emptyColumn(
  double cx,
  int round, {
  required double ca,
  required double cb,
  bool big = false,
}) {
  Widget slot(bool forA) {
    final color = _onCream(forA ? ca : cb).withValues(alpha: .45);
    Widget tile = _Tile.empty(
      number: '$round',
      numberColor: color,
      fontSize: big ? 78 : 32,
      big: big,
    );
    if (!forA) tile = RotatedBox(quarterTurns: 2, child: tile);
    return _centered(
      cx,
      _slotCenterY(forA: forA, big: big),
      big ? _big : _small,
      _Upright(child: tile),
    );
  }

  return [slot(false), slot(true)];
}

/// 지난 네 라운드(1–4R) 결과입니다. 시안 판과 같은 색 배치입니다.
List<Widget> _firstFourColumns({required double ca, required double cb}) => [
  ..._playedColumn(77, bBlack: false, aBlack: true, aWin: true, ca: ca, cb: cb),
  ..._playedColumn(
    171,
    bBlack: true,
    aBlack: false,
    aWin: false,
    ca: ca,
    cb: cb,
  ),
  ..._playedColumn(265, bBlack: true, aBlack: true, aWin: true, ca: ca, cb: cb),
  ..._playedColumn(
    359,
    bBlack: false,
    aBlack: false,
    aWin: false,
    ca: ca,
    cb: cb,
  ),
];

/// 남은 타일 칩 줄(“상대 남은 타일 ■ n □ m”)입니다.
class _Remaining extends StatelessWidget {
  const _Remaining({
    required this.black,
    required this.white,
    required this.color,
  });

  final int black;
  final int white;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget chip(bool isBlack, int count) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 40,
          decoration: BoxDecoration(
            color: isBlack ? ElevenNoirColors.blackTile : _paper,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isBlack ? _paper : _ink, width: 2),
            boxShadow: isBlack
                ? const [BoxShadow(color: _ink, spreadRadius: 1.5)]
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$count',
          maxLines: 1,
          softWrap: false,
          style: ElevenNoirText.number(50, color: color, height: 1),
        ),
      ],
    );
    return SizedBox(
      height: 110,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: .6,
            child: Text(
              ElevenScreenCopy.remainingTiles,
              maxLines: 1,
              softWrap: false,
              style: ElevenNoirText.body(
                26,
                weight: FontWeight.w900,
                letterSpacing: 1,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 22),
          chip(true, black),
          const SizedBox(width: 22),
          chip(false, white),
        ],
      ),
    );
  }
}

/// 위(B)·아래(A) 남은 타일 줄입니다.
List<Widget> _remainingRows({
  required (int, int) a,
  required (int, int) b,
  required double ca,
  required double cb,
}) => [
  Positioned(
    right: 28,
    bottom: 0,
    child: _Remaining(black: a.$1, white: a.$2, color: _onCream(ca)),
  ),
  Positioned(
    left: 28,
    top: 0,
    child: RotatedBox(
      quarterTurns: 2,
      child: _Remaining(black: b.$1, white: b.$2, color: _onCream(cb)),
    ),
  ),
];

/// 결과 연출에서 칸 위로 들려 모이는 큰 타일입니다.
Widget _lift({
  required double left,
  required double top,
  required bool black,
  required double dx,
  required double opacity,
  bool flipped = false,
  bool win = false,
}) {
  Widget tile = _Tile.filled(black: black, big: true, win: win);
  if (flipped) tile = RotatedBox(quarterTurns: 2, child: tile);
  return Positioned(
    left: left + dx,
    top: top,
    width: 168,
    height: 224,
    child: Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: _Upright(child: tile),
    ),
  );
}

//=======================장면 1 · 선공 뽑기 (0–7.8초)==============================
class _DrawLayer extends StatelessWidget {
  const _DrawLayer({required this.t});

  final double t;

  /// 선공 뽑기 판의 카드·칸·문구는 시안대로 가로 .85 · 세로 1.182배입니다.
  static Widget _drawUpright(Widget child) =>
      _Upright(sx: .85, sy: 1.182, child: child);

  @override
  Widget build(BuildContext context) {
    final t = this.t;
    // 크림 띠: 차례인 사람 쪽에서 밀려 들어옵니다.
    final aBand = _track([
      (0, 584),
      (1.4, 584),
      (1.7, 0),
      (3.2, 0),
      (3.44, 584),
      (5.2, 584),
      (5.5, 0),
      (8.8, 0),
      (9.04, 584),
    ], t);
    final bBand = _track([(3.44, -584), (3.84, 0), (8.8, 0), (9.04, -584)], t);

    const cards = [
      (267.0, 341.0),
      (399.0, 341.0),
      (531.0, 341.0),
      (663.0, 341.0),
      (795.0, 341.0),
      (927.0, 341.0),
      (333.0, 493.0),
      (465.0, 493.0),
      (597.0, 493.0),
      (729.0, 493.0),
      (861.0, 493.0),
    ];
    // A는 3.2초에 (795,341)을, B는 5.2초에 (861,493)을 가져갑니다.
    double cardOpacity(int i) => switch (i) {
      4 => 1 - _ramp(t, 3.08, 3.2),
      10 => 1 - _ramp(t, 5.08, 5.2),
      _ => 1,
    };

    Widget slot({
      required bool forA,
      required Widget child,
      required double opacity,
    }) {
      Widget box = child;
      if (!forA) box = RotatedBox(quarterTurns: 2, child: box);
      return _at(
        522,
        forA ? 606 : 27,
        const Size(150, 201),
        Opacity(opacity: opacity.clamp(0.0, 1.0), child: _drawUpright(box)),
      );
    }

    final (firstOpacity, firstScale) = (
      _track([(6.1, 0), (6.23, 1), (7.13, 1), (7.33, 0)], t),
      _track([(6.1, .94), (6.23, 1.04), (6.3, 1), (7.13, 1), (7.33, .97)], t),
    );

    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 250 + aBand,
          width: 1194,
          height: 584,
          child: const ColoredBox(color: _cream),
        ),
        Positioned(
          left: 0,
          top: bBand,
          width: 1194,
          height: 584,
          child: const ColoredBox(color: _cream),
        ),
        for (var i = 0; i < cards.length; i++) ...[
          if (i == 4 || i == 10)
            _centered(
              cards[i].$1,
              cards[i].$2,
              const Size(94, 126),
              _drawUpright(
                const CustomPaint(
                  painter: ElevenDashedBorderPainter(
                    radius: 10,
                    width: 2,
                    color: ElevenV2Colors.mutedOnDim,
                  ),
                ),
              ),
            ),
          if (cardOpacity(i) > 0)
            _centered(
              cards[i].$1,
              cards[i].$2,
              const Size(94, 126),
              Opacity(
                opacity: cardOpacity(i),
                child: _drawUpright(const _CardBack()),
              ),
            ),
        ],
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: _track([(5.9, 0), (6.1, 1), (7.13, 1), (7.33, 0)], t),
              child: const ColoredBox(color: Color(0xD60E0D0C)),
            ),
          ),
        ),
        // 내 칸(A): 대기 → 내 차례 → 뒷면 → 7 공개(승리 테두리).
        slot(
          forA: true,
          opacity: 1 - _ramp(t, 1.6, 1.72),
          child: const _DrawSlot.wait(),
        ),
        slot(
          forA: true,
          opacity: _pulse(t, 1.6, 1.72, 3.2, 3.32),
          child: const _DrawSlot.go(),
        ),
        slot(
          forA: true,
          opacity: _pulse(t, 3.2, 3.32, 5.7, 5.82),
          child: const _DrawSlot.back(),
        ),
        slot(
          forA: true,
          opacity: _pulse(t, 5.68, 5.8, 9.0, 9.12),
          child: const _DrawSlot.face(7, win: true),
        ),
        // 상대 칸(B).
        slot(
          forA: false,
          opacity: 1 - _ramp(t, 3.6, 3.72),
          child: const _DrawSlot.wait(),
        ),
        slot(
          forA: false,
          opacity: _pulse(t, 3.6, 3.72, 5.2, 5.32),
          child: const _DrawSlot.go(),
        ),
        slot(
          forA: false,
          opacity: _pulse(t, 5.2, 5.32, 5.7, 5.82),
          child: const _DrawSlot.back(),
        ),
        slot(
          forA: false,
          opacity: _pulse(t, 5.68, 5.8, 9.0, 9.12),
          child: const _DrawSlot.face(3),
        ),
        if (firstOpacity > 0)
          Positioned(
            left: 0,
            right: 0,
            top: 342,
            height: 150,
            child: IgnorePointer(
              child: Opacity(
                opacity: firstOpacity,
                child: _drawUpright(
                  Center(
                    child: Transform.scale(
                      scale: firstScale,
                      child: _StrokeText(
                        ElevenCopy.first,
                        size: 150,
                        color: ElevenNoirColors.accentRed,
                        letterSpacing: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 선공 뽑기 칸 한 개(150×201)입니다.
class _DrawSlot extends StatelessWidget {
  const _DrawSlot.wait() : kind = 0, value = null, win = false;
  const _DrawSlot.go() : kind = 1, value = null, win = false;
  const _DrawSlot.back() : kind = 2, value = null, win = false;
  const _DrawSlot.face(int this.value, {this.win = false}) : kind = 3;

  final int kind;
  final int? value;
  final bool win;

  @override
  Widget build(BuildContext context) {
    const radius = ElevenNoirRadius.slot;
    Text mark(Color color, double size, String text) => Text(
      text,
      maxLines: 1,
      softWrap: false,
      style: ElevenNoirText.number(size, color: color, height: 1),
    );
    return switch (kind) {
      0 => CustomPaint(
        painter: ElevenDashedBorderPainter(
          radius: radius,
          width: 2,
          color: ElevenV2Colors.mutedOnDim,
          mosiTheme: MosiColorTheme.of(context),
        ),
        child: Center(child: mark(ElevenV2Colors.mutedOnDim, 66, '?')),
      ),
      1 => Container(
        decoration: BoxDecoration(
          color: const Color(0x0FC9242A),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: ElevenNoirColors.red, width: 4),
        ),
        alignment: Alignment.center,
        child: mark(ElevenNoirColors.red, 66, '?'),
      ),
      2 => const _CardBack(radius: radius),
      // 시안 `.slot.win{outline:6px; outline-offset:5px}`: 카드 바깥 5px 띄워 6px 선.
      _ when win => _WinOutline(
        radius: radius,
        offset: 5,
        width: 6,
        child: _face(mark),
      ),
      _ => _face(mark),
    };
  }

  /// 숫자가 보이는 앞면입니다.
  Widget _face(Text Function(Color, double, String) mark) => Container(
    decoration: BoxDecoration(
      color: _paper,
      borderRadius: BorderRadius.circular(ElevenNoirRadius.slot),
      border: Border.all(color: _ink, width: 3),
      boxShadow: const [
        BoxShadow(color: Color(0x73000000), offset: Offset(0, 5)),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(7),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x80141414), width: 1.5),
        ),
        child: Center(child: mark(_ink, 104, '$value')),
      ),
    ),
  );
}

//=======================장면 2 · 제출 → 상대 차례 (7.6–13초)==============================
class _SubmitLayer extends StatelessWidget {
  const _SubmitLayer({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final t = this.t;
    final ca = _track([(10.7, 1), (10.94, 0), (12.6, 0), (12.8, 1)], t);
    final cb = _track([(11.0, 0), (11.4, 1), (12.6, 1), (12.8, 0)], t);
    // A 크림은 위에서부터 걷히고, B 크림은 위에서부터 차오릅니다.
    final aShown = 1 - _track([(10.7, 0), (10.94, 1), (12.6, 1), (12.8, 0)], t);
    final bShown = _track([(11.0, 0), (11.4, 1), (12.6, 1), (12.8, 0)], t);

    // 내 링: 4.8초부터 줄어 9.8초에 끝, 8.85초부터 경고색.
    final aRingLeft = 1 - _track([(4.8, 0), (9.8, 1)], t);
    final aRingColor = t >= 8.85
        ? ElevenV2Colors.ringWarn
        : ElevenV2Colors.ring;
    final aRingOpacity = _track([
      (10.4, 1),
      (10.7, 0),
      (12.7, 0),
      (12.8, 1),
    ], t);
    final bRingLeft = 1 - _track([(11.7, 0), (12.8, .03)], t);
    final bRingOpacity = _track([
      (11.4, 0),
      (11.7, 1),
      (12.6, 1),
      (12.8, 0),
    ], t);
    // 내가 낸 흑 타일이 아래에서 칸으로 들어옵니다.
    final dropOpacity = _track([(9.8, 0), (9.92, 1), (12.7, 1), (12.8, 0)], t);
    final dropY = _track([(9.8, 190), (9.92, 149), (10.36, 0)], t);

    Widget bigSlot({required bool forA}) {
      final cream = forA ? ca : cb;
      final ringLeft = forA ? aRingLeft : bRingLeft;
      final ringOpacity = forA ? aRingOpacity : bRingOpacity;
      Widget box = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _Tile.empty(
              number: '5',
              numberColor: _onCream(cream).withValues(alpha: .45),
              fontSize: 78,
              big: true,
            ),
          ),
          if (ringOpacity > 0)
            Positioned(
              left: -8,
              top: -8,
              width: 184,
              height: 240,
              child: Opacity(
                opacity: ringOpacity,
                child: CustomPaint(
                  painter: _RingPainter(
                    left: ringLeft,
                    color: forA ? aRingColor : ElevenV2Colors.ring,
                  ),
                ),
              ),
            ),
          if (forA && dropOpacity > 0)
            Positioned(
              left: -2,
              top: -2 + dropY,
              width: 172,
              height: 228,
              child: Opacity(
                opacity: dropOpacity,
                child: const _Tile.filled(black: true, big: true),
              ),
            ),
        ],
      );
      if (!forA) box = RotatedBox(quarterTurns: 2, child: box);
      return _centered(
        503,
        _slotCenterY(forA: forA, big: true),
        _big,
        _Upright(child: box),
      );
    }

    return Stack(
      children: [
        _TurnHalves(a: aShown, b: bShown),
        ..._firstFourColumns(ca: ca, cb: cb),
        bigSlot(forA: false),
        bigSlot(forA: true),
        for (var r = 6; r <= 11; r++)
          ..._emptyColumn(647 + (r - 6) * 94.0, r, ca: ca, cb: cb),
        ..._remainingRows(a: (5, 4), b: (5, 4), ca: ca, cb: cb),
      ],
    );
  }
}

//=======================장면 3 · 승리 → 다음 라운드 (12.8–19.6초)==============================
class _ResultLayer extends StatelessWidget {
  const _ResultLayer({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final t = this.t;
    // 정리된 판은 이 장면이 다 사라지는 19.6초까지 유지하고, 안 보이게 된 뒤
    // (19.616초) 처음 값으로 돌립니다(시안 61.25% → 61.3%). 더 일찍 돌리면 동점
    // 장면과 겹쳐 보이는 0.4초 동안 5라운드 큰 칸이 되살아나 카드가 겹칩니다.
    const hold = _resultHoldEnd;
    const reset = _resultResetAt;
    final ca = _track([(16.85, 0), (17.25, 1), (hold, 1), (reset, 0)], t);
    final cb = _track([(16.55, 1), (16.79, 0), (hold, 0), (reset, 1)], t);
    final bShown =
        1 - _track([(16.55, 0), (16.79, 1), (hold, 1), (reset, 0)], t);
    final aShown = _track([(16.85, 0), (17.25, 1), (hold, 1), (reset, 0)], t);

    // 판 정리: 5라운드 칸이 작아지며 왼쪽으로, 6라운드 칸이 커집니다.
    final shift = _track([(15.95, 0), (16.55, 1), (hold, 1), (reset, 0)], t);
    final col5 = 503 - 50 * shift;
    final col6 = 647 - 50 * shift;
    final size5 = Size.lerp(_big, _small, shift)!;
    final size6 = Size.lerp(_small, _big, shift)!;
    double centerY(bool forA, double bigness) =>
        _slotCenterY(forA: forA, big: false) +
        (_slotCenterY(forA: forA, big: true) -
                _slotCenterY(forA: forA, big: false)) *
            bigness;

    final ringOpacity = _track([
      (17.25, 0),
      (17.55, 1),
      (hold, 1),
      (reset, 0),
    ], t);
    final ringLeft = 1 - _track([(17.55, 0), (19.2, .04)], t);

    final dim = _track([(13.2, 0), (13.4, .86), (15.3, .86), (15.5, 0)], t);
    final liftOpacity = _track([
      (13.2, 0),
      (13.4, 1),
      (15.5, 1),
      (15.55, 0),
    ], t);
    final gather = _track([(13.4, 0), (13.8, 1), (15.1, 1), (15.5, 0)], t);
    final (bannerOpacity, bannerScale) = _bannerMotion(t, 13.8, .97);

    Widget slot6(bool forA) {
      final cream = forA ? ca : cb;
      Widget box = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _Tile.empty(
              number: '6',
              numberColor: _onCream(cream).withValues(alpha: .45),
              fontSize: 32 + 46 * shift,
              big: shift > .5,
            ),
          ),
          if (forA && ringOpacity > 0)
            Positioned(
              left: -8,
              top: -8,
              right: -8,
              bottom: -8,
              child: Opacity(
                opacity: ringOpacity,
                child: CustomPaint(
                  painter: _RingPainter(
                    left: ringLeft,
                    color: ElevenV2Colors.ring,
                  ),
                ),
              ),
            ),
        ],
      );
      if (!forA) box = RotatedBox(quarterTurns: 2, child: box);
      return _centered(col6, centerY(forA, shift), size6, _Upright(child: box));
    }

    return Stack(
      children: [
        _TurnHalves(a: aShown, b: bShown),
        ..._firstFourColumns(ca: ca, cb: cb),
        // 5라운드: 위 백, 아래 흑(내 승리).
        _centered(
          col5,
          centerY(false, 1 - shift),
          size5,
          _Upright(child: _Tile.filled(black: false, big: shift < .5)),
        ),
        _centered(
          col5,
          centerY(true, 1 - shift),
          size5,
          _Upright(child: _Tile.filled(black: true, big: shift < .5)),
        ),
        if (shift > 0) ...[
          _resultLabel(col5, forA: true, win: true, cream: ca, opacity: shift),
          _resultLabel(
            col5,
            forA: false,
            win: false,
            cream: cb,
            opacity: shift,
          ),
        ],
        slot6(false),
        slot6(true),
        for (var r = 7; r <= 11; r++)
          ..._emptyColumn(741 + (r - 7) * 94.0, r, ca: ca, cb: cb),
        ..._remainingRows(a: (4, 3), b: (4, 4), ca: ca, cb: cb),
        if (dim > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: const Color(0xFF0E0D0C).withValues(alpha: dim),
              ),
            ),
          ),
        if (liftOpacity > 0) ...[
          _lift(
            left: 419,
            top: 513.5,
            black: true,
            win: true,
            dx: -173 * gather,
            opacity: liftOpacity,
          ),
          _lift(
            left: 419,
            top: 96.5,
            black: false,
            dx: 361 * gather,
            opacity: liftOpacity,
            flipped: true,
          ),
        ],
        if (bannerOpacity > 0) ...[
          _banner(
            790,
            625,
            text: ElevenScreenCopy.resultBannerWin,
            color: ElevenV2Colors.win,
            opacity: bannerOpacity,
            scale: bannerScale,
          ),
          _banner(
            404,
            208,
            text: ElevenScreenCopy.resultBannerLose,
            color: ElevenV2Colors.lose,
            opacity: bannerOpacity,
            scale: bannerScale,
            flipped: true,
          ),
        ],
      ],
    );
  }
}

//=======================장면 4 · 동점 (19.4–22.8초)==============================
class _TieLayer extends StatelessWidget {
  const _TieLayer({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final t = this.t;
    // 상대 차례(위 크림)로 고정입니다.
    const ca = 0.0;
    const cb = 1.0;
    final dim = _track([(19.8, 0), (20.0, .86), (21.9, .86), (22.1, 0)], t);
    final liftOpacity = _track([
      (19.8, 0),
      (20.0, 1),
      (22.1, 1),
      (22.15, 0),
    ], t);
    final gather = _track([(20.0, 0), (20.4, 1), (21.7, 1), (22.1, 0)], t);
    final (bannerOpacity, bannerScale) = _bannerMotion(t, 20.4, .97);

    Widget bigSlot(bool forA) {
      Widget box = Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _Tile.empty(
              number: '6',
              numberColor: _onCream(forA ? ca : cb).withValues(alpha: .45),
              fontSize: 78,
              big: true,
            ),
          ),
          const Positioned(
            left: -2,
            top: -2,
            right: -2,
            bottom: -2,
            child: _Tile.filled(black: true, big: true),
          ),
        ],
      );
      if (!forA) box = RotatedBox(quarterTurns: 2, child: box);
      return _centered(
        597,
        _slotCenterY(forA: forA, big: true),
        _big,
        _Upright(child: box),
      );
    }

    return Stack(
      children: [
        const _TurnHalves(a: 0, b: 1),
        ..._firstFourColumns(ca: ca, cb: cb),
        ..._playedColumn(
          453,
          bBlack: false,
          aBlack: true,
          aWin: true,
          ca: ca,
          cb: cb,
        ),
        bigSlot(false),
        bigSlot(true),
        for (var r = 7; r <= 11; r++)
          ..._emptyColumn(741 + (r - 7) * 94.0, r, ca: ca, cb: cb),
        ..._remainingRows(a: (4, 3), b: (4, 4), ca: ca, cb: cb),
        if (dim > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: const Color(0xFF0E0D0C).withValues(alpha: dim),
              ),
            ),
          ),
        if (liftOpacity > 0) ...[
          _lift(
            left: 513,
            top: 513.5,
            black: true,
            dx: -267 * gather,
            opacity: liftOpacity,
          ),
          _lift(
            left: 513,
            top: 96.5,
            black: true,
            dx: 267 * gather,
            opacity: liftOpacity,
            flipped: true,
          ),
        ],
        if (bannerOpacity > 0) ...[
          _banner(
            790,
            625,
            text: ElevenScreenCopy.resultBannerDraw,
            color: ElevenV2Colors.drawWord,
            opacity: bannerOpacity,
            scale: bannerScale,
          ),
          _banner(
            404,
            208,
            text: ElevenScreenCopy.resultBannerDraw,
            color: ElevenV2Colors.drawWord,
            opacity: bannerOpacity,
            scale: bannerScale,
            flipped: true,
          ),
        ],
      ],
    );
  }
}

//=======================장면 5 · 최종 결과 6:4 (22.6–32초)==============================
class _FinalLayer extends StatelessWidget {
  const _FinalLayer();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _TableStripePainter(mosiTheme: MosiColorTheme.of(context)),
          ),
        ),
        Positioned(
          left: 24,
          top: 416,
          width: 1146,
          height: 2,
          child: CustomPaint(painter: _DashLinePainter()),
        ),
        const Positioned(
          left: 0,
          top: 76,
          width: 1194,
          height: 300,
          child: RotatedBox(
            quarterTurns: 2,
            child: _FinalGroup(win: false, mine: 4, theirs: 6),
          ),
        ),
        const Positioned(
          left: 0,
          top: 458,
          width: 1194,
          height: 300,
          child: _FinalGroup(win: true, mine: 6, theirs: 4),
        ),
      ],
    );
  }
}

/// 최종 결과 판 바탕(#262524 + 135° 옅은 줄무늬)입니다.
class _TableStripePainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _TableStripePainter({this.mosiTheme = MosiColorTheme.base});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = mosiTheme.pick(
          MosiColorRole.darkSurface,
          ElevenNoirColors.table,
        ),
    );
    final paint = Paint()
      ..color = const Color(0x09FFFFFF)
      ..strokeWidth = 2;
    // 135°: 줄은 왼쪽 아래 → 오른쪽 위로 흐르고, 수직 주기 14px입니다.
    for (var d = 0.0; d < size.width + size.height; d += 14 * math.sqrt2) {
      canvas.drawLine(
        Offset(d, 0),
        Offset(d - size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TableStripePainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (false);
}

/// 가운데 점선입니다.
class _DashLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ElevenV2Colors.ringTrackOnInk
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawLine(
        Offset(x, 1),
        Offset(math.min(x + 6, size.width), 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashLinePainter oldDelegate) => false;
}

/// 한 사람 쪽 최종 결과 묶음(왕관·승패·점수·버튼)입니다. 시안 `.grp` 배율 .8 × 1.113.
class _FinalGroup extends StatelessWidget {
  const _FinalGroup({
    required this.win,
    required this.mine,
    required this.theirs,
  });

  final bool win;
  final int mine;
  final int theirs;

  @override
  Widget build(BuildContext context) {
    Widget button({
      required bool primary,
      required ElevenNoirIconKind icon,
      required String label,
    }) => Container(
      height: 56,
      constraints: const BoxConstraints(minWidth: 176),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: primary ? ElevenNoirColors.warnRed : _ink,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary ? _ink : _paper, width: 3),
        boxShadow: [
          BoxShadow(
            color: primary ? _ink : ElevenV2Colors.homeDrop,
            offset: const Offset(0, 5),
          ),
          if (!primary) const BoxShadow(color: _ink, spreadRadius: 2),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevenNoirIcon(icon, size: 24, strokeWidth: 2.6, color: _paper),
          const SizedBox(width: 10),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: ElevenNoirText.body(
              21,
              weight: FontWeight.w900,
              color: _paper,
            ),
          ),
        ],
      ),
    );

    return _Upright(
      sx: .8,
      sy: 1.113,
      // 시안처럼 300px 띠보다 묶음이 조금 커도 가운데 맞춘 채 넘쳐 그립니다.
      child: OverflowBox(
        maxHeight: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (win)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: ElevenNoirCrown(size: Size(64, 40)),
              )
            else
              const SizedBox(height: 42),
            Container(
              height: 72,
              padding: const EdgeInsets.symmetric(horizontal: 30),
              decoration: BoxDecoration(
                color: win ? ElevenNoirColors.red : _paper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _ink, width: 3),
                boxShadow: const [BoxShadow(color: _ink, offset: Offset(0, 5))],
              ),
              // 글자 폭만큼만 차지하는 알약 모양입니다(가로로 늘어나지 않음).
              child: Center(
                widthFactor: 1,
                child: Text(
                  win ? ElevenScreenCopy.pillWin : ElevenScreenCopy.pillLose,
                  maxLines: 1,
                  softWrap: false,
                  style: ElevenNoirText.body(
                    30,
                    weight: FontWeight.w900,
                    letterSpacing: 2,
                    color: win ? _paper : _ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              ElevenScreenCopy.finalScoreLabel,
              maxLines: 1,
              softWrap: false,
              style: ElevenNoirText.body(
                20,
                weight: FontWeight.w700,
                letterSpacing: 2,
                color: _line,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$mine',
                  style: ElevenNoirText.number(
                    84,
                    color: _paper,
                    letterSpacing: 2,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 18),
                Text(
                  ':',
                  style: ElevenNoirText.number(
                    64,
                    color: ElevenV2Colors.mutedOnDim,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 18),
                Text(
                  '$theirs',
                  style: ElevenNoirText.number(
                    84,
                    color: ElevenV2Colors.mutedOnDim,
                    letterSpacing: 2,
                    height: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                button(
                  primary: true,
                  icon: ElevenNoirIconKind.restart,
                  label: ElevenScreenCopy.restart,
                ),
                const SizedBox(width: 16),
                button(
                  primary: false,
                  icon: ElevenNoirIconKind.home,
                  label: ElevenScreenCopy.home,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
