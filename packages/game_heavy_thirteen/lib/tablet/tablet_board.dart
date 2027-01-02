/// 무거운 13 태블릿 조율판.
///
/// 바다 무대([SeaPainter])와 그 위의 이름표·합·안내, 결과 화면을 연결합니다. 장면 순서와
/// 시간은 `src/sea_director.dart`, 움직임은 `src/sea_world.dart`에서 고칩니다.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_sounds.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:game_heavy_thirteen/shared/widgets/rule_summary.dart';
import 'package:game_heavy_thirteen/tablet/src/sea_director.dart';
import 'package:game_heavy_thirteen/tablet/src/sea_world.dart';
import 'package:game_heavy_thirteen/tablet/widgets/sea_labels.dart';
import 'package:game_heavy_thirteen/tablet/widgets/sea_painter.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/session/scene_images.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown_face.dart';
import 'package:game_kit/shared/widgets/short_handed_notice.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/tablet/table_camera.dart';
import 'package:game_kit/tablet/widgets/show_frame.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart' show TabletGameMenu;
import 'package:game_kit/tablet/widgets/show_menu.dart';
import 'package:game_kit/tablet/widgets/table_sign.dart';

class HeavyTabletGame extends StatelessWidget {
  const HeavyTabletGame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.provider,
    required this.corners,
  });

  final HeavyCommands commands;
  final String roomCode;
  final GameRoomContext provider;

  /// 자리 배치 화면에서 고른 앉은 방식입니다(모서리 또는 면).
  final bool corners;

  static bool cornersOf(PlayerLayoutModel layout) =>
      layout.seatLayoutMode != SeatLayoutMode.sides;

  @override
  Widget build(BuildContext context) => ShowTabletFrame(
    commands: commands,
    roomCode: roomCode,
    provider: provider,
    background: HeavyColors.sea,
    indicator: HeavyColors.gold,
    sounds: HeavySounds.tablet,
    music: HeavySounds.background,
    builder: (_, scope) => HeavyTabletBoard(
      view: HeavyView.fromPublic(scope.session.publicState),
      corners: corners,
      settings: scope.settings,
      onRestart: scope.restart,
      onLobby: scope.lobby,
    ),
  );
}

/// 서버와 상관없이 [view]만으로 그리는 무대입니다. 미리보기와 테스트도 이것을 씁니다.
class HeavyTabletBoard extends StatefulWidget {
  const HeavyTabletBoard({
    super.key,
    required this.view,
    required this.corners,
    required this.settings,
    required this.onRestart,
    required this.onLobby,
  });

  final HeavyView view;
  final bool corners;
  final WidgetBuilder settings;
  final VoidCallback onRestart;
  final VoidCallback onLobby;

  @override
  State<HeavyTabletBoard> createState() => _HeavyTabletBoardState();
}

