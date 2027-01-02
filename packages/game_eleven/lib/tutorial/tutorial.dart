// [tutorial.dart] 는 ELEVEN 튜토리얼 두 개(1분 요약·첫 플레이)와 공용 부품을 담는 파일이다.
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
//
// - [Package] : ELEVEN
// - [Tutorial] : ElevenQuickTutorial(자동 진행, 로비 '게임 설명 전체 보기'·룰북 '게임 설명 다시 보기')
//                ElevenFirstPlayTutorial(안내·연습, 게임 시작 전)
//
// 디자인 아티팩트 "ELEVEN · 화면 디자인"의 프로토타입 두 개(ElevenTutorialQuickProto,
// ElevenTutorialFullProto)를 옮겼다. 태블릿은 로비 1인칭 연출과 같은 32초 게임
// 보드(ElevenCinematicTablet)를 구간마다 재생하고, 휴대폰은 실제 휴대폰 화면을
// 테스트에서 찍은 그림(assets/tutorial/) 위에 부분 딤·문구·화살표·터치를 얹는다.
// 시안 좌표는 태블릿 960×670 미리보기(0.804배)였으므로 1194×834 기준으로 되돌려 쓴다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_eleven/game_sounds.dart';
import 'package:game_eleven/preview/lobby_cinematic.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

part 'quick_tutorial.dart';
part 'first_play_tutorial.dart';

// ============================================================

String _t(String ko, String en, String zhHans, String zhHant) =>
    GameLocale.select(ko: ko, en: en, zhHans: zhHans, zhHant: zhHant);

/// 태블릿 그림 영역(실제 태블릿 화면과 같은 1194×834)입니다.
const _tabletSize = Size(1194, 834);

/// 휴대폰 그림 영역(가로 844×390, 실제 휴대폰 게임 화면)입니다.
const _phoneSize = Size(844, 390);

/// 시안 미리보기 배율(1194 → 960)입니다. 시안 수치를 이 값으로 나눠 씁니다.
const _preview = .804;

const _stageInk = ElevenV2Colors.turnInk;
const _cream = ElevenNoirColors.cream;
const _ink = ElevenNoirColors.ink;
const _red = ElevenNoirColors.red;

/// 시안 딤 색입니다(태블릿 .62, 휴대폰 .66).
const _tabletDim = Color(0x9E0E0D0C);
const _phoneDim = Color(0xA80E0D0C);

//=======================휴대폰 화면 그림==============================
/// 실제 휴대폰 화면을 찍은 그림입니다(packages/game_eleven/test/lobby_shots_test.dart).
enum _Shot {
  p01('p01', _Edge.table),
  p02('p02', _Edge.cream),
  p03('p03', _Edge.ink),
  p04('p04', _Edge.ink),
  p05('p05', _Edge.cream),
  p06('p06', _Edge.ink),
  p07('p07', _Edge.cream),
  g1('g1', _Edge.table),
  g4('g4', _Edge.table),
  g6('g6', _Edge.table);

  const _Shot(this.id, this.edge);
  final String id;

  /// 그림 가장자리 바탕(실제 게임이 화면 밖 여백에 칠하는 색)입니다.
  final _Edge edge;

  String get asset => 'assets/tutorial/phone_$id.webp';
}

/// 휴대폰 게임 화면의 바탕입니다. 실제 게임(noir_view)은 844×390 판을 화면 비율에
/// 맞춰 넣고, 남는 여백을 지금 바탕색(테이블·내 차례 크림·상대 차례 먹색)으로 채웁니다.
enum _Edge {
  table(ElevenNoirColors.table),
  cream(ElevenV2Colors.turnCream),
  ink(ElevenV2Colors.turnInk);

  const _Edge(this.color);
  final Color color;
}

