import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';

/// 게임에서 나갈 때도 앱의 기본 화면 이동(대각 와이프)을 씁니다.
const gameExitTransitionDuration = MosiTransitions.exit;

/// 게임 화면 route입니다. 들어오고 나갈 때 기본 화면 이동을 씁니다.
class GameExitMaterialPageRoute<T> extends MosiPageRoute<T> {
  GameExitMaterialPageRoute({required super.builder, super.settings});

  /// 게임은 서버 퇴장 처리를 거치는 명시적 종료 동작으로만 닫습니다.
  ///
  /// iOS의 왼쪽 가장자리 뒤로가기 제스처가 라우트를 직접 pop하면 게임 세션
  /// 정리와 퇴장 확인을 건너뛸 수 있으므로 interactive pop만 차단합니다.
  /// `Navigator.pop`을 사용하는 기존 종료 흐름은 그대로 동작합니다.
  @override
  bool get popGestureEnabled => false;

  /// Android 시스템 뒤로가기와 `Navigator.maybePop`은 게임의 명시적 종료
  /// 절차를 건너뛰므로 막습니다. 게임 안의 종료 버튼이 사용하는
  /// `Navigator.pop`은 [popDisposition]과 무관하게 그대로 동작합니다.
  @override
  RoutePopDisposition get popDisposition => RoutePopDisposition.doNotPop;
}

/// 자리 배치에서 화면을 다 덮은 게임 표지를 이어받아, 표지가 걷히며 게임이
/// 드러납니다. 나갈 때는 기본 화면 이동을 씁니다.
class GameCoverEntryPageRoute<T> extends PageRouteBuilder<T> {
  /// [cover]는 자리 배치 연출의 마지막 모습과 같은 전체 화면 그림입니다.
  GameCoverEntryPageRoute({
    required super.pageBuilder,
    required WidgetBuilder cover,
  }) : super(
         transitionDuration: MosiTransitions.coverLift,
         reverseTransitionDuration: gameExitTransitionDuration,
         transitionsBuilder: (context, animation, _, child) => MosiDiagonalWipe(
           animation: animation,
           reverseOnly: true,
           child: _CoverLift(animation: animation, cover: cover, child: child),
         ),
       );

  @override
  bool get popGestureEnabled => false;

  @override
  RoutePopDisposition get popDisposition => RoutePopDisposition.doNotPop;
}

class _CoverLift extends StatelessWidget {
  const _CoverLift({
    required this.animation,
    required this.cover,
    required this.child,
  });

  final Animation<double> animation;
  final WidgetBuilder cover;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        // 표지가 사라져도 게임은 같은 자리에 있어 다시 만들어지지 않습니다.
        child!,
        if (animation.status == AnimationStatus.forward)
          // 다 걷히기 전에는 게임을 누를 수 없습니다.
          AbsorbPointer(
            child: Opacity(
              opacity:
                  1 - MosiTransitions.enterCurve.transform(animation.value),
              child: cover(context),
            ),
          ),
      ],
    ),
  );
}

/// 게임 퇴장 때 쓰는 마름모 무늬 대각선 덮개를 [coverage](0~1)만큼 그립니다.
///
/// 0이면 아무것도 그리지 않고 1이면 전체를 덮습니다. 전체 화면 전환이 아니라
/// 일부 영역만 같은 연출로 가릴 때 씁니다.
class GameExitPatternLayer extends StatelessWidget {
  const GameExitPatternLayer({
    super.key,
    required this.coverage,
    this.color = _gameExitCoverColor,
    this.diamondColor = _gameExitDiamondColor,
    this.dotColor = _gameExitDotColor,
    this.spacing = _gameExitSpacing,
    this.diamondRadius = _gameExitDiamondRadius,
  });

  final double coverage;

  /// 무늬 사이 간격과 마름모 크기입니다. 기본값은 게임 퇴장 연출의 값입니다.
  final double spacing;
  final double diamondRadius;

  /// 덮개 바탕색입니다. 기본값은 게임 퇴장 연출의 남색입니다.
  final Color color;

  /// 마름모와 점의 색입니다. 기본값은 게임 퇴장 연출의 색입니다.
  final Color diamondColor;
  final Color dotColor;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GameExitPatternPainter(
      coverage,
      color: color,
      diamondColor: diamondColor,
      dotColor: dotColor,
      spacing: spacing,
      diamondRadius: diamondRadius,
    ),
    child: const SizedBox.expand(),
  );
}

const Color _gameExitCoverColor = Color(0xFF0E0A3D);
const Color _gameExitDiamondColor = Color(0x66F7F4EC);
const Color _gameExitDotColor = Color(0x888A78F8);
const double _gameExitSpacing = 42;
const double _gameExitDiamondRadius = 6;

class _GameExitPatternPainter extends CustomPainter {
  const _GameExitPatternPainter(
    this.coverage, {
    this.color = _gameExitCoverColor,
    this.diamondColor = _gameExitDiamondColor,
    this.dotColor = _gameExitDotColor,
    this.spacing = _gameExitSpacing,
    this.diamondRadius = _gameExitDiamondRadius,
  });

  final double coverage;
  final double spacing;
  final double diamondRadius;
  final Color color;
  final Color diamondColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (coverage <= 0 || size.isEmpty) return;
    canvas.save();
    canvas.clipPath(_coveragePath(size, coverage));
    canvas.drawRect(Offset.zero & size, Paint()..color = color);

    final diamond = Paint()..color = diamondColor;
    final dot = Paint()..color = dotColor;
    var row = 0;
    for (var y = 0.0; y < size.height + spacing; y += spacing) {
      final shift = row.isEven ? 0.0 : spacing / 2;
      for (var x = -spacing + shift; x < size.width + spacing; x += spacing) {
        final center = Offset(x, y);
        final tile = Path()
          ..moveTo(center.dx, center.dy - diamondRadius)
          ..lineTo(center.dx + diamondRadius, center.dy)
          ..lineTo(center.dx, center.dy + diamondRadius)
          ..lineTo(center.dx - diamondRadius, center.dy)
          ..close();
        canvas.drawPath(tile, diamond);
        canvas.drawCircle(
          center + Offset(spacing * .38, spacing * .38),
          1.5,
          dot,
        );
      }
      row += 1;
    }
    canvas.restore();
  }

  Path _coveragePath(Size size, double progress) {
    if (progress >= 1) return Path()..addRect(Offset.zero & size);

    final limit = (size.width + size.height) * progress;
    final corners = <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];
    final clipped = <Offset>[];
    for (var i = 0; i < corners.length; i++) {
      final start = corners[i];
      final end = corners[(i + 1) % corners.length];
      final startValue = start.dx + size.height - start.dy - limit;
      final endValue = end.dx + size.height - end.dy - limit;
      if (startValue <= 0) clipped.add(start);
      if ((startValue < 0 && endValue > 0) ||
          (startValue > 0 && endValue < 0)) {
        final fraction = startValue / (startValue - endValue);
        clipped.add(Offset.lerp(start, end, fraction)!);
      }
    }
    return Path()..addPolygon(clipped, true);
  }

  @override
  bool shouldRepaint(covariant _GameExitPatternPainter oldDelegate) =>
      oldDelegate.coverage != coverage ||
      oldDelegate.color != color ||
      oldDelegate.diamondColor != diamondColor ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.spacing != spacing ||
      oldDelegate.diamondRadius != diamondRadius;
}