class _HeavyTabletBoardState extends State<HeavyTabletBoard>
    with SingleTickerProviderStateMixin {
  static const _images =
      'packages/game_heavy_thirteen/assets/games/heavy_thirteen/images';

  late final _director = SeaDirector(
    corners: widget.corners,
    play: (sound) {
      if (mounted) SoundEffects.play(context, sound);
    },
  );
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  final _shortHanded = ShortHandedWatch();
  final _art = SceneImages(const ['$_images/pieces.webp', '$_images/sea.webp']);
  Duration? _last;

  @override
  void initState() {
    super.initState();
    CharacterTopArt.instance
      ..addListener(_repaint)
      ..preload(widget.view.players.map((player) => player.characterId));
    _art.addListener(_ready);
    unawaited(_ticker.start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _director.world.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    CharacterTopArt.instance.removeListener(_repaint);
    _art
      ..removeListener(_ready)
      ..dispose();
    _ticker.dispose();
    _director.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _repaint() => _frame.value++;
  void _ready() {
    if (mounted) setState(() {});
  }

  void _tick(Duration elapsed) {
    final last = _last ?? elapsed;
    _last = elapsed;
    if (!_art.ready) return;
    // 그림이 준비된 뒤에 장면을 시작해야 시작 연출의 앞부분이 잘리지 않습니다.
    final view = widget.view;
    final opensAt = view.deadline.opensAt;
    _director
      ..sync(
        view,
        introLeft: opensAt == 0
            ? Duration.zero
            : ServerClock.remainingUntil(opensAt),
      )
      ..tick(((elapsed - last).inMicroseconds / 1e6).clamp(0, .1));
    _frame.value++;
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    _shortHanded.update([
      for (final player in view.players)
        if (player.alive) player.uid,
    ], finished: view.finished);
    if (!_art.ready) {
      return const Center(
        child: CircularProgressIndicator(color: HeavyColors.gold),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final camera = TableCamera(box.biggest);
        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: SeaPainter(
                    world: _director.world,
                    pieces: _art[0],
                    sea: _art[1],
                    repaint: _frame,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: _director.shown,
                builder: (context, shown, _) =>
                    Stack(children: _overlay(camera, shown, view)),
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _overlay(TableCamera camera, SeaShown shown, HeavyView view) {
    final unit = camera.fit;
    if (shown.ended && view.finished) {
      if (view.shortHanded) {
        return [
          Positioned.fill(
            child: GameShortHandedNotice(
              players: [
                for (final player in view.players)
                  ShortHandedPlayer(
                    characterId: player.characterId,
                    nickname: player.nickname,
                    left: _shortHanded.left.contains(player.uid),
                  ),
              ],
              need: GameShortHandedNotice.needPlayers(2),
              onLobby: widget.onLobby,
            ),
          ),
        ];
      }
      final result = ShowTabletResult(
        title: view.winnerUid == null ? HeavyCopy.gameOver : HeavyCopy.victory,
        color: HeavyColors.gold,
        primary: HeavyColors.red,
        unit: unit,
        onLobby: widget.onLobby,
        onRestart: widget.onRestart,
      );
      return [
        Positioned.fill(
          child: view.finishReason == 'winner'
              ? UsageTelemetryView.result(
                  gameId: HeavyCommands.id,
                  instance: view.startedAt,
                  child: result,
                )
              : result,
        ),
      ];
    }
    final spots = HeavyHudSpots.of(
      _director.world.seats.length,
      widget.corners,
    );
    return [
      if (shown.labels) ...[
        for (final porter in Porter.values)
          for (final front in const [true, false])
            TableSign(
              at: camera.project(
                SeaWorld.porterX[porter.index],
                front ? 2.85 : -2.85,
                .3,
              ),
              angle: front ? 0 : 3.14159265,
              scale: unit,
              child: SeaSum(sum: shown.sums[porter.index]),
            ),
        for (final seat in _director.world.seats)
          TableSign(
            at: camera.project(seat.tagAt.dx, seat.tagAt.dy, .1),
            angle: seat.facing,
            scale: unit,
            child: SeaNameTag(
              name: view.player(seat.uid)?.nickname ?? '',
              penalty: shown.penalties[seat.uid] ?? 0,
              order: shown.order.indexOf(seat.uid) + 1,
              on: shown.turnUid == seat.uid,
              placed: shown.placed.contains(seat.uid),
              passed: shown.passed.contains(seat.uid),
              left: view.player(seat.uid)?.alive == false,
              sinking: shown.sinkingUid == seat.uid,
            ),
          ),
      ],
      if (shown.banner.isNotEmpty)
        Align(
          alignment: spots.banner,
          child: Padding(
            padding: EdgeInsets.all(26 * unit),
            child: SeaBanner(
              text: shown.banner,
              alarm: shown.alarm,
              unit: unit,
            ),
          ),
        ),
      if (shown.intro)
        Align(
          alignment: spots.skip,
          child: Padding(
            padding: EdgeInsets.all(26 * unit),
            child: SeaSkip(unit: unit, onPressed: _director.skipIntro),
          ),
        )
      else
        Positioned.fill(
          child: TabletGameMenu(
            at: spots.menuAt,
            fromBottom: spots.menuFromBottom,
            rules: (_) => const HeavyTabletRules(),
            settings: widget.settings,
          ),
        ),
      // 태블릿은 숫자 없이 마지막 5초의 초읽기 소리만 냅니다. 남은 시간은 휴대폰에 있습니다.
      if (!shown.intro)
        GameTurnCountdownFace(
          expiresAt: view.deadlineAt == 0 ? null : view.deadlineAt,
          builder: (_, _) => const SizedBox.shrink(),
        ),
    ];
  }
}

/// 이름표가 없는 자리에 안내와 버튼을 둡니다.
class HeavyHudSpots {
  const HeavyHudSpots(
    this.banner,
    this.skip, {
    this.menuAt = TabletGameMenu.right,
    this.menuFromBottom = false,
  });

  final Alignment banner;

  /// 소개 장면의 건너뛰기 버튼입니다.
  final Alignment skip;

  /// 메뉴 버튼의 가로 위치와 붙는 가장자리입니다([TabletGameMenu]).
  final double menuAt;
  final bool menuFromBottom;

  static HeavyHudSpots of(int players, bool corners) => switch (players) {
    4 when corners => const HeavyHudSpots(
      Alignment.topCenter,
      Alignment.bottomCenter,
    ),
    6 when !corners => const HeavyHudSpots(
      Alignment(-.27, -1),
      Alignment(-.27, 1),
      menuAt: .365,
      menuFromBottom: true,
    ),
    7 when corners => const HeavyHudSpots(
      Alignment(-.27, -1),
      Alignment(0, 1),
      menuAt: .5,
      menuFromBottom: true,
    ),
    4 || 5 when corners || players == 4 => const HeavyHudSpots(
      Alignment.topRight,
      Alignment.topLeft,
      menuAt: TabletGameMenu.left,
    ),
    _ => const HeavyHudSpots(
      Alignment.topRight,
      Alignment.topLeft,
      menuAt: TabletGameMenu.farLeft,
    ),
  };
}
