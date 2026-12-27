import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/shared/widgets/short_handed_notice.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/sound/game_background_music.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';
import 'package:game_yut/game_sounds.dart';
import 'package:game_yut/src/hanok/copy.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/parts.dart';
import 'package:game_yut/src/hanok/rule_summary.dart';
import 'package:game_yut/src/hanok/stage.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/hanok/yard.dart';
import 'package:game_yut/src/result_telemetry.dart';
import 'package:game_yut/src/session.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/turn_timeout.dart';
import 'package:game_yut/src/view.dart';

/// 윷놀이·전략 윷놀이의 태블릿 화면입니다. 가운데 윷판을 두고 네 변에 사람이 앉습니다.
class HanokTabletScreen extends ConsumerStatefulWidget {
  const HanokTabletScreen({
    super.key,
    required this.roomCode,
    required this.provider,
    required this.gameId,
    this.seatLayoutMode,
  });
  final String roomCode;
  final GameRoomContext provider;
  final String gameId;

  /// 자리 배치 화면에서 고른 앉은 방식입니다. 없으면 모서리입니다.
  final SeatLayoutMode? seatLayoutMode;

  @override
  ConsumerState<HanokTabletScreen> createState() => _HanokTabletScreenState();
}

class _HanokTabletScreenState extends ConsumerState<HanokTabletScreen> {
  final _shortHanded = ShortHandedWatch();
  late final _service = ref.read(yutServiceProvider);
  final _music = GameBackgroundMusic();
  late final _stage = YardStage(
    onCue: _playCue,
    corners: widget.seatLayoutMode != SeatLayoutMode.sides,
  );
  late final _timeout = YutTurnTimeout(
    () => _execute(() => _service.command.timeout(widget.roomCode)),
  );
  Timer? _bannerTimer;
  String? _banner;
  String? _turnKey;
  Object? _overlayKey;
  bool _reportedReady = false;
  bool _soundPrepared = false;

  YutSessionArgs get _args => YutSessionArgs(
    roomCode: widget.roomCode,
    uid: ref.read(yutUidProvider),
    watchPrivate: false,
  );

  @override
  void initState() {
    super.initState();
    _stage.addListener(_onStage);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _music.attach(context);
    if (_soundPrepared) return;
    _soundPrepared = true;
    final sound = SoundEffects.of(context);
    if (sound != null) {
      unawaited(
        sound.preloadEffects(
          YutSounds.preloadTargets,
          solo: true,
          scope: 'yut',
        ),
      );
    }
  }

  @override
  void dispose() {
    _music.dispose();
    _timeout.cancel();
    _bannerTimer?.cancel();
    _stage
      ..removeListener(_onStage)
      ..dispose();
    super.dispose();
  }

  void _playCue(YardCue cue, {int index = 0, double force = 1}) {
    if (!mounted) return;
    final asset = switch (cue) {
      YardCue.whoosh => AppSounds.whoosh,
      YardCue.stick => AppSounds.yut[index % AppSounds.yut.length],
      YardCue.drum => AppSounds.drum,
      YardCue.turn => AppSounds.turn,
      YardCue.result || YardCue.again => AppSounds.gong,
      YardCue.step => AppSounds.step,
      YardCue.stack => AppSounds.stack,
      YardCue.place => AppSounds.place,
      YardCue.capture => AppSounds.catchPiece,
      YardCue.goal => AppSounds.goal,
      YardCue.win => AppSounds.win,
    };
    SoundEffects.play(context, asset);
  }

  /// 판은 매 프레임 바뀌지만, 위에 얹은 글자는 장면이 바뀔 때만 다시 그립니다.
  void _onStage() {
    final shown = _stage.shown;
    if (shown == null || !mounted) return;
    final opening = _stage.opening;
    final key = (
      shown,
      _stage.word,
      _stage.playing,
      _stage.motion == null,
      opening == null,
      opening?.versus,
      (opening?.time ?? 0) > YardOpening.versusOut,
    );
    if (key == _overlayKey) return;
    _overlayKey = key;
    if (opening == null) _announceTurn(shown);
    setState(() {});
  }

