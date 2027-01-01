// [desk_art.dart] 는 ELEVEN 원목 책상 시안(v3)의 타일·도장·종이·장갑을 캔버스에 그리는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 태블릿 상판과 휴대폰 방의 CustomPainter가 함께 쓰는 그리기 부품
//
// 움직임은 여기에 두지 않는다. 자리·크기·각도를 받은 대로 그린다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

// ============================================================

/// 캔버스 글자. 같은 글자를 프레임마다 다시 재지 않도록 잠깐 보관합니다.
abstract final class ElevenInk {
  static final _cache = <(String, TextStyle), TextPainter>{};

  static TextPainter measure(String text, TextStyle style) {
    final key = (text, style);
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length > 160) {
      for (final painter in _cache.values) {
        painter.dispose();
      }
      _cache.clear();
    }
    return _cache[key] = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  /// [center]에 가운데를 맞춰 씁니다. [maxWidth]보다 길면 줄입니다.
  static void text(
    Canvas canvas,
    String text,
    Offset center,
    TextStyle style, {
    double rotation = 0,
    double? maxWidth,
    double opacity = 1,
  }) {
    if (opacity <= 0 || text.isEmpty) return;
    final color = style.color ?? ElevenDeskColors.inkOnCream;
    // 투명도를 잘게 나누면 보관이 소용없으므로 20단계로 맞춥니다.
    final alpha = (opacity * 20).round() / 20;
    final painter = measure(
      text,
      alpha >= 1
          ? style
          : style.copyWith(color: color.withValues(alpha: color.a * alpha)),
    );
    final scale = maxWidth != null && painter.width > maxWidth
        ? maxWidth / painter.width
        : 1.0;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation)
      ..scale(scale);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }
}

