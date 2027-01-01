import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/player_slot_positions.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere.dart';
import 'package:project00/platform/home/newgui/common/lobby_sphere_view.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_seat_parts.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_start_cover.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_game_start_loading.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/theme/lobby_cover_tokens.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/lobby_seat_tokens.dart';

/// 공용 자리 배치 편집기에 입히는 새 로비 디자인입니다.
///
/// 배경은 로비에서 고른 게임이 가운데로 온 모습 그대로라, 로비에서 넘어올 때
/// 표지와 빈 판이 같은 자리에서 이어집니다. 설정을 마치면 그 표지가 커져
/// 화면을 덮고 게임으로 이어집니다. 끌기·맞바꾸기·저장은 편집기가 맡습니다.
class LobbySeatSkin extends PlayerLayoutSkin {
  const LobbySeatSkin({
    required this.game,
    this.waving,
    this.sidesBuilder,
    this.people,
  });

  final LobbyGameView game;

  /// 휴대폰에서 '내 자리 보기'를 누른 사람들입니다. 그 캐릭터가 손을 듭니다.
  final ValueListenable<Set<String>>? waving;

  /// 게임이 직접 정한 면 자리 좌표입니다.
  final SeatingCardPositionsBuilder? sidesBuilder;

  /// 시작을 기다리는 동안 누가 연결되어 있는지 알려 주는 방입니다.
  final GameRoomContext? people;

  /// 고른 표지만 남기고 나머지는 빈 판이 된 구입니다(로비의 자리 배치 상태).
  static const LobbySphereMotion _motion = LobbySphereMotion(
    fade: 1,
    blank: false,
  );

  @override
  Color get baseColor => LobbyProtoStyle.canvasTint;

  @override
  Color get tourColor => LobbyProtoStyle.primary;