  /// 차례가 바뀌면 그 사람 얼굴이 가운데에 크게 떴다가 자기 자리로 갑니다.
  void _announceTurn(YutGameView shown) {
    final uid = shown.turnUid;
    if (shown.finished || uid == null) return;
    final key = '${shown.startedAt}:${shown.round}:$uid';
    if (key == _turnKey) return;
    _turnKey = key;
    _banner = uid;
    _playCue(YardCue.turn);
    _bannerTimer?.cancel();
    _bannerTimer = Timer(HanokMotion.turnFace, () {
      if (mounted) setState(() => _banner = null);
    });
  }

  Future<bool> _execute(Future<Object?> Function() command) =>
      ref.read(yutSessionProvider(_args).notifier).execute(command);

  Future<bool> _restart() => _execute(
    () => _service.command.startGame(
      widget.roomCode,
      widget.gameId,
      restart: true,
    ),
  );

  Future<void> _endAndExit(YutGameView game) async {
    if (!game.finished &&
        !await _execute(() => _service.command.endGame(widget.roomCode))) {
      return;
    }
    if (mounted) exitGameRoute(context);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(yutSessionProvider(_args));
    if (!_reportedReady) {
      _reportedReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(yutSessionProvider(_args).notifier)
              .reportScreenReady(assetsReady: true);
        }
      });
    }
    final game = YutGameView.fromPublic(widget.gameId, session.publicState);
    if (game.loaded && !game.finished && !game.paused) {
      _music.start(YutSounds.background);
    } else {
      _music.stop();
    }
    _timeout.sync(game);
    if (game.loaded) {
      _shortHanded.update(game.playingUids, finished: game.finished);
    }
    final shown = _stage.shown;
    return Scaffold(
      backgroundColor: HanokColors.sand,
      body: LayoutBuilder(
        builder: (context, box) {
          final unit = math.min(box.maxHeight / 820, box.maxWidth / 1100);
          return Stack(
            children: [
              Positioned.fill(
                child: YutYard(stage: _stage, game: game),
              ),
              if (shown == null)
                const Center(
                  child: CircularProgressIndicator(color: HanokColors.button),
                ),
              if (shown != null) ..._overlay(box.biggest, unit, shown, game),
              if (game.paused)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: HanokColors.ink,
                    alignment: Alignment.center,
                    child: Text(
                      HanokCopy.paused,
                      style: HanokText.body(16, color: HanokColors.cream),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _overlay(
    Size size,
    double unit,
    YutGameView shown,
    YutGameView live,
  ) {
    final opening = _stage.opening;
    if (opening != null) {
      return [
        if (opening.versus)
          Positioned.fill(
            child: _Versus(
              left: shown.teamPlayers(YutTeam.blue),
              right: shown.teamPlayers(YutTeam.white),
              leaving: opening.time > YardOpening.versusOut,
            ),
          ),
        Positioned(
          right: 74 * unit,
          bottom: 12 * unit,
          child: _Skip(unit: unit, onPressed: _stage.skipOpening),
        ),
      ];
    }
    if (shown.shortHanded && !_stage.playing) {
      return [
        Positioned.fill(child: YutYardPieces(stage: _stage)),
        Positioned.fill(
          child: GameShortHandedNotice(
            players: shown.shortHandedPlayers(_shortHanded.left),
            need: GameShortHandedNotice.needPlayers(shown.players.length),
            onLobby: () => unawaited(_endAndExit(live)),
          ),
        ),
      ];
    }
    final word = _stage.word;
    final banner = shown.player(_banner);
    final celebrating = _stage.celebrating;
    // 규칙·설정 버튼은 위쪽에서 이름표가 없는 자리에 둡니다.
    final corner = _stage.spots.contains(7);
    return [
      if (shown.finished && !_stage.playing)
        Positioned.fill(
          child: yutResultTelemetry(
            shown,
            _Result(
              title: celebrating ? HanokCopy.victory : HanokCopy.gameOver,
              unit: unit,
              onRestart: () =>
                  unawaited(UsageTelemetry.replay(widget.gameId, _restart)),
              onHome: () => _endAndExit(shown),
            ),
          ),
        ),
      for (final player in shown.seated)
        ..._seat(size, unit, player, shown, live),
      Positioned.fill(child: YutYardPieces(stage: _stage)),
      if (banner != null && word == null && !shown.finished)
        Positioned.fill(
          child: _TurnFace(
            key: ValueKey(_turnKey),
            player: banner,
            angle: _inward(_stage.spotOf(banner.uid)),
            to: _anchor(size, unit, _stage.spotOf(banner.uid)),
            unit: unit,
          ),
        ),
      if (word != null)
        Positioned.fill(
          child: _Word(
            key: ObjectKey(word),
            word: word,
            name: shown.player(word.uid)?.nickname ?? '',
            unit: unit,
          ),
        ),
      if (!shown.finished || _stage.playing)
        Positioned(
          top: 7 * unit,
          left: corner ? 0 : null,
          right: corner ? 0 : 12 * unit,
          child: SafeArea(
            child: Center(
              child: _Menu(
                unit: unit,
                rules: (_) => HanokTabletRules(gameId: widget.gameId),
                settings: (_) => TabletGameSettingsDialog(
                  provider: widget.provider,
                  onRestartGame: () => unawaited(_restart()),
                  onEndGame: () => unawaited(_endAndExit(live)),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  /// 이름과 얼굴의 각도입니다. 맞은편에 앉은 사람들이 바로 읽도록 위쪽이 자리
  /// 바깥을 향합니다. 말([YardStage.upOf])과 같은 방향입니다.
  static double _inward(int spot) => YardStage.upOf(spot) + math.pi / 2;

  /// 이름표의 가운데입니다. 띠의 한가운데이거나 모서리 안쪽입니다.
  Offset _anchor(Size size, double unit, int spot) {
    final inset = (spot.isEven ? 35 : 51) * unit;
    double along(int at, double length) => switch (at) {
      1 => length - inset,
      -1 => inset,
      _ => length / 2,
    };
    final (dx, dy) = const [
      (1, 0),
      (1, 1),
      (0, 1),
      (-1, 1),
      (-1, 0),
      (-1, -1),
      (0, -1),
      (1, -1),
    ][spot];
    return Offset(along(dx, size.width), along(dy, size.height));
  }

  List<Widget> _seat(
    Size size,
    double unit,
    YutPlayerView player,
    YutGameView shown,
    YutGameView live,
  ) {
    final spot = _stage.spotOf(player.uid);
    final at = _anchor(size, unit, spot);
    Widget placed(Offset at, double angle, Widget child) => Positioned(
      left: at.dx,
      top: at.dy,
      child: FractionalTranslation(
        translation: const Offset(-.5, -.5),
        child: IgnorePointer(
          child: Transform.rotate(angle: angle, child: child),
        ),
      ),
    );
    final turn = !shown.finished && shown.turnUid == player.uid;
    final chips = _SeatChips(
      player: player,
      shown: shown,
      live: live,
      busy: _stage.playing,
      unit: unit,
    );
    final angle = _inward(spot);
    // 옆에 붙는 표시는 이름을 가리지 않게 띠를 따라 비켜 놓습니다.
    final down = at.dy > size.height / 2;
    final side = spot.isEven
        ? Offset(0, -170 * unit)
        : Offset((at.dx > size.width / 2 ? -1 : 1) * 190 * unit, 0);
    final chipsAt = spot == 0 || spot == 4
        ? at + (spot == 0 ? side : -side)
        : spot.isEven
        ? at + Offset((down ? 1 : -1) * 190 * unit, 0)
        : Offset(at.dx + side.dx, down ? size.height - 33 * unit : 33 * unit);
    return [
      placed(
        at,
        angle,
        _SeatName(
          player: player,
          turn: turn,
          chose: shown.selecting && live.choiceUids.contains(player.uid),
          corner: spot.isOdd,
          unit: unit,
        ),
      ),
      placed(chipsAt, spot.isEven ? angle : (down ? math.pi : 0), chips),
    ];
  }
}

/// 한 사람의 이름표입니다. 차례면 금색으로 커지며 살짝 튑니다.
class _SeatName extends StatefulWidget {
  const _SeatName({
    required this.player,
    required this.turn,
    required this.chose,
    required this.corner,
    required this.unit,
  });
  final YutPlayerView player;
  final bool turn;
  final bool chose;

  /// 모서리 자리인지입니다. 고름 표시가 화면 밖으로 나가지 않게 안쪽에 답니다.
  final bool corner;
  final double unit;

  @override
  State<_SeatName> createState() => _SeatNameState();
}

class _SeatNameState extends State<_SeatName>
    with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(
    vsync: this,
    duration: HanokMotion.turnBob,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_SeatName old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.turn && !MediaQuery.disableAnimationsOf(context)) {
      if (!_bob.isAnimating) unawaited(_bob.repeat());
    } else {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit, player = widget.player;
    return AnimatedScale(
      scale: widget.turn ? 1.2 : 1,
      duration: MosiMotion.state,
      child: AnimatedBuilder(
        animation: _bob,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 5 * unit * math.sin(_bob.value * math.pi)),
          child: child,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: MosiMotion.state,
              height: 34 * unit,
              constraints: BoxConstraints(maxWidth: 150 * unit),
              padding: EdgeInsets.symmetric(horizontal: 14 * unit),
              decoration: BoxDecoration(
                color: widget.turn ? HanokColors.turn : HanokColors.cream,
                borderRadius: HanokShape.pill,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  player.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HanokText.body(
                    17 * unit,
                    height: 1,
                    color: player.alive
                        ? HanokTeam.color(player.team)
                        : HanokColors.muted,
                  ),
                ),
              ),
            ),
            if (widget.chose)
              Positioned(
                left: widget.corner ? -10 * unit : null,
                right: widget.corner ? null : -31 * unit,
                top: widget.corner ? null : 4 * unit,
                bottom: widget.corner ? -24 * unit : null,
                child: Center(
                  child: _Appear(
                    child: Container(
                      width: 26 * unit,
                      height: 26 * unit,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: HanokColors.cream,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 20 * unit,
                        color: HanokColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 이름 옆의 짧은 표시입니다. 모아 둔 결과, 흔드는 시간, 등수, 나감만 보여 줍니다.
class _SeatChips extends StatelessWidget {
  const _SeatChips({
    required this.player,
    required this.shown,
    required this.live,
    required this.busy,
    required this.unit,
  });
  final YutPlayerView player;
  final YutGameView shown;
  final YutGameView live;
  final bool busy;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final rank = shown.rankOf(player.uid);
    final mine = shown.turnUid == player.uid && !shown.finished;
    final font = 17 * unit;
    if (!player.alive) {
      return HanokPill(
        HanokCopy.left,
        color: HanokColors.muted,
        fontSize: font,
      );
    }
    if (rank > 0) {
      return HanokPill(
        HanokCopy.rank(rank),
        background: HanokColors.gold,
        fontSize: font * 1.15,
        brush: true,
      );
    }
    if (!mine || busy) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (live.throwStartedAt > 0 && live.turnUid == player.uid)
          HanokShakeCount(
            startedAt: live.throwStartedAt,
            builder: (context, seconds) => HanokPill(
              seconds > 0
                  ? '${HanokCopy.shaking} $seconds'
                  : HanokCopy.fallWarning,
              color: seconds > 0 ? HanokColors.ink : HanokColors.cream,
              background: seconds > 0 ? HanokColors.cream : HanokColors.warning,
              fontSize: font,
            ),
          ),
        for (final chip in shown.pool)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 3 * unit),
            child: HanokPill(
              YutCopy.result(chip.result),
              background: HanokColors.gold,
              fontSize: font,
              brush: true,
            ),
          ),
      ],
    );
  }
}

/// 차례가 된 사람의 얼굴입니다. 가운데에 크게 떴다가 그 사람 자리로 날아갑니다.
class _TurnFace extends StatelessWidget {
  const _TurnFace({
    super.key,
    required this.player,
    required this.angle,
    required this.to,
    required this.unit,
  });
  final YutPlayerView player;
  final double angle;
  final Offset to;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final color = HanokTeam.color(player.team);
    final size = 230 * unit;
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: HanokCopy.turnOf(player.nickname),
        child: LayoutBuilder(
          builder: (context, box) {
            final centre = box.biggest.center(Offset.zero);
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: HanokMotion.turnFace,
              builder: (context, t, child) {
                final still = MediaQuery.disableAnimationsOf(context);
                final pop = clamp01(t / .16), fly = clamp01((t - .64) / .36);
                final move = still ? 0.0 : Curves.easeInOut.transform(fly);
                final scale = still
                    ? 1.0
                    : fly > 0
                    ? mix(1, .3, move)
                    : t < .16
                    ? mix(.3, 1.12, Curves.easeOut.transform(pop))
                    : mix(1.12, 1, clamp01((t - .16) / .1));
                final wave = clamp01((t - .14) / .48);
                return Opacity(
                  opacity: clamp01(math.min(pop, 1 - fly * fly)),
                  child: Transform.translate(
                    offset: (to - centre) * move * .85,
                    child: Transform.scale(
                      scale: scale,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (!still && wave > 0 && wave < 1)
                              Opacity(
                                opacity: .9 * (1 - wave),
                                child: Transform.scale(
                                  scale: mix(.8, 1.9, wave),
                                  child: Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Color.lerp(
                                          color,
                                          Colors.white,
                                          .35,
                                        )!,
                                        width: 10 * unit,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            child!,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: Transform.rotate(
                angle: angle,
                child: ShowPhoneFace(
                  characterId: player.characterId,
                  size: size,
                  ring: color,
                  ringWidth: 11 * unit,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 팀전 시작: 두 팀이 양쪽에서 들어와 맞부딪혔다가 갈라집니다.
class _Versus extends StatelessWidget {
  const _Versus({
    required this.left,
    required this.right,
    required this.leaving,
  });
  final List<YutPlayerView> left;
  final List<YutPlayerView> right;
  final bool leaving;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        _half(left, YutTeam.blue, isLeft: true),
        _half(right, YutTeam.white, isLeft: false),
        IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: HanokMotion.versusClash,
            builder: (_, t, _) => ColoredBox(
              color: HanokColors.cream.withValues(
                alpha: t < .62
                    ? 0
                    : t < .7
                    ? (t - .62) / .08
                    : (1 - t) / .3,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _half(
    List<YutPlayerView> players,
    YutTeam team, {
    required bool isLeft,
  }) => AnimatedSlide(
    offset: Offset(leaving ? (isLeft ? -1.03 : 1.03) : 0, 0),
    duration: HanokMotion.versusOut,
    curve: Curves.easeIn,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: isLeft ? -1.03 : 1.03, end: 0),
      duration: HanokMotion.versusIn,
      curve: Curves.easeIn,
      builder: (_, dx, child) =>
          FractionalTranslation(translation: Offset(dx, 0), child: child),
      child: ClipPath(
        clipper: _VersusClip(isLeft: isLeft),
        child: ColoredBox(
          color: HanokColors.cream,
          child: ClipPath(
            clipper: _VersusClip(isLeft: isLeft, inset: .01),
            child: ColoredBox(
              color: HanokTeam.color(team),
              child: LayoutBuilder(
                builder: (_, box) => Stack(
                  children: [
                    for (final (i, player) in players.indexed)
                      _face(box.biggest, player, team, i, isLeft: isLeft),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _face(
    Size size,
    YutPlayerView player,
    YutTeam team,
    int index, {
    required bool isLeft,
  }) {
    final face = size.height * .354;
    // 1180×820 시안의 얼굴 자리입니다.
    final x = (isLeft ? .042 : .576) + index * .136;
    final y = index == 0 ? .158 : .488;
    return Positioned(
      left: size.width * x,
      top: size.height * y,
      width: face,
      child: Column(
        children: [
          ShowPhoneFace(
            characterId: player.characterId,
            size: face,
            ring: HanokColors.cream,
            ringWidth: face * .034,
          ),
          Transform.translate(
            offset: Offset(0, -face * .14),
            child: HanokPill(
              player.nickname,
              color: HanokTeam.color(team),
              fontSize: face * .1,
            ),
          ),
        ],
      ),
    );
  }
}

class _VersusClip extends CustomClipper<Path> {
  const _VersusClip({required this.isLeft, this.inset = 0});
  final bool isLeft;
  final double inset;

  @override
  Path getClip(Size size) {
    final top = size.width * (isLeft ? .6 - inset : .586 + inset);
    final bottom = size.width * (isLeft ? .42 - inset : .406 + inset);
    final edge = isLeft ? 0.0 : size.width;
    return Path()
      ..moveTo(edge, 0)
      ..lineTo(top, 0)
      ..lineTo(bottom, size.height)
      ..lineTo(edge, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_VersusClip old) =>
      old.isLeft != isLeft || old.inset != inset;
}

class _Skip extends StatelessWidget {
  const _Skip({required this.unit, required this.onPressed});
  final double unit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MosiPressable(
    onPressed: onPressed,
    semanticLabel: HanokCopy.skip,
    builder: (_, pressed) => Opacity(
      opacity: pressed ? .7 : 1,
      child: Container(
        height: math.max(44, 46 * unit),
        padding: EdgeInsets.symmetric(horizontal: 20 * unit),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: HanokColors.winFade.withValues(alpha: .62),
          borderRadius: HanokShape.pill,
        ),
        child: Text(
          HanokCopy.skip,
          style: HanokText.body(16 * unit, color: HanokColors.cream, height: 1),
        ),
      ),
    ),
  );
}

class _Appear extends StatelessWidget {
  const _Appear({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : MosiMotion.appear,
    curve: MosiMotion.curve,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, MosiMotion.appearRise * (1 - t)),
        child: Transform.scale(
          scale: mix(MosiMotion.appearScale, 1, t),
          child: child,
        ),
      ),
    ),
    child: child,
  );
}

/// 마주 앉은 사람도 읽게 위아래로 두 번 찍는 큰 글자입니다.
class _Word extends StatelessWidget {
  const _Word({
    super.key,
    required this.word,
    required this.name,
    required this.unit,
  });
  final YardWord word;
  final String name;
  final double unit;

  @override
  Widget build(BuildContext context) {
    final (text, note) = switch (word.kind) {
      YardWordKind.result => (
        word.result == null ? '' : YutCopy.result(word.result!),
        (word.result?.throwsAgain ?? false) ? HanokCopy.again : null,
      ),
      YardWordKind.fall => (HanokCopy.fall, HanokCopy.fallNote),
      YardWordKind.capture => (HanokCopy.captured, HanokCopy.again),
      YardWordKind.rank => (HanokCopy.ranked(name, word.rank), null),
    };
    final big =
        word.kind == YardWordKind.result || word.kind == YardWordKind.fall;
    final stamp = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MosiMotion.emphasis,
      builder: (context, t, child) => Opacity(
        opacity: clamp01(t / .5),
        child: Transform.scale(
          scale: t < .55
              ? mix(1.7, .94, Curves.easeOutCubic.transform(t / .55))
              : mix(.94, 1, (t - .55) / .45),
          child: child,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: HanokText.brush(
              (big ? 118 : 84) * unit,
              color: word.kind == YardWordKind.fall
                  ? HanokColors.warning
                  : HanokColors.ink,
              shadows: HanokText.outline(5 * unit),
            ),
          ),
          if (note != null)
            Text(
              note,
              maxLines: 1,
              softWrap: false,
              style: HanokText.brush(
                40 * unit,
                color: HanokColors.warning,
                shadows: HanokText.outline(3.5 * unit),
              ),
            ),
        ],
      ),
    );
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        label: note == null ? text : '$text $note',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: const Alignment(0, -.1),
                  child: RotatedBox(
                    quarterTurns: 2,
                    child: FittedBox(fit: BoxFit.scaleDown, child: stamp),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: const Alignment(0, .1),
                  child: FittedBox(fit: BoxFit.scaleDown, child: stamp),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 오른쪽 위 규칙·설정 버튼입니다.
class _Menu extends StatelessWidget {
  const _Menu({
    required this.unit,
    required this.rules,
    required this.settings,
  });
  final double unit;
  final WidgetBuilder rules;
  final WidgetBuilder settings;

  @override
  Widget build(BuildContext context) {
    final size = math.max(44.0, 48 * unit);
    Widget button(IconData icon, String label, WidgetBuilder builder) =>
        Builder(
          builder: (context) => MosiPressable(
            semanticLabel: label,
            onPressed: () {
              final box = context.findRenderObject() as RenderBox;
              unawaited(
                showMosiDialog<void>(
                  context: context,
                  origin: box.localToGlobal(Offset.zero) & box.size,
                  builder: builder,
                ),
              );
            },
            builder: (context, pressed) => AnimatedScale(
              scale: pressed ? .94 : 1,
              duration: MosiMotion.press,
              child: Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: HanokColors.cream,
                  boxShadow: HanokShape.chipShadow,
                ),
                child: Icon(icon, color: HanokColors.ink, size: size * .54),
              ),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.menu_book_rounded, YutCopy.rules, rules),
        SizedBox(width: 10 * unit),
        button(Icons.settings_rounded, YutCopy.settings, settings),
      ],
    );
  }
}

/// 경기 결과입니다. 이긴 캐릭터는 판([YardStage.celebrating])이 그리고, 여기서는
/// 글자와 두 버튼만 얹습니다. 일반판의 나머지 등수는 이름표 옆에 붙습니다.
class _Result extends StatelessWidget {
  const _Result({
    required this.title,
    required this.unit,
    required this.onRestart,
    required this.onHome,
  });
  final String title;
  final double unit;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 400 * unit,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, .64],
                colors: [
                  HanokColors.winFade.withValues(alpha: 0),
                  HanokColors.winFade.withValues(alpha: .9),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 24 * unit,
        right: 24 * unit,
        bottom: 122 * unit,
        child: _Late(
          delay: .55,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              liveRegion: true,
              child: Text(
                title,
                maxLines: 1,
                style: HanokText.brush(140 * unit, color: HanokColors.cream),
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 38 * unit,
        child: _Late(
          delay: .75,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 214 * unit,
                child: HanokButton(
                  label: HanokCopy.toLobby,
                  primary: false,
                  raised: true,
                  height: 66 * unit,
                  fontSize: 20 * unit,
                  onPressed: onHome,
                ),
              ),
              SizedBox(width: 14 * unit),
              SizedBox(
                width: 280 * unit,
                child: HanokButton(
                  label: HanokCopy.playAgain,
                  height: 66 * unit,
                  fontSize: 22 * unit,
                  onPressed: onRestart,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// 결과 장면에서 캐릭터가 나온 뒤 차례로 나타납니다. [delay]는 0~1입니다.
class _Late extends StatelessWidget {
  const _Late({required this.delay, required this.child});
  final double delay;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : HanokMotion.result,
    builder: (_, value, child) {
      final t = Curves.easeOut.transform(
        clamp01((value - delay) / (1 - delay)),
      );
      return IgnorePointer(
        ignoring: t < 1,
        child: Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - t)),
            child: child,
          ),
        ),
      );
    },
    child: child,
  );
}