/// 타일 한 장. [color]가 null이면 빨간 뒷면이고, [value]는 공개된 숫자만 넘깁니다.
abstract final class ElevenTileArt {
  static void paint(
    Canvas canvas, {
    required Offset center,
    required Size size,
    ElevenTileColor? color,
    int? value,
    double rotation = 0,
    bool valueUpsideDown = false,

    /// 위에서 내려다본 원근. 화면 가운데 쪽으로 옆면이 이만큼 보입니다.
    Offset side = Offset.zero,

    /// 상판에서 떠 있는 정도(0 = 놓임).
    double lift = 0,
    double flip = 1,
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    final w = size.width, h = size.height;
    final radius = Radius.circular(w * .13);
    final face = switch (color) {
      ElevenTileColor.black => ElevenDeskColors.blackFace,
      ElevenTileColor.white => ElevenDeskColors.whiteFace,
      null => ElevenDeskColors.backFace,
    };
    final edge = switch (color) {
      ElevenTileColor.black => ElevenDeskColors.blackSide,
      ElevenTileColor.white => ElevenDeskColors.whiteSide,
      null => ElevenDeskColors.backEdge,
    };
    canvas
      ..save()
      ..translate(center.dx, center.dy);
    if (opacity < 1) {
      canvas.saveLayer(
        Rect.fromCenter(center: Offset.zero, width: w * 2, height: h * 2),
        Paint()..color = ElevenDeskColors.shadow.withValues(alpha: opacity),
      );
    }
    // 그림자: 빛은 왼쪽 아래에서 온다.
    final shadowShift = Offset(
      w * (.095 + lift * .16),
      -w * (.075 + lift * .1),
    );
    canvas
      ..save()
      ..translate(shadowShift.dx + side.dx, shadowShift.dy + side.dy)
      ..rotate(rotation)
      ..scale(flip, 1)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: w * 1.04,
            height: h * 1.03,
          ),
          radius,
        ),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(alpha: .5 - lift * .18)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            w * (.032 + lift * .06),
          ),
      )
      ..restore()
      // 옆면.
      ..save()
      ..translate(side.dx, side.dy)
      ..rotate(rotation)
      ..scale(flip, 1)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: w * 1.035,
            height: h * 1.03,
          ),
          radius,
        ),
        Paint()..color = edge,
      )
      ..restore()
      ..rotate(rotation)
      ..scale(flip, 1);
    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(rrect, Paint()..color = edge);
    final front = rrect.deflate(color == null ? w * .018 : w * .012);
    canvas.drawRRect(front, Paint()..color = face);
    if (color == null) {
      _lattice(canvas, front, w);
    } else {
      paintMarks(canvas, size, color);
      final soft = _soft(color);
      if (value != null) {
        ElevenInk.text(
          canvas,
          '$value',
          // 숫자 글꼴은 글자가 줄 위쪽에 붙어 있어 조금 내린다.
          Offset(0, (valueUpsideDown ? -1 : 1) * w * .035),
          ElevenNoirText.number(w * .5, color: soft, height: 1),
          rotation: valueUpsideDown ? math.pi : 0,
        );
      }
    }
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  static Color _soft(ElevenTileColor color) => switch (color) {
    ElevenTileColor.black => ElevenDeskColors.blackNumber,
    ElevenTileColor.white => ElevenDeskColors.whiteNumber,
  };

  /// 앞면의 안쪽 테두리 선과 두 모서리의 빨간 점입니다. 타일 가운데를 원점으로 그립니다.
  ///
  /// 휴대폰에 늘어놓은 타일도 이것을 써서, 낼 때 무늬가 갑자기 생기지 않게 합니다.
  static void paintMarks(
    Canvas canvas,
    Size size,
    ElevenTileColor color, {
    double opacity = 1,
  }) {
    final w = size.width, h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        Radius.circular(w * .13),
      ).deflate(w * .075),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(.8, w * .009)
        ..color = _soft(color).withValues(
          alpha: (color == ElevenTileColor.black ? .16 : .14) * opacity,
        ),
    );
    final dot = Paint()
      ..color = ElevenDeskColors.tileDot.withValues(
        alpha: ElevenDeskColors.tileDot.a * opacity,
      );
    final r = w * .023;
    for (final s in const [1.0, -1.0]) {
      canvas
        ..drawCircle(Offset(s * w * .25, -s * h * .355), r, dot)
        ..drawCircle(Offset(s * w * .31, -s * h * .328), r, dot);
    }
  }

  static void _lattice(Canvas canvas, RRect front, double w) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .008
      ..color = ElevenDeskColors.backLine.withValues(alpha: .5);
    final box = front.outerRect;
    final step = w * .13;
    canvas
      ..save()
      ..clipRRect(front.deflate(w * .13));
    for (var x = box.left - box.height; x < box.right + box.height; x += step) {
      canvas
        ..drawLine(Offset(x, box.top), Offset(x + box.height, box.bottom), line)
        ..drawLine(
          Offset(x, box.bottom),
          Offset(x + box.height, box.top),
          line,
        );
    }
    canvas
      ..restore()
      ..drawRRect(
        front.deflate(w * .1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .014
          ..color = ElevenDeskColors.backFrame.withValues(alpha: .8),
      );
  }
}

