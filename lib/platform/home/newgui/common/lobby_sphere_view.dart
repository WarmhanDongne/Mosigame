import 'package:flutter/material.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';

/// 구에 함께 떠 있는 판(설명 카드·언어판)입니다.
@immutable
class LobbySphereOverlay {
  const LobbySphereOverlay({
    required this.longitude,
    required this.child,
    this.opacity = 1,
    this.size = const Size(LobbySphereGeometry.card, LobbySphereGeometry.card),
    this.scale = .7,
    this.distance = 992,
    this.interactive = false,
  });

  final double longitude;
  final Widget child;
  final double opacity;
  final Size size;
  final double scale;
  final double distance;

  /// 눌림을 받을지입니다. 보이지 않을 때는 누를 수 없습니다.
  final bool interactive;
}

/// 시안의 구체 갤러리를 그립니다.
///
/// 계산은 [LobbySphereGeometry]가, 그림은 이 위젯이 맡습니다. 표지 한 장의
/// 생김새는 [coverBuilder]로 받아 화면마다 다르게 그릴 수 있습니다. 구가 도는
/// 동안 매 프레임 불리므로, 움직이는 화면은 만들어 둔 위젯을 돌려줍니다.
class LobbySphereView extends StatelessWidget {
  const LobbySphereView({
    super.key,
    required this.metrics,
    required this.motion,
    required this.slotCount,
    required this.selected,
    required this.coverBuilder,
    required this.blankBuilder,
    this.overlays = const <LobbySphereOverlay>[],
  });

  final LobbyMetrics metrics;
  final LobbySphereMotion motion;

  /// 구에 놓을 표지 개수입니다.
  final int slotCount;

  /// 가운데로 올라온 표지 번호입니다.
  final int selected;

  final Widget Function(BuildContext context, int index, bool selected)
  coverBuilder;
  final WidgetBuilder blankBuilder;
  final List<LobbySphereOverlay> overlays;

  @override
  Widget build(BuildContext context) {
    final tiles = LobbySphereGeometry.tiles(
      motion: motion,
      slotCount: slotCount,
      selected: selected,
    );
    const size = LobbySphereGeometry.tile;
    final children = <Widget>[
      for (final tile in tiles)
        _SphereChild(
          key: ValueKey<Object>(tile.id),
          transform: tile.transform,
          opacity: tile.opacity,
          size: const Size(size, size),
          interactive: tile.index != null && tile.opacity > .6,
          child: tile.index == null
              ? blankBuilder(context)
              : coverBuilder(context, tile.index!, tile.selected),
        ),
      for (final (index, overlay) in overlays.indexed)
        if (overlay.opacity > 0)
          _SphereChild(
            key: ValueKey<Object>(('overlay', index)),
            transform: LobbySphereGeometry.tileTransform(
              motion: motion,
              longitude: overlay.longitude,
              latitude: 0,
              distance: overlay.distance,
              scale: overlay.scale,
            ),
            opacity: overlay.opacity,
            size: overlay.size,
            interactive: overlay.interactive,
            child: overlay.child,
          ),
    ];

    return Center(
      child: Transform.scale(
        scale: metrics.scale,
        child: SizedBox(
          width: metrics.design.width,
          height: metrics.design.height,
          child: Stack(alignment: Alignment.center, children: children),
        ),
      ),
    );
  }
}

class _SphereChild extends StatelessWidget {
  const _SphereChild({
    super.key,
    required this.transform,
    required this.opacity,
    required this.size,
    required this.interactive,
    required this.child,
  });

  final Matrix4 transform;
  final double opacity;
  final Size size;
  final bool interactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Transform(
      transform: transform,
      alignment: Alignment.center,
      child: IgnorePointer(
        ignoring: !interactive,
        child: ExcludeFocus(
          excluding: !interactive,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
