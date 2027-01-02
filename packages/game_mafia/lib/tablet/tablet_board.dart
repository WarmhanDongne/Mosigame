/// 마피아 태블릿 조율판.
///
/// 취조실 무대([RoomPainter])와 그 위의 이름표·안내, 결과 화면을 연결합니다. 장면 순서와
/// 시간은 `src/room_director.dart`, 움직임은 `src/room_world.dart`에서 고칩니다.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/layout/device_layout.dart';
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
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_sounds.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';
import 'package:game_mafia/shared/widgets/rule_summary.dart';
import 'package:game_mafia/tablet/src/room_director.dart';
import 'package:game_mafia/tablet/widgets/room_labels.dart';
import 'package:game_mafia/tablet/widgets/room_painter.dart';

/// 이름표의 가장 넓은 폭입니다. 일곱 명부터는 옆 사람과 가까워 좁힙니다.
const _roomyTag = 260.0, _crowdedTag = 162.0;

class MafiaTabletGame extends StatelessWidget {
  const MafiaTabletGame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.provider,
    required this.corners,
    this.sameSide,
  });

  final MafiaCommands commands;
  final String roomCode;
  final GameRoomContext provider;

  /// 자리 배치 화면에서 고른 앉은 방식입니다(모서리 또는 면).
  final bool corners;

  /// 모두 화면 앞쪽에서 보는지입니다. 비우면 TV인지로 정합니다.
  final bool? sameSide;

  static bool cornersOf(PlayerLayoutModel layout) =>
      layout.seatLayoutMode != SeatLayoutMode.sides;

  @override
  Widget build(BuildContext context) => ShowTabletFrame(
    commands: commands,
    roomCode: roomCode,
    provider: provider,
    background: MafiaColors.night,
    indicator: MafiaColors.gold,
    sounds: MafiaSounds.tablet,
    music: MafiaSounds.background,
    builder: (_, scope) => MafiaTabletBoard(
      view: MafiaView.fromPublic(scope.session.publicState),
      corners: corners,
      sameSide: sameSide ?? DeviceLayout.isTv,
      settings: scope.settings,
      onRestart: scope.restart,
      onLobby: scope.lobby,
    ),
  );
}

/// 서버와 상관없이 [view]만으로 그리는 무대입니다. 미리보기와 테스트도 이것을 씁니다.
class MafiaTabletBoard extends StatefulWidget {
  const MafiaTabletBoard({
    super.key,
    required this.view,
    required this.corners,
    required this.settings,
    required this.onRestart,
    required this.onLobby,
    this.sameSide = false,
  });

  final MafiaView view;
  final bool corners;

  /// 모두 화면 앞쪽에서 보는지입니다. 둘러앉으면 이름표를 맞은편에서 읽게 돌리고,
  /// TV처럼 같은 쪽에서 보면 모두 바로 세웁니다.
  final bool sameSide;
  final WidgetBuilder settings;
  final VoidCallback onRestart;
  final VoidCallback onLobby;

  @override
  State<MafiaTabletBoard> createState() => _MafiaTabletBoardState();
}