/// 지금 휴대폰에 보이는 그림의 바탕과 딤 여부입니다. 공용 게이트가 판 밖 여백에
/// 칠하는 [ElevenQuickTutorial.buildPhoneBackground]·[ElevenFirstPlayTutorial.buildPhoneBackground]
/// 가 이 값을 따라, 화면 전체가 한 장면처럼 이어집니다. 휴대폰에는 게이트가 하나만
/// 열리므로 두 튜토리얼이 함께 씁니다.
final _phoneEdge = ValueNotifier<(Color, bool)>((
  ElevenNoirColors.table,
  false,
));

/// 판 밖 여백까지 지금 그림의 바탕(딤 포함)으로 채웁니다.
class _PhoneEdgeBackground extends StatelessWidget {
  const _PhoneEdgeBackground();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<(Color, bool)>(
    valueListenable: _phoneEdge,
    builder: (context, value, _) {
      const dim = ColoredBox(color: _phoneDim, child: SizedBox.expand());
      // 테이블 바탕은 그림처럼 사선 무늬까지 이어 그립니다.
      if (value.$1 ==
          MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.darkSurface, ElevenNoirColors.table)) {
        return ElevenNoirStage(child: value.$2 ? dim : null);
      }
      return ColoredBox(
        color: value.$1,
        child: value.$2 ? dim : const SizedBox.expand(),
      );
    },
  );
}

/// 찍어 둔 휴대폰 화면 그림입니다. 그릴 때 판 밖 여백의 바탕도 함께 맞춥니다.
///
/// [dimmed]는 이 그림 위에 딤(전체·부분)을 얹는지입니다. 여백도 같이 어둡게 합니다.
class _ShotImage extends StatelessWidget {
  const _ShotImage(this.shot, {this.dimmed = false});

  final _Shot shot;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final edge = (shot.edge.color, dimmed);
    if (_phoneEdge.value != edge) {
      // 그리는 중에는 다른 위젯을 다시 그리게 할 수 없으므로 이 화면을 그린 뒤 바꿉니다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _phoneEdge.value = edge;
      });
    }
    return Image.asset(
      shot.asset,
      package: 'game_eleven',
      width: _phoneSize.width,
      height: _phoneSize.height,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      // 테스트·그림이 아직 없을 때도 화면이 깨지지 않게 바탕색으로 둡니다.
      errorBuilder: (_, _, _) => ColoredBox(color: shot.edge.color),
    );
  }
}

//=======================글자==============================
/// `**굵게**` 표시를 굵은 글자로 바꿉니다(시안 `<b>`).
TextSpan _rich(String text, TextStyle base, {Color? boldColor}) {
  final parts = text.split('**');
  return TextSpan(
    style: base,
    children: [
      for (var i = 0; i < parts.length; i++)
        TextSpan(
          text: parts[i],
          style: i.isOdd
              ? TextStyle(fontWeight: FontWeight.w900, color: boldColor)
              : null,
        ),
    ],
  );
}

const _textShade = Color(0xCC000000);
const _textShadow = [
  Shadow(color: _textShade, offset: Offset(0, 2), blurRadius: 10),
];

TextStyle _captionStyle(double size, {FontWeight weight = FontWeight.w700}) =>
    ElevenNoirText.body(
      size,
      weight: weight,
      color: _cream,
      height: 1.5,
    ).copyWith(shadows: _textShadow);

//=======================태블릿 보드==============================
/// 32초 게임 보드를 [from]초에서 [to]초까지 재생합니다. 같으면 그 장면에 멈춥니다.
///
/// 구간이 바뀌면 새 구간을 처음부터 재생합니다.
class _Board extends StatefulWidget {
  const _Board({required this.from, required this.to});

  final double from;
  final double to;

  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(_Board oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.from != widget.from || oldWidget.to != widget.to) _play();
  }

  void _play() {
    _controller.value = 0;
    final span = widget.to - widget.from;
    if (span <= 0) return;
    _controller.duration = Duration(milliseconds: (span * 1000).round());
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => _BoardAt(
      t: widget.from + (widget.to - widget.from) * _controller.value,
    ),
  );
}