/// 잉크 도장. 두 겹 테두리와 덜 묻은 자국이 있습니다.
abstract final class ElevenStampArt {
  /// [press]는 찍히는 정도(0 = 떠 있어 안 보임, 1 = 찍힘)입니다.
  /// [ink]는 도장 높이에 대한 글자 크기입니다.
  static void paint(
    Canvas canvas, {
    required String text,
    required Offset center,
    required Size size,
    required Color color,
    double rotation = -.1,
    double press = 1,
    double opacity = 1,
    bool stencil = false,
    double ink = .7,
  }) {
    if (press <= 0 || opacity <= 0) return;
    final w = size.width, h = size.height;
    final scale = 1 + (1 - press) * 1.1;
    final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation)
      ..scale(scale)
      ..saveLayer(
        box.inflate(8),
        Paint()
          ..color = color.withValues(
            alpha: (press * 1.4).clamp(0, 1) * opacity,
          ),
      );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = h * .06;
    canvas
      ..drawPath(_worn(box.deflate(h * .04), h * .008, 0), stroke)
      ..drawPath(
        _worn(box.deflate(h * .14), h * .008, 2),
        stroke..strokeWidth = h * .026,
      );
    ElevenInk.text(
      canvas,
      text,
      Offset.zero,
      stencil
          ? ElevenNoirText.number(h * .56, color: color, height: 1)
          : ElevenNoirText.body(
              h * ink,
              weight: FontWeight.w900,
              color: color,
              height: 1.1,
            ),
      maxWidth: w * .8,
    );
    _patchy(canvas, size, text.hashCode);
    canvas
      ..restore()
      ..restore();
  }

  /// 덜 묻은 자국. 글자마다 같은 자리에 찍히도록 고정된 난수를 씁니다.
  static void _patchy(Canvas canvas, Size size, int seed) {
    final random = math.Random(seed);
    final gap = Paint()..blendMode = BlendMode.dstOut;
    for (var i = 0; i < 34; i++) {
      gap.color = ElevenDeskColors.shadow.withValues(
        alpha: .45 + random.nextDouble() * .5,
      );
      canvas.drawCircle(
        Offset(
          (random.nextDouble() - .5) * size.width,
          (random.nextDouble() - .5) * size.height,
        ),
        size.height * (.006 + random.nextDouble() * .014),
        gap,
      );
    }
  }

  /// 나무에 찍힌 큰 제목. 곧은 두 겹 테두리 안을 글자가 꽉 채웁니다.
  static void paintTitle(
    Canvas canvas, {
    required String text,
    required Offset center,
    required Size size,
    required Color color,
    double rotation = 0,
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    final h = size.height;
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: size.width,
      height: h,
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color;
    void frame(double inset, double radius, double width) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.deflate(h * inset),
        Radius.circular(h * radius),
      ),
      stroke..strokeWidth = h * width,
    );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation)
      ..saveLayer(
        box.inflate(h * .05),
        Paint()..color = color.withValues(alpha: opacity),
      );
    frame(.045, .1, .05);
    frame(.105, .065, .015);
    ElevenInk.text(
      canvas,
      text,
      Offset(h * .03, h * .08),
      ElevenNoirText.number(
        h * .675,
        color: color,
        letterSpacing: h * .065,
        height: 1,
      ),
      maxWidth: size.width * .86,
    );
    _patchy(canvas, size, text.hashCode);
    canvas
      ..restore()
      ..restore();
  }

  /// 손으로 깎은 고무처럼 조금 울퉁불퉁한 네모입니다. 같은 도장은 늘 같은 모양입니다.
  static Path _worn(Rect box, double wobble, double phase) {
    final path = Path();
    var started = false;
    void edge(Offset from, Offset to, double shift) {
      final steps = ((to - from).distance / 5).ceil();
      final across =
          Offset(-(to - from).dy, (to - from).dx) / (to - from).distance;
      for (var i = 0; i < steps; i++) {
        final k = i * 5.0 + shift;
        final off = (math.sin(k * .11) + .7 * math.sin(k * .29 + 1.3)) * wobble;
        final p = Offset.lerp(from, to, i / steps)! + across * off;
        started ? path.lineTo(p.dx, p.dy) : path.moveTo(p.dx, p.dy);
        started = true;
      }
    }

    edge(box.topLeft, box.topRight, phase);
    edge(box.topRight, box.bottomRight, phase + 40);
    edge(box.bottomRight, box.bottomLeft, phase + 90);
    edge(box.bottomLeft, box.topLeft, phase + 150);
    return path..close();
  }
}

/// 찢은 표 모양 종이의 외곽선입니다(양옆 톱니).
Path elevenTicketPath(Rect rect) {
  const notch = 5.0;
  final count = (rect.height / (notch * 2.2)).floor();
  final step = rect.height / count;
  final path = Path()..moveTo(rect.left, rect.top);
  path.lineTo(rect.right, rect.top);
  for (var i = 0; i < count; i++) {
    final y = rect.top + step * i;
    path
      ..lineTo(rect.right, y + step * .2)
      ..arcToPoint(
        Offset(rect.right, y + step * .8),
        radius: const Radius.circular(notch),
        clockwise: false,
      )
      ..lineTo(rect.right, y + step);
  }
  path.lineTo(rect.left, rect.bottom);
  for (var i = count - 1; i >= 0; i--) {
    final y = rect.top + step * i;
    path
      ..lineTo(rect.left, y + step * .8)
      ..arcToPoint(
        Offset(rect.left, y + step * .2),
        radius: const Radius.circular(notch),
        clockwise: false,
      )
      ..lineTo(rect.left, y);
  }
  return path..close();
}