class _MafiaTabletBoardState extends State<MafiaTabletBoard>
    with SingleTickerProviderStateMixin {
  late final _director = RoomDirector(
    corners: widget.corners,
    play: (sound) {
      if (mounted) SoundEffects.play(context, sound);
    },
  );
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  final _art = SceneImages(const [MafiaImages.day, MafiaImages.night]);
  Duration? _last;

  @override
  void initState() {
    super.initState();
    final characters = widget.view.players.map((player) => player.characterId);
    CharacterTopArt.instance
      ..addListener(_repaint)
      ..preload(characters);
    MafiaRoleArt.preload(characters);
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

  /// 책상 테두리에 남은 시간을 보여 주는 단계입니다.
  bool get _timed =>
      widget.view.phase == MafiaPhase.meet ||
      widget.view.phase == MafiaPhase.vote;

  void _tick(Duration elapsed) {
    final last = _last ?? elapsed;
    _last = elapsed;
    if (!_art.ready) return;
    final view = widget.view, limit = view.deadline.limit;
    final left = _timed && view.deadlineAt > 0
        ? ServerClock.remainingUntil(view.deadlineAt)
        : null;
    _director
      ..sync(view)
      ..tick(
        ((elapsed - last).inMicroseconds / 1e6).clamp(0, .1),
        clock: left == null
            ? null
            : (left.inMilliseconds / limit.inMilliseconds).clamp(0.0, 1.0),
        hot: left != null && left <= const Duration(seconds: 10),
      );
    _frame.value++;
  }

  @override
  Widget build(BuildContext context) => !_art.ready
      ? const Center(child: CircularProgressIndicator(color: MafiaColors.gold))
      : LayoutBuilder(
          builder: (context, box) {
            final camera = TableCamera(box.biggest);
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: RoomPainter(
                        world: _director.world,
                        day: _art[0],
                        night: _art[1],
                        repaint: _frame,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ValueListenableBuilder(
                    valueListenable: _director.shown,
                    builder: (_, shown, _) =>
                        Stack(children: _overlay(camera, shown, widget.view)),
                  ),
                ),
              ],
            );
          },
        );

  List<Widget> _overlay(TableCamera camera, RoomShown shown, MafiaView view) {
    final unit = camera.fit;
    if (view.shortHanded) {
      return [
        Positioned.fill(
          child: GameShortHandedNotice(
            players: [
              for (final player in view.players)
                ShortHandedPlayer(
                  characterId: player.characterId,
                  nickname: player.nickname,
                  left: !player.alive,
                ),
            ],
            need: MafiaCopy.cannotContinue,
            onLobby: widget.onLobby,
          ),
        ),
      ];
    }
    final people = _director.world.people;
    // 사람이 없는 위쪽에 안내를 두고, 메뉴는 안내와 사람을 피해 붙입니다.
    final topFree = people.length.isEven == widget.corners;
    return [
      if (!shown.over)
        for (final person in people)
          TableSign(
            at: camera.project(person.tagAt.dx, person.tagAt.dy, .1),
            angle: widget.sameSide ? 0 : person.facing,
            nudge: widget.sameSide ? person.uprightNudge : Offset.zero,
            scale: unit,
            child: RoomNameTag(
              name: view.player(person.uid)?.nickname ?? '',
              out: shown.out.contains(person.uid),
              role: shown.roles[person.uid],
              votes: shown.votes[person.uid] ?? 0,
              voted: shown.voted.contains(person.uid),
              maxWidth: people.length > 6 ? _crowdedTag : _roomyTag,
            ),
          ),
      if (shown.banner.isNotEmpty)
        Align(
          alignment: topFree ? Alignment.topCenter : Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.all(28 * unit),
            child: RoomBanner(text: shown.banner, tone: shown.tone, unit: unit),
          ),
        ),
      if (shown.over && view.finished)
        Positioned.fill(child: _result(view, unit))
      else
        Positioned.fill(
          child: TabletGameMenu(
            at: topFree ? TabletGameMenu.right : TabletGameMenu.farLeft,
            rules: (_) => const MafiaTabletRules(),
            settings: widget.settings,
          ),
        ),
      if (_timed)
        GameTurnCountdownFace(
          expiresAt: view.deadlineAt == 0 ? null : view.deadlineAt,
          builder: (_, _) => const SizedBox.shrink(),
        ),
    ];
  }

  Widget _result(MafiaView view, double unit) {
    final mafia = view.mafiaWon;
    final result = ShowTabletResult(
      title: mafia == null
          ? MafiaCopy.gameOver
          : MafiaCopy.sideWins(mafia: mafia),
      color: mafia ?? false ? MafiaColors.mafiaWin : MafiaColors.citizenWin,
      note: MafiaColors.note,
      primary: MafiaColors.red,
      lobby: MafiaColors.note,
      lobbyText: MafiaColors.ink,
      fade: const Color(0xE60A0F18),
      unit: unit,
      onLobby: widget.onLobby,
      onRestart: widget.onRestart,
    );
    return mafia == null
        ? result
        : UsageTelemetryView.result(
            gameId: MafiaCommands.id,
            instance: view.startedAt,
            child: result,
          );
  }
}
