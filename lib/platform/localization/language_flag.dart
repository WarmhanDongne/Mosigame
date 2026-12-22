import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:project00/platform/theme/locale_modal_style.dart';
import 'locale_settings.dart';

/// Small vector flags. Drawing coordinates are normalized to the flag's ratio,
/// rather than pixel positions that can fall outside a bordered widget.
class LanguageFlag extends StatelessWidget {
  const LanguageFlag({super.key, required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: LocaleModalStyle.flagSize,
    child: Center(
      child: AspectRatio(
        aspectRatio: language == AppLanguage.english ? 2 : 1.5,
        child: Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LocaleModalStyle.flagRadius),
            border: Border.all(
              color: LanguageFlagColors.ink,
              width: LocaleModalStyle.flagBorderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LocaleModalStyle.flagRadius),
          ),
          child: CustomPaint(painter: _FlagPainter(language)),
        ),
      ),
    ),
  );
}

class _FlagPainter extends CustomPainter {
  const _FlagPainter(this.language);
  final AppLanguage language;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final height = language == AppLanguage.english ? 15.0 : 20.0;
    canvas.scale(size.width / 30, size.height / height);
    canvas.clipRect(Rect.fromLTWH(0, 0, 30, height));
    switch (language) {
      case AppLanguage.korean:
        _korea(canvas);
      case AppLanguage.english:
        _uk(canvas);
      case AppLanguage.simplifiedChinese:
      case AppLanguage.traditionalChinese:
        _china(canvas);
    }
    canvas.restore();
  }

  void _korea(Canvas canvas) {
    final paint = Paint()..color = LanguageFlagColors.paper;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 30, 20), paint);
    canvas.save();
    canvas.translate(15, 10);
    canvas.rotate(math.atan2(2, 3));
    paint.color = LanguageFlagColors.koreaBlue;
    canvas.drawCircle(Offset.zero, 5, paint);
    paint.color = LanguageFlagColors.koreaRed;
    canvas.drawArc(
      const Rect.fromLTWH(-5, -5, 10, 10),
      math.pi,
      math.pi,
      true,
      paint,
    );
    canvas.drawCircle(const Offset(-2.5, 0), 2.5, paint);
    paint.color = LanguageFlagColors.koreaBlue;
    canvas.drawCircle(const Offset(2.5, 0), 2.5, paint);
    canvas.restore();
    final angle = math.atan2(3, 2);
    _trigram(canvas, const Offset(6.5, 4.5), -angle, [false, false, false]);
    _trigram(canvas, const Offset(23.5, 4.5), angle, [true, false, true]);
    _trigram(canvas, const Offset(6.5, 15.5), angle, [false, true, false]);
    _trigram(canvas, const Offset(23.5, 15.5), -angle, [true, true, true]);
  }

  void _trigram(Canvas canvas, Offset center, double angle, List<bool> broken) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final paint = Paint()..color = LanguageFlagColors.ink;
    for (var i = 0; i < 3; i++) {
      final y = (i - 1) * 1.2 - .4;
      if (broken[i]) {
        canvas.drawRect(Rect.fromLTWH(-2.5, y, 2.05, .8), paint);
        canvas.drawRect(Rect.fromLTWH(.45, y, 2.05, .8), paint);
      } else {
        canvas.drawRect(Rect.fromLTWH(-2.5, y, 5, .8), paint);
      }
    }
    canvas.restore();
  }

  void _uk(Canvas canvas) {
    final paint = Paint()..color = LanguageFlagColors.ukBlue;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 30, 15), paint);
    paint
      ..color = LanguageFlagColors.paper
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, const Offset(30, 15), paint);
    canvas.drawLine(const Offset(30, 0), const Offset(0, 15), paint);
    // Counterchanged red saltire: offset on each half of the white diagonals.
    for (final (clip, start, end) in const [
      (Rect.fromLTWH(0, 0, 15, 7.5), Offset(0, .55), Offset(15, 8.05)),
      (Rect.fromLTWH(15, 7.5, 15, 7.5), Offset(15, 6.95), Offset(30, 14.45)),
      (Rect.fromLTWH(15, 0, 15, 7.5), Offset(15, 6.95), Offset(30, -.55)),
      (Rect.fromLTWH(0, 7.5, 15, 7.5), Offset(0, 15.55), Offset(15, 8.05)),
    ]) {
      canvas.save();
      canvas.clipRect(clip);
      paint
        ..color = LanguageFlagColors.ukRed
        ..strokeWidth = 1;
      canvas.drawLine(start, end, paint);
      canvas.restore();
    }
    paint
      ..style = PaintingStyle.fill
      ..color = LanguageFlagColors.paper;
    canvas.drawRect(const Rect.fromLTWH(12.5, 0, 5, 15), paint);
    canvas.drawRect(const Rect.fromLTWH(0, 5, 30, 5), paint);
    paint.color = LanguageFlagColors.ukRed;
    canvas.drawRect(const Rect.fromLTWH(13.5, 0, 3, 15), paint);
    canvas.drawRect(const Rect.fromLTWH(0, 6, 30, 3), paint);
  }

  void _china(Canvas canvas) {
    final paint = Paint()..color = LanguageFlagColors.chinaRed;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 30, 20), paint);
    paint.color = LanguageFlagColors.chinaYellow;
    const large = Offset(5, 5);
    canvas.drawPath(_star(large, 3, -math.pi / 2), paint);
    for (final center in const [
      Offset(10, 2),
      Offset(12, 4),
      Offset(12, 7),
      Offset(10, 9),
    ]) {
      final towardLarge = math.atan2(
        large.dy - center.dy,
        large.dx - center.dx,
      );
      canvas.drawPath(_star(center, 1, towardLarge), paint);
    }
  }

  Path _star(Offset center, double radius, double angle) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? radius : radius * .381966;
      final a = angle + i * math.pi / 5;
      final point = center + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _FlagPainter oldDelegate) =>
      language != oldDelegate.language;
}
