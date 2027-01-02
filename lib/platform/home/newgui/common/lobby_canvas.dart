import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 시안 캔버스의 한 점을 실제 화면 좌표로 바꾸는 계산기입니다.
///
/// 시안은 태블릿 1194×834, 휴대폰 390×844에서 그려졌습니다. 실제 기기는 비율이
/// 조금씩 다르므로 **짧은 쪽 비율**로 모든 치수를 줄이고, 화면 가장자리에
/// 붙는 요소는 실제 가장자리에 붙입니다. 그래서 어떤 기기에서도 시안과 같은
/// 비율·같은 여백으로 보입니다.
@immutable
class LobbyMetrics {
  const LobbyMetrics({required this.size, required this.design});

  /// 실제로 그릴 수 있는 크기입니다.
  final Size size;

  /// 시안을 그린 캔버스 크기입니다.
  final Size design;

  double get scale {
    final fit = math.min(
      size.width / design.width,
      size.height / design.height,
    );
    // 시안과 거의 같은 비율이면 그대로 그립니다. 조금만 어긋나도 글자 폭이 반올림돼
    // 줄이 다른 곳에서 바뀝니다.
    return (fit - 1).abs() < _sameSize ? 1 : fit;
  }

  static const double _sameSize = .005;

  /// 시안 치수(px)를 실제 치수로 바꿉니다.
  double px(double value) => value * scale;

  EdgeInsets insets({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) => EdgeInsets.only(
    left: px(left),
    top: px(top),
    right: px(right),
    bottom: px(bottom),
  );

  /// 시안 좌표(캔버스 왼쪽 위 기준)를 화면 중앙 정렬 좌표로 바꿉니다.
  /// 구체처럼 가운데를 기준으로 놓인 요소에 사용합니다.
  double centeredLeft(double x, double width) =>
      size.width / 2 +
      (x + width / 2 - design.width / 2) * scale -
      px(width) / 2;

  double centeredTop(double y, double height) =>
      size.height / 2 +
      (y + height / 2 - design.height / 2) * scale -
      px(height) / 2;

  static LobbyMetrics of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_LobbyMetricsScope>();
    assert(scope != null, 'LobbyCanvas 안에서만 LobbyMetrics를 읽을 수 있습니다.');
    return scope!.metrics;
  }
}

/// 시안 배경(위→아래 그라데이션) 위에 비율을 맞춘 화면을 올립니다.
class LobbyCanvas extends StatelessWidget {
  const LobbyCanvas({
    super.key,
    required this.design,
    required this.builder,
    this.clip = true,
  });

  /// 시안 캔버스 크기입니다. [LobbyProtoStyle.tabletCanvas] 등을 넘깁니다.
  final Size design;
  final Widget Function(BuildContext context, LobbyMetrics metrics) builder;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LobbyProtoStyle.canvas),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = LobbyMetrics(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            design: design,
          );
          final content = _LobbyMetricsScope(
            metrics: metrics,
            // 행사가 시작되거나 끝나면 색을 이미 읽은 위젯까지 새로 만듭니다.
            child: Builder(
              key: ValueKey(SpecialDayThemeScope.of(context).id),
              builder: (context) => builder(context, metrics),
            ),
          );
          return clip ? ClipRect(child: content) : content;
        },
      ),
    );
  }
}

/// 바탕 없이 [metrics]만 아래에 알려 줍니다.
///
/// 팝업처럼 [LobbyCanvas] 밖(다른 경로)에 그려지는 위젯이 시안 비율을 쓸 때
/// 사용합니다.
class LobbyMetricsScope extends StatelessWidget {
  const LobbyMetricsScope({
    super.key,
    required this.metrics,
    required this.child,
  });

  final LobbyMetrics metrics;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _LobbyMetricsScope(metrics: metrics, child: child);
}

class _LobbyMetricsScope extends InheritedWidget {
  const _LobbyMetricsScope({required this.metrics, required super.child});

  final LobbyMetrics metrics;

  @override
  bool updateShouldNotify(_LobbyMetricsScope oldWidget) =>
      oldWidget.metrics.size != metrics.size ||
      oldWidget.metrics.design != metrics.design;
}
