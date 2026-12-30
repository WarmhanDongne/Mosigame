// [noir_icons.dart] 는 시안 A의 선 아이콘(나가기·규칙 책·설정 톱니)을 그리는 공통 위젯이다.
//
// 시안 svg는 선 아이콘이다: 휴대폰 나가기 22×22 stroke 2.6, 태블릿 메뉴 34×34 stroke 2.4,
// 색 #141414(screens.md 2-1·2-2). 측정 자료에 경로 원문이 없어 같은 크기·굵기로 다시 그렸다.
// 아이콘 글꼴을 쓰지 않으므로 테스트 스크린샷에서도 그대로 보인다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

// ============================================================

enum ElevenNoirIconKind {
  /// 휴대폰 나가기(오른쪽 문틀 + 왼쪽 화살표).
  exit,

  /// 태블릿 “게임 규칙 열기”(펼친 책).
  rules,

  /// 태블릿 “게임 설정 열기”(톱니).
  settings,

  /// T13 다시하기(되돌림 화살표). svg `M20 12a8 8 0 1 1-2.3-5.6`, `M20 4v5h-5`.
  restart,

  /// T13 HOME(집). svg `M3 11 12 4l9 7`, `M5 10v10h14V10`, `M10 20v-5h4v5`.
  home,
}

class ElevenNoirIcon extends StatelessWidget {
  const ElevenNoirIcon(
    this.kind, {
    super.key,
    this.size = ElevenNoirIconSpec.phoneSize,
    this.strokeWidth = ElevenNoirIconSpec.phoneStroke,
    this.color = ElevenNoirColors.ink,
  });

  /// 태블릿 메뉴 아이콘(34×34, stroke 2.4).
  const ElevenNoirIcon.tablet(this.kind, {super.key})
    : size = ElevenNoirIconSpec.tabletSize,
      strokeWidth = ElevenNoirIconSpec.tabletStroke,
      color = ElevenNoirColors.ink;

  final ElevenNoirIconKind kind;
  final double size;
  final double strokeWidth;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _IconPainter(
        kind,
        strokeWidth,
        color,
        mosiTheme: MosiColorTheme.of(context),
      ),
    ),
  );
}

class _IconPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _IconPainter(
    this.kind,
    this.strokeWidth,
    this.color, {
    this.mosiTheme = MosiColorTheme.base,
  });

  final ElevenNoirIconKind kind;
  final double strokeWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 24 단위 격자로 그린 뒤 크기에 맞춘다(svg viewBox 0 0 24 24와 같은 방식).
    final scale = size.width / 24;
    canvas.scale(scale);
    final paint = Paint()
      ..color = mosiTheme.resolve(color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth / scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (kind) {
      case ElevenNoirIconKind.exit:
        canvas.drawPath(
          Path()
            ..moveTo(14, 4)
            ..lineTo(19, 4)
            ..lineTo(19, 20)
            ..lineTo(14, 20),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(15, 12)
            ..lineTo(5, 12)
            ..moveTo(9, 8)
            ..lineTo(5, 12)
            ..lineTo(9, 16),
          paint,
        );
      case ElevenNoirIconKind.rules:
        canvas.drawPath(
          Path()
            ..moveTo(12, 6)
            ..quadraticBezierTo(8, 4, 3, 5)
            ..lineTo(3, 19)
            ..quadraticBezierTo(8, 18, 12, 20)
            ..quadraticBezierTo(16, 18, 21, 19)
            ..lineTo(21, 5)
            ..quadraticBezierTo(16, 4, 12, 6)
            ..lineTo(12, 20),
          paint,
        );
      case ElevenNoirIconKind.settings:
        canvas.drawCircle(const Offset(12, 12), 3.1, paint);
        // 톱니 여섯 개: 안쪽 두 점과 바깥 두 점을 60°마다 잇는다.
        final gear = Path();
        for (var i = 0; i < 6; i++) {
          for (final (turn, r) in const [
            (-39.0, 7.0),
            (-13.0, 10.4),
            (13.0, 10.4),
            (39.0, 7.0),
          ]) {
            final a = (i * 60 + 30 + turn * .75) * math.pi / 180;
            final p = Offset(12 + r * math.cos(a), 12 + r * math.sin(a));
            i == 0 && turn == -39
                ? gear.moveTo(p.dx, p.dy)
                : gear.lineTo(p.dx, p.dy);
          }
        }
        canvas.drawPath(gear..close(), paint);
      case ElevenNoirIconKind.restart:
        // 반지름 8 원호: (20,12)에서 시계 방향으로 큰 호를 돌아 (17.7,6.4)까지.
        const start = 0.0;
        final end = math.atan2(6.4 - 12, 17.7 - 12) + 2 * math.pi;
        canvas
          ..drawArc(
            Rect.fromCircle(center: const Offset(12, 12), radius: 8),
            start,
            end - start,
            false,
            paint,
          )
          ..drawPath(
            Path()
              ..moveTo(20, 4)
              ..lineTo(20, 9)
              ..lineTo(15, 9),
            paint,
          );
      case ElevenNoirIconKind.home:
        canvas.drawPath(
          Path()
            ..moveTo(3, 11)
            ..lineTo(12, 4)
            ..lineTo(21, 11)
            ..moveTo(5, 10)
            ..lineTo(5, 20)
            ..lineTo(19, 20)
            ..lineTo(19, 10)
            ..moveTo(10, 20)
            ..lineTo(10, 15)
            ..lineTo(14, 15)
            ..lineTo(14, 20),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme ||
      (kind != oldDelegate.kind ||
          strokeWidth != oldDelegate.strokeWidth ||
          color != oldDelegate.color);
}