/// 표 모양 종이. 태블릿의 '상대 남은 타일'과 뽑기 안내에 씁니다.
class ElevenTicketPainter extends CustomPainter {
  const ElevenTicketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = elevenTicketPath(rect);
    final line = Paint()
      ..color = ElevenDeskColors.paperLine
      ..strokeWidth = 1.2;
    canvas
      ..drawPath(
        path.shift(const Offset(2, 4)),
        Paint()
          ..color = ElevenDeskColors.shadow.withValues(alpha: .35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(path, Paint()..color = ElevenDeskColors.paper)
      ..drawLine(const Offset(5, 5.5), Offset(size.width - 5, 5.5), line)
      ..drawLine(
        Offset(5, size.height - 5.5),
        Offset(size.width - 5, size.height - 5.5),
        line,
      );
  }

  @override
  bool shouldRepaint(ElevenTicketPainter oldDelegate) => false;
}

/// 카드를 잡고 미는 흰 장갑. 손가락이 [up] 방향(라디안)을 향합니다.
abstract final class ElevenGloveArt {
  static void paint(
    Canvas canvas, {
    required Offset center,
    required double size,
    required bool left,
    double up = -math.pi / 2,
    double opacity = 1,
  }) {
    if (opacity <= 0) return;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(up + math.pi / 2)
      ..scale(left ? size : -size, size);
    final alpha = opacity.clamp(0.0, 1.0);
    final white = Paint()
      ..color = ElevenDeskColors.glove.withValues(alpha: alpha);
    final shade = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .035
      ..color = ElevenDeskColors.gloveShade.withValues(alpha: alpha);
    canvas.drawOval(
      const Rect.fromLTWH(-.42, -.3, .98, .95),
      Paint()
        ..color = ElevenDeskColors.shadow.withValues(alpha: .28 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .06),
    );
    void capsule(Rect rect, double angle) {
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: rect.width,
          height: rect.height,
        ),
        Radius.circular(rect.shortestSide / 2),
      );
      canvas
        ..save()
        ..translate(rect.center.dx, rect.center.dy)
        ..rotate(angle)
        ..drawRRect(r, white)
        ..drawRRect(r, shade)
        ..restore();
    }

    // 소매 → 엄지 → 손가락 → 손바닥.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-.27, .3, .54, .22),
        const Radius.circular(.08),
      ),
      Paint()..color = ElevenDeskColors.cuff.withValues(alpha: alpha),
    );
    capsule(const Rect.fromLTWH(-.5, -.12, .2, .42), -.75);
    for (var i = 0; i < 4; i++) {
      capsule(
        Rect.fromLTWH(
          -.35 + i * .175,
          i == 0 || i == 3 ? -.42 : -.48,
          .19,
          .42,
        ),
        (i - 1.5) * .06,
      );
    }
    final palm = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-.34, -.16, .68, .5),
      const Radius.circular(.2),
    );
    canvas
      ..drawRRect(palm, white)
      ..drawArc(
        const Rect.fromLTWH(-.34, -.1, .68, .44),
        .2,
        math.pi - .4,
        false,
        shade,
      )
      ..restore();
  }
}

/// 부딪치거나 놓일 때 이는 먼지입니다. [t]는 0–1.
void paintElevenDust(
  Canvas canvas,
  Offset center,
  double t, {
  double spread = 120,
  double size = 16,
  int seed = 7,
}) {
  if (t <= 0 || t >= 1) return;
  final random = math.Random(seed);
  final out = 1 - math.pow(1 - t, 3).toDouble();
  for (var i = 0; i < 14; i++) {
    final angle = i / 14 * math.pi * 2 + random.nextDouble() * .5;
    final reach = spread * (.55 + random.nextDouble() * .5) * out;
    final r = size * (.5 + random.nextDouble() * .7) * (.6 + out * .8);
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * reach,
      r,
      Paint()
        ..color = ElevenDeskColors.dust.withValues(alpha: .34 * (1 - t))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .35),
    );
  }
}

