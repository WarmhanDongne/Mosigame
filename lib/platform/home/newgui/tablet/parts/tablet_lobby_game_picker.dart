import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';

/// 구 가운데 표지를 방향키로 고르는 자리입니다.
///
/// 손으로 누르는 일은 아래의 구가 그대로 받습니다. 옆에 표지가 없는 쪽으로 가면
/// 위 메뉴나 시작 버튼으로 넘어갑니다.
class TabletLobbyGamePicker extends StatelessWidget {
  const TabletLobbyGamePicker({
    super.key,
    required this.focusNode,
    required this.onMove,
    required this.onPick,
  });

  final FocusNode focusNode;

  /// 위로 몇 줄, 오른쪽으로 몇 칸 옮길지입니다. 표지가 없으면 false입니다.
  final bool Function({int rows, int columns}) onMove;
  final VoidCallback onPick;

  /// 구 앞면 가운데에 온 표지 한 장의 시안 크기입니다.
  static final double _side = MatrixUtils.transformRect(
    LobbySphereGeometry.tileTransform(
      motion: const LobbySphereMotion(),
      longitude: 0,
      latitude: 0,
    ),
    Rect.fromCenter(
      center: Offset.zero,
      width: LobbySphereGeometry.tile,
      height: LobbySphereGeometry.tile,
    ),
  ).width;

  @override
  Widget build(BuildContext context) => Center(
    child: IgnorePointer(
      child: MosiFocusable(
        focusNode: focusNode,
        autofocus: true,
        onPressed: onPick,
        onArrow: (direction) => switch (direction) {
          TraversalDirection.up => onMove(rows: 1),
          TraversalDirection.down => onMove(rows: -1),
          TraversalDirection.left => onMove(columns: -1),
          TraversalDirection.right => onMove(columns: 1),
        },
        child: SizedBox.square(dimension: LobbyMetrics.of(context).px(_side)),
      ),
    ),
  );
}
