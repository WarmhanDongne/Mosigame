import 'package:flutter/material.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_seat_parts.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/theme/lobby_seat_tokens.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

/// 서버 없이 흐름만 보는 자리 배치입니다(시안 미리보기용).
///
/// 실제 방에서는 같은 조각으로 그린 `LobbySeatSkin`이 공용 자리 배치 편집기에
/// 입혀집니다.
class TabletLobbySeatLayer extends StatelessWidget {
  const TabletLobbySeatLayer({
    super.key,
    required this.players,
    required this.mode,
    required this.onMode,
    required this.onBack,
    required this.onDone,
  });

  final List<LobbyPlayerView> players;
  final SeatArrangement mode;
  final ValueChanged<SeatArrangement> onMode;
  final VoidCallback onBack;
  final VoidCallback onDone;

  /// 모서리에 놓을 때의 자리(시안 좌표)입니다.
  static const List<Offset> cornerSpots = <Offset>[
    Offset(191, 129),
    Offset(843, 129),
    Offset(843, 541),
    Offset(191, 541),
  ];

  /// 변에 놓을 때의 자리입니다.
  static const List<Offset> sideSpots = <Offset>[
    Offset(517, 90),
    Offset(945, 335),
    Offset(517, 580),
    Offset(89, 335),
  ];

  /// 사람 수가 네 명을 넘으면 나머지 자리도 이어서 씁니다.
  static List<Offset> spots(SeatArrangement mode) => <Offset>[
    ...(mode == SeatArrangement.side ? sideSpots : cornerSpots),
    ...(mode == SeatArrangement.side ? cornerSpots : sideSpots),
  ];

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final places = spots(mode);
    return Stack(
      children: <Widget>[
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: LobbySeatTopBar(
            hint: TabletLobbyText.seatHint,
            mode: mode,
            onBack: onBack,
            onMode: onMode,
          ),
        ),
        for (var i = 0; i < players.length && i < places.length; i++)
          AnimatedPositioned(
            key: ValueKey<String>('seat-${players[i].id}'),
            duration: LobbyMotion.move,
            curve: Curves.easeOutCubic,
            left: m.centeredLeft(places[i].dx, LobbySeatSpec.card.width),
            top: m.centeredTop(places[i].dy, LobbySeatSpec.card.height),
            child: LobbySeatCard(player: players[i]),
          ),
        Positioned(
          right: m.px(LobbySeatSpec.doneRight),
          bottom: m.px(LobbySeatSpec.doneBottom),
          child: LobbySeatDoneButton(onPressed: onDone),
        ),
      ],
    );
  }
}