/// 이긴 사람 왕관. [foot]은 왕관 아랫부분 가운데입니다.
void paintElevenCrown(
  Canvas canvas,
  Offset foot,
  double width, {
  double rotation = 0,
}) {
  final w = width, h = width * .78;
  canvas
    ..save()
    ..translate(foot.dx, foot.dy)
    ..rotate(rotation);
  // 뾰족한 끝 다섯 개. 가운데가 가장 높고 가장자리로 갈수록 낮다.
  const tips = [(-.5, .66), (-.27, .86), (0.0, 1.0), (.27, .86), (.5, .66)];
  final path = Path()..moveTo(-w * .42, 0);
  for (final (i, (x, y)) in tips.indexed) {
    if (i > 0) path.lineTo(w * (x + tips[i - 1].$1) / 2, -h * .44);
    path.lineTo(w * x, -h * y);
  }
  path
    ..lineTo(w * .42, 0)
    ..quadraticBezierTo(0, h * .16, -w * .42, 0)
    ..close();
  canvas
    ..drawPath(
      path.shift(Offset(w * .08, w * .04)),
      Paint()
        ..color = ElevenDeskColors.shadow.withValues(alpha: .3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .05),
    )
    ..drawPath(path, Paint()..color = ElevenDeskColors.crown)
    ..save()
    ..clipPath(path)
    ..drawRect(
      Rect.fromLTWH(0, -h, w * .6, h * 1.2),
      Paint()..color = ElevenDeskColors.crownShade.withValues(alpha: .38),
    )
    ..restore()
    ..drawPath(
      Path()
        ..moveTo(-w * .44, -h * .14)
        ..quadraticBezierTo(0, h * .04, w * .44, -h * .14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .045
        ..color = ElevenDeskColors.crownShade,
    );
  final jewel = Paint()..color = ElevenDeskColors.stampRed;
  for (final (x, y) in tips) {
    canvas.drawCircle(Offset(w * x, -h * (y + .02)), w * .052, jewel);
  }
  canvas
    ..drawCircle(Offset(0, -h * .24), w * .06, jewel)
    ..drawLine(
      Offset(-w * .3, -h * .12),
      Offset(-w * .33, -h * .5),
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * .05
        ..color = ElevenDeskColors.crownShine.withValues(alpha: .7),
    );
  canvas.restore();
}

/// 사방으로 튀었다가 내려앉는 색종이입니다. [t]는 0–1(1이면 바닥에 놓임).
void paintElevenConfetti(Canvas canvas, Offset center, double t) {
  if (t <= 0) return;
  final random = math.Random(11);
  final out = 1 - math.pow(1 - t.clamp(0.0, 1.0), 3).toDouble();
  for (var i = 0; i < 34; i++) {
    final side = i.isEven ? 1.0 : -1.0;
    final x = side * (30 + random.nextDouble() * 230);
    final y = -95 + random.nextDouble() * 175;
    final spin = random.nextDouble() * math.pi * 2 + (1 - out) * 9;
    canvas
      ..save()
      ..translate(
        center.dx + x * out,
        center.dy + y * out - ElevenEase.hump(t) * 60,
      )
      ..rotate(spin)
      ..drawRect(
        const Rect.fromLTWH(-8, -5.5, 16, 11),
        Paint()
          ..color =
              ElevenDeskColors.confetti[i % ElevenDeskColors.confetti.length],
      )
      ..restore();
  }
}

/// 손으로 그은 듯한 빨간 동그라미. [progress]만큼 그려집니다.
void paintElevenRedCircle(
  Canvas canvas,
  Offset center,
  double radius, {
  double progress = 1,
  double width = 4.2,
  bool rough = false,
  double opacity = 1,
}) {
  if (progress <= 0 || opacity <= 0) return;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = width
    ..color = ElevenDeskColors.ring.withValues(alpha: opacity);
  final turns = rough ? 1.14 : 1.0;
  final path = Path();
  final steps = (96 * progress).ceil();
  for (var i = 0; i <= steps; i++) {
    final k = i / 96;
    final angle = -math.pi / 2 - .35 + k * math.pi * 2 * turns;
    final r = radius * (rough ? 1 + .045 * math.sin(k * 7) - .06 * k : 1);
    final p =
        center +
        Offset(math.cos(angle) * r, math.sin(angle) * r * (rough ? .97 : 1));
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(path, paint);
}