/// [t]초의 게임 보드를 태블릿 화면에 맞춰 그립니다.
class _BoardAt extends StatelessWidget {
  const _BoardAt({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _stageInk,
    child: Center(
      child: FittedBox(child: ElevenCinematicTablet(t: t, upright: false)),
    ),
  );
}

/// 태블릿 가운데 딤 위 문구입니다(시안 800px · 0.4초 들어옴).
class _TabletCaption extends StatelessWidget {
  const _TabletCaption({
    required this.text,
    this.size = 30,
    this.delay = Duration.zero,
  });

  final String text;
  final double size;
  final Duration delay;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: TutorialAppear(
      delay: delay,
      duration: const Duration(milliseconds: 400),
      offset: Offset.zero,
      fromScale: 1,
      child: ColoredBox(
        color: _tabletDim,
        child: Center(
          child: SizedBox(
            width: 800 / _preview,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: MosiText.rich(
                _rich(text, _captionStyle(size / _preview)),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 연습 중 태블릿 위쪽 안내 문구(딤 없음)입니다.
class _TabletBanner extends StatelessWidget {
  const _TabletBanner({required this.text, required this.area});

  /// 뽑기 장면에서 위쪽 카드 왼쪽의 빈 곳입니다.
  static const drawArea = Rect.fromLTWH(30, 40, 470, 190);

  /// 제출 장면에서 두 사람의 타일 줄 사이입니다.
  static const submitArea = Rect.fromLTWH(60, 382, 1074, 70);

  final String text;

  /// 보드의 글자와 카드를 가리지 않는 빈 곳입니다.
  final Rect area;

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: area,
    child: TutorialAppear(
      key: ValueKey(text),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            constraints: BoxConstraints(maxWidth: area.width),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            // 밝은 쪽 바탕에서도 글이 보이게 어두운 판을 깝니다.
            decoration: BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.circular(ElevenNoirRadius.caption),
            ),
            child: MosiText.rich(
              _rich(text, _captionStyle(26 / _preview)),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}

//=======================휴대폰 덧그림==============================
/// 부분 딤: [rect] 밖을 어둡게 하고 크림색 테두리로 감쌉니다(시안 box-shadow).
class _Spot extends StatelessWidget {
  const _Spot({required this.rect, this.radius = 16});

  final Rect rect;
  final double radius;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(painter: _SpotPainter(rect, radius)),
    ),
  );
}

class _SpotPainter extends CustomPainter {
  const _SpotPainter(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(hole),
      ),
      Paint()..color = _phoneDim,
    );
    canvas.drawRRect(
      hole.inflate(2.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = _cream,
    );
  }

  @override
  bool shouldRepaint(_SpotPainter old) =>
      old.rect != rect || old.radius != radius;
}

/// 누르는 자리 표시입니다(시안 tfxRing·tfxPress, 1.4초 반복).
class _Touch extends StatefulWidget {
  const _Touch({required this.at, this.size = 68});

  /// 왼쪽 위 좌표입니다(시안 그대로).
  final Offset at;
  final double size;

  @override
  State<_Touch> createState() => _TouchState();
}

class _TouchState extends State<_Touch> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: widget.at.dx,
    top: widget.at.dy,
    width: widget.size,
    height: widget.size,
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final v = _controller.value;
          // 바깥 고리: 40%부터 퍼지며 사라짐.
          final ringScale = v < .4 ? .6 : .6 + (v - .4) / .6 * 1.3;
          final ringOpacity = v < .4
              ? 0.0
              : v < .55
              ? (v - .4) / .15 * .9
              : .9 * (1 - (v - .55) / .45);
          // 안쪽 점: 45–60%에 꾹 누름.
          final press = v < .45
              ? 1 - v / .45 * .22
              : v < .6
              ? .78
              : .78 + (v - .6) / .4 * .22;
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: ringOpacity.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: ringScale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _cream, width: 4),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Transform.scale(
                  scale: press,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x8CF7F0E4),
                      border: Border.all(color: _cream, width: 4),
                      boxShadow: const [
                        BoxShadow(color: Color(0xCCF7F0E4), blurRadius: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// 화살표입니다. [start]에서 [angle]도 방향으로 [length]만큼 그립니다(시안 회전 div).
class _Arrow extends StatefulWidget {
  const _Arrow({
    required this.start,
    required this.length,
    required this.angle,
  });

  final Offset start;
  final double length;
  final double angle;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> with SingleTickerProviderStateMixin {
  // 시안 tfxBob: 1초마다 화살표 방향으로 10px 다가갔다 돌아옵니다.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _ArrowPainter(
            start: widget.start,
            length: widget.length,
            angle: widget.angle,
            bob: Curves.easeInOut.transform(_controller.value) * 10,
          ),
        ),
      ),
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({
    required this.start,
    required this.length,
    required this.angle,
    required this.bob,
  });

  final Offset start;
  final double length;
  final double angle;
  final double bob;

  @override
  void paint(Canvas canvas, Size size) {
    final rad = angle * math.pi / 180;
    final dir = Offset(math.cos(rad), math.sin(rad));
    final from = start + dir * bob;
    final to = start + dir * (length + bob);
    final normal = Offset(-dir.dy, dir.dx);
    final head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        (to - dir * 22 + normal * 15).dx,
        (to - dir * 22 + normal * 15).dy,
      )
      ..lineTo(
        (to - dir * 22 - normal * 15).dx,
        (to - dir * 22 - normal * 15).dy,
      )
      ..close();
    for (final (color, extra) in [(_textShade, 4.0), (_cream, 0.0)]) {
      canvas.drawLine(
        from,
        to - dir * 18,
        Paint()
          ..color = color
          ..strokeWidth = 7 + extra
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        head,
        Paint()
          ..color = color
          ..style = extra > 0 ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = extra
          ..strokeJoin = StrokeJoin.round,
      );
      if (extra > 0) canvas.drawPath(head, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.bob != bob ||
      old.start != start ||
      old.length != length ||
      old.angle != angle;
}

/// 휴대폰 위 설명 글자입니다(시안 30px 900, 작은 줄 24px).
class _PhoneText extends StatelessWidget {
  const _PhoneText({
    required this.left,
    required this.top,
    required this.width,
    required this.text,
    this.sub,
    this.size = 30,
    this.align = TextAlign.left,
  });

  final double left;
  final double top;
  final double width;
  final String text;
  final String? sub;
  final double size;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final base = ElevenNoirText.body(
      size,
      weight: FontWeight.w900,
      color: _cream,
      height: 1.4,
    ).copyWith(shadows: _textShadow);
    return Positioned(
      left: left,
      top: top,
      width: width,
      child: IgnorePointer(
        child: MosiText.rich(
          TextSpan(
            children: [
              _rich(text, base, boldColor: const Color(0xFFFF8F87)),
              if (sub != null) ...[
                const TextSpan(text: '\n'),
                TextSpan(text: sub, style: base.copyWith(fontSize: 24)),
              ],
            ],
          ),
          textAlign: align,
        ),
      ),
    );
  }
}

/// 휴대폰 아래쪽에 띄우는 작은 상태 표시입니다(연습 중 기다림 등).
class _PhoneChip extends StatelessWidget {
  const _PhoneChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Positioned(
    // 타일 줄 아래의 빈 곳입니다. 오른쪽은 제출 단추를 가립니다.
    left: 40,
    bottom: 6,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: const Color(0xE0141414),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.textMuted, ElevenNoirColors.mutedText),
          width: 3,
        ),
      ),
      child: MosiText(
        text,
        maxLines: 1,
        softWrap: false,
        style: ElevenNoirText.body(
          22,
          weight: FontWeight.w900,
          color: MosiColorTheme.of(
            context,
          ).pick(MosiColorRole.textMuted, ElevenNoirColors.greyBeige),
        ),
      ),
    ),
  );
}