  @override
  Widget buildCanvas(BuildContext context, Widget stage) {
    // 로비는 위쪽 안전 영역 아래에 그려집니다. 같은 자리에 맞춰 이어지게 합니다.
    final top = MediaQuery.paddingOf(context).top;
    return LobbyCanvas(
      design: LobbyProtoStyle.tabletCanvas,
      builder: (context, full) {
        final metrics = LobbyMetrics(
          size: Size(full.size.width, math.max(0, full.size.height - top)),
          design: full.design,
        );
        return LobbyMetricsScope(
          metrics: metrics,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned.fill(
                top: top,
                child: RepaintBoundary(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: LobbySphereView(
                        metrics: metrics,
                        motion: _motion,
                        slotCount: 1,
                        selected: 0,
                        blankBuilder: (context) => const LobbyBlankTile(),
                        coverBuilder: (context, index, selected) =>
                            LobbyGameCover(
                              game: game,
                              size: LobbySphereGeometry.tile,
                              selected: selected,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
              stage,
            ],
          ),
        );
      },
    );
  }

  static double _scale(Size boardSize) => math.min(
    boardSize.width / LobbySeatSpec.board.width,
    boardSize.height / LobbySeatSpec.board.height,
  );

  @override
  Rect boardRect(Size viewport, EdgeInsets safe) {
    final height = math.max(0.0, viewport.height - safe.top);
    final scale = LobbyMetrics(
      size: Size(viewport.width, height),
      design: LobbyProtoStyle.tabletCanvas,
    ).scale;
    return Rect.fromLTRB(
      0,
      math.min(viewport.height, safe.top + LobbySeatSpec.barTop * scale),
      viewport.width,
      viewport.height,
    );
  }

  @override
  Size cardSize(Size boardSize, int playerCount) =>
      LobbySeatSpec.card *
      (_scale(boardSize) * LobbySeatSpec.cardScale(playerCount));

  @override
  Offset doneInset(Size boardSize) =>
      const Offset(LobbySeatSpec.doneRight, LobbySeatSpec.doneBottom) *
      _scale(boardSize);

  @override
  List<Offset> arrangeSlots({
    required List<Offset> positions,
    required SeatLayoutMode mode,
    required Size boardSize,
    required Size cardSize,
  }) {
    final middle = Offset(
      (1 - cardSize.width / boardSize.width) / 2,
      (1 - cardSize.height / boardSize.height) / 2,
    );
    if (positions.length == 6) {
      // 게임판처럼 60°씩 정확히 나눕니다. 받은 좌표는 앉는 순서와 방향만 씁니다.
      const step = math.pi / 6;
      final radius = LobbySeatSpec.ringSix * _scale(boardSize);
      return <Offset>[
        for (final position in positions)
          middle +
              (Offset.fromDirection(
                        ((position - middle).direction / step).round() * step,
                        radius,
                      ) -
                      Offset(0, LobbySeatSpec.ringUp * _scale(boardSize)))
                  .scale(1 / boardSize.width, 1 / boardSize.height),
      ];
    }
    final spread = LobbySeatSpec.spread(
      positions.length,
      sides: mode == SeatLayoutMode.sides,
    );
    return <Offset>[
      for (final position in positions)
        middle + (position - middle).scale(spread.dx, spread.dy),
    ];
  }

  @override
  Widget buildTopBar(BuildContext context, PlayerLayoutTopBarData data) {
    final pair = data.playerCount == 2;
    final onMode = data.onMode;
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: LobbySeatTopBar(
        hint: data.hint,
        mode: data.mode == SeatLayoutMode.sides
            ? SeatArrangement.side
            : SeatArrangement.corner,
        showModes: data.showModes,
        sideLabel: pair ? '가로배치'.localized : null,
        cornerLabel: pair ? '세로배치'.localized : null,
        onBack: data.onBack,
        onMode: onMode == null
            ? null
            : (mode) => onMode(
                mode == SeatArrangement.side
                    ? SeatLayoutMode.sides
                    : SeatLayoutMode.corners,
              ),
      ),
    );
  }

  @override
  Widget buildCard(BuildContext context, PlayerLayoutCardData data) {
    final m = LobbyMetrics.of(context);
    final team = data.team;
    Widget card(bool waving) => LobbySeatCard(
      player: LobbyPlayerView(
        id: data.player.uid,
        name: data.player.nickname,
        characterAsset: roomCharacterById(data.player.characterId).assetPath,
        floatAsset: roomCharacterById(data.player.characterId).floatAssetPath,
      ),
      teamDot: team?.badge,
      scale: data.size.width / m.px(LobbySeatSpec.card.width),
      selected: data.selected,
      calling: waving,
      dragging: data.dragging,
    );
    final waving = this.waving;
    if (waving == null) return card(false);
    return ValueListenableBuilder<Set<String>>(
      valueListenable: waving,
      builder: (_, uids, _) => card(uids.contains(data.player.uid)),
    );
  }

  @override
  Widget buildDoneButton(BuildContext context, VoidCallback? onPressed) =>
      LobbySeatDoneButton(onPressed: onPressed);

  @override
  Duration get startDuration => LobbyCoverSpec.grow;

  @override
  Widget buildStart(
    BuildContext context,
    Animation<double> progress,
    PlayerLayoutModel layout,
  ) => LobbyStartCover(
    game: game,
    progress: progress,
    waiting: startLoading(layout, stage: GameStartStage.asking),
  );

  /// 이 자리 배치를 그대로 이어받는 시작 화면입니다.
  Widget startLoading(
    PlayerLayoutModel layout, {
    required GameStartStage stage,
    VoidCallback? onRetry,
    VoidCallback? onLobby,
  }) => TabletGameStartLoading(
    game: game,
    people: people,
    stage: stage,
    onRetry: onRetry,
    onLobby: onLobby,
    seats: (viewport, safe) => _startSeats(layout, viewport, safe),
  );

  /// 자리 배치 화면에서 캐릭터가 서 있던 곳입니다.
  List<GameStartSeat> _startSeats(
    PlayerLayoutModel layout,
    Size viewport,
    EdgeInsets safe,
  ) {
    final board = boardRect(viewport, safe);
    final count = layout.players.length;
    final card = cardSize(board.size, count);
    final slots = seatSlotPositions(
      playerCount: count,
      mode: layout.seatLayoutMode ?? SeatLayoutMode.corners,
      boardSize: board.size,
      cardSize: card,
      skin: this,
      sidesBuilder: sidesBuilder,
      teams: MosiSeatTheme.of(game.id).teams != null,
    );
    final middle = Offset(
      card.width / 2,
      card.height * LobbySeatSpec.characterCenter / LobbySeatSpec.card.height,
    );
    return [
      for (final player in layout.players)
        GameStartSeat(
          player: player,
          center:
              board.topLeft +
              slots[player.seatIndex].scale(board.width, board.height) +
              middle,
        ),
    ];
  }

  /// 팀은 이름표의 점 색으로만 알립니다. 자리 위에 팀 이름을 따로 쓰지 않습니다.
  @override
  Widget buildTeamHeading(BuildContext context, MosiSeatTeamSide team) =>
      const SizedBox.shrink();
}

/// 로비에서 자리 배치로 넘어가는 화면 전환입니다.
///
/// 로비의 구가 고른 게임을 가운데로 굴려 오는 동안 겹쳐 바뀌어, 한 화면이
/// 이어지는 것처럼 보입니다.
class LobbySeatRoute extends PageRouteBuilder<void> {
  LobbySeatRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: LobbySeatSpec.enter,
        reverseTransitionDuration: LobbySeatSpec.exit,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: LobbySeatSpec.enterCurve,
            reverseCurve: Curves.easeInOut,
          ),
          child: child,
        ),
      );
}
