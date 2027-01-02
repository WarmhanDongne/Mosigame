// [game_menu_style.dart] 는 게임 중 메뉴·설정·나가기가 함께 쓰는 색과 치수를 모은 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Design] : 로비와 같은 흰 판·보라 버튼. 모든 게임이 같은 모양을 씁니다
//
// 게임마다 색을 바꾸지 않습니다. 모양을 바꿀 때는 이 파일만 고치면 모든 게임에 반영됩니다.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 게임 중 메뉴의 디자인 값입니다(시안 태블릿 1194×834, 휴대폰 390×844).
abstract final class GameMenuStyle {
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1E1B2E);
  static const muted = Color(0xFF55516A);
  static const primary = Color(0xFF5B47E0);
  static const primaryDeep = Color(0xFF4B37C9);
  static const primarySoft = Color(0xFFEEEAFE);
  static const panel = Color(0xFFF5F3FE);
  static const line = Color(0xFFEAE6FA);
  static const track = Color(0xFFE4DFFA);
  static const danger = Color(0xFFC4232F);
  static const dangerText = Color(0xFFB3202E);
  static const dangerSoft = Color(0xFFFDE9EC);
  static const success = Color(0xFF1F7A50);

  static const tabletDesign = Size(1194, 834);

  /// 태블릿 시안 크기에 대한 배율입니다. 아주 작은 화면에서도 버튼을 누를 수 있게
  /// 아래쪽을 막습니다.
  static double tabletScale(Size size) => math
      .min(size.width / tabletDesign.width, size.height / tabletDesign.height)
      .clamp(.8, 1.5);

  static List<BoxShadow> float([double scale = 1]) => [
    BoxShadow(
      color: ink.withValues(alpha: .28),
      blurRadius: 18 * scale,
      offset: Offset(0, 6 * scale),
    ),
  ];

  static List<BoxShadow> raised([double scale = 1]) => [
    BoxShadow(
      color: ink.withValues(alpha: .34),
      blurRadius: 32 * scale,
      offset: Offset(0, 12 * scale),
    ),
  ];

  static final List<BoxShadow> cta = [
    BoxShadow(
      color: primary.withValues(alpha: .26),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  static TextStyle text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = ink,
    double height = 1.4,
    double? letterSpacing,
  }) => MosiFonts.sans(
    size: size,
    weight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// 메뉴에서 쓰는 선 그림입니다(24×24 좌표).
enum GameMenuGlyph { menu, rules, settings, leave, restart, stop }

class GameMenuIcon extends StatelessWidget {
  const GameMenuIcon(
    this.glyph, {
    super.key,
    this.size = 24,
    this.color = GameMenuStyle.ink,
  });

  final GameMenuGlyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(glyph, color),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final GameMenuGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = glyph == GameMenuGlyph.menu ? 2.8 : 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (glyph) {
      case GameMenuGlyph.menu:
        for (final y in const [7.5, 12.0, 16.5]) {
          path
            ..moveTo(5, y)
            ..lineTo(19, y);
        }
      case GameMenuGlyph.rules:
        path
          ..moveTo(12, 6.5)
          ..cubicTo(10.4, 5.2, 8.2, 4.6, 4.5, 4.6)
          ..lineTo(4.5, 17.8)
          ..cubicTo(8.2, 17.8, 10.4, 18.4, 12, 19.7)
          ..cubicTo(13.6, 18.4, 15.8, 17.8, 19.5, 17.8)
          ..lineTo(19.5, 4.6)
          ..cubicTo(15.8, 4.6, 13.6, 5.2, 12, 6.5)
          ..lineTo(12, 19.7);
      case GameMenuGlyph.settings:
        path
          ..moveTo(4, 7.5)
          ..lineTo(13, 7.5)
          ..moveTo(18.5, 7.5)
          ..lineTo(20, 7.5)
          ..moveTo(4, 16.5)
          ..lineTo(5.5, 16.5)
          ..moveTo(11, 16.5)
          ..lineTo(20, 16.5)
          ..addOval(
            Rect.fromCircle(center: const Offset(15.7, 7.5), radius: 2.6),
          )
          ..addOval(
            Rect.fromCircle(center: const Offset(8.3, 16.5), radius: 2.6),
          );
      case GameMenuGlyph.leave:
        path
          ..moveTo(13.5, 4.5)
          ..lineTo(6.8, 4.5)
          ..quadraticBezierTo(5, 4.5, 5, 6.3)
          ..lineTo(5, 17.7)
          ..quadraticBezierTo(5, 19.5, 6.8, 19.5)
          ..lineTo(13.5, 19.5)
          ..moveTo(10.5, 12)
          ..lineTo(20, 12)
          ..moveTo(16.5, 8.3)
          ..lineTo(20.2, 12)
          ..lineTo(16.5, 15.7);
      case GameMenuGlyph.restart:
        path
          ..addArc(
            Rect.fromCircle(center: const Offset(12, 12), radius: 7.5),
            0,
            math.pi * 1.74,
          )
          ..moveTo(19.8, 3.6)
          ..lineTo(19.8, 7.6)
          ..lineTo(15.8, 7.6);
      case GameMenuGlyph.stop:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6, 6, 12, 12),
            const Radius.circular(3.2),
          ),
          Paint()..color = color,
        );
        return;
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// 메뉴 판 안의 한 줄(그림 + 글자)입니다.
class GameMenuItem extends StatelessWidget {
  const GameMenuItem({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.color = GameMenuStyle.ink,
    this.height = 56,
    this.gap = 12,
    this.scale = 1,
    this.focusNode,
  });

  final FocusNode? focusNode;
  final GameMenuGlyph glyph;
  final String label;
  final VoidCallback onPressed;
  final Color color;
  final double height;
  final double gap;
  final double scale;

  @override
  Widget build(BuildContext context) => MosiPressable(
    semanticLabel: label,
    onPressed: onPressed,
    focusNode: focusNode,
    builder: (_, pressed) => AnimatedContainer(
      duration: MosiMotion.press,
      height: height * scale,
      padding: EdgeInsets.symmetric(horizontal: 16 * scale),
      decoration: BoxDecoration(
        color: pressed
            ? GameMenuStyle.panel
            : GameMenuStyle.panel.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(height * scale / 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameMenuIcon(glyph, size: 24 * scale, color: color),
          SizedBox(width: gap * scale),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MosiText(
                label,
                maxLines: 1,
                style: GameMenuStyle.text(
                  17 * scale,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 설정·나가기 창의 버튼입니다.
class GameMenuButton extends StatelessWidget {
  const GameMenuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = GameMenuStyle.primary,
    this.foreground = GameMenuStyle.surface,
    this.height = 60,
    this.radius = 18,
    this.fontSize = 17,
    this.shadow = false,
    this.padding = 16,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final double height;
  final double radius;
  final double fontSize;
  final bool shadow;
  final double padding;

  @override
  Widget build(BuildContext context) => MosiPressable(
    semanticLabel: label,
    onPressed: onPressed,
    builder: (_, pressed) => AnimatedScale(
      scale: pressed ? .96 : 1,
      duration: MosiMotion.press,
      child: Container(
        height: height,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: padding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow ? GameMenuStyle.cta : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: MosiText(
            label,
            maxLines: 1,
            style: GameMenuStyle.text(
              fontSize,
              weight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ),
      ),
    ),
  );
}
