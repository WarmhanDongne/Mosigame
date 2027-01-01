import 'dart:async';
import 'dart:math' as math;

import 'package:game_kit/phone/widgets/game_menu.dart';
import 'package:game_yut/src/hanok/rule_summary.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/shared/widgets/short_handed_notice.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/copy.dart';
import 'package:game_yut/src/hanok/cup.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/parts.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/session.dart';
import 'package:game_yut/src/theme.dart';
import 'package:game_yut/src/timing.dart';
import 'package:game_yut/src/view.dart';

/// 윷놀이·전략 윷놀이의 휴대폰 화면입니다. 던지기, 앞·뒤 고르기, 말 고르기를 맡습니다.
class HanokPhoneScreen extends ConsumerStatefulWidget {
  const HanokPhoneScreen({
    super.key,
    required this.roomCode,
    required this.provider,
    required this.gameId,
    required this.onExitRoom,
  });
  final String roomCode;
  final GameRoomContext provider;
  final String gameId;
  final Future<bool> Function() onExitRoom;

  @override
  ConsumerState<HanokPhoneScreen> createState() => _HanokPhoneScreenState();
}

class _HanokPhoneScreenState extends ConsumerState<HanokPhoneScreen> {
  late final _service = ref.read(yutServiceProvider);
  final _timers = <Timer>[];

  /// 이 시각까지는 태블릿에서 윷이 날아가는 중이라 결과를 보여 주지 않습니다.
  int _hiddenUntil = 0;

  /// 이 시각까지는 방금 나온 결과를 크게 보여 줍니다.
  int _resultUntil = 0;
  final _shortHanded = ShortHandedWatch();
  int _introUntil = 0;
  int _seenRoll = 0;
  int _seenFall = 0;
  int _seenStart = 0;
  bool _busy = false;
  bool _reportedReady = false;
  bool _exitOpen = false;

  late final _look = YutLook.of(widget.gameId);

  /// 천국·지옥에 닿은 말의 장면을 태블릿이 보여 주는 동안입니다.
  int _seenMove = 0;
  int _fateUntil = 0;

  String get _uid => ref.read(yutUidProvider);
  YutSessionArgs get _args =>
      YutSessionArgs(roomCode: widget.roomCode, uid: _uid, watchPrivate: true);

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  Future<bool> _run(Future<Map<String, dynamic>> Function() action) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      return await ref.read(yutSessionProvider(_args).notifier).execute(action);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 새 결과가 오면 태블릿 연출이 끝날 때까지 가립니다. 다시 접속했을 때는 바로 보여 줍니다.
  void _trackReveal(YutGameView game) {
    final roll = game.lastRoll?.createdAt ?? 0;
    final first = _seenStart != game.startedAt;
    if (first &&
        !game.finished &&
        game.round <= 1 &&
        roll == 0 &&
        game.lastMove == null) {
      _introUntil = _later(HanokMotion.phoneIntro);
    }
    if (!first && game.fallenAt > _seenFall) {
      _hide(YutTiming.fallReveal);
    } else if (!first && roll > _seenRoll) {
      _hide(YutTiming.reveal);
      _resultUntil = _later(YutTiming.reveal + HanokMotion.phoneResult);
    }
    final move = game.lastMove, moved = move?.createdAt ?? 0;
    if (!first && moved > _seenMove && move?.fate != null) {
      _fateUntil = _later(YutTiming.fateReveal);
    }
    _seenMove = moved;
    _seenStart = game.startedAt;
    _seenRoll = roll;
    _seenFall = game.fallenAt;
  }

  void _hide(Duration duration) => _hiddenUntil = _later(duration);

  /// [duration] 뒤의 시각을 돌려주고, 그때 화면을 다시 그립니다.
  int _later(Duration duration) {
    final timer = Timer(duration + const Duration(milliseconds: 20), () {
      if (mounted) setState(() {});
    });
    _timers
      ..removeWhere((timer) => !timer.isActive)
      ..add(timer);
    return DateTime.now().millisecondsSinceEpoch + duration.inMilliseconds;
  }

  Future<void> _requestExit(Offset origin) async {
    if (_exitOpen) return;
    _exitOpen = true;
    final game = YutGameView.fromPublic(
      widget.gameId,
      ref.read(yutSessionProvider(_args)).publicState,
    );
    final leave = await SharedPhoneExitModal.show(
      context,
      characterId: game.player(_uid)?.characterId,
      roomCode: widget.roomCode,
    );
    if (leave == true && mounted && await widget.onExitRoom() && mounted) {
      Navigator.of(context).pop(true);
      return;
    }
    _exitOpen = false;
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
    if (game.loaded) _trackReveal(game);
    final now = DateTime.now().millisecondsSinceEpoch;
    final submitted = session.privateState['choiceSubmitted'] == true;
    final intro = game.loaded && now < _introUntil && !game.finished;
    final result = now < _resultUntil && game.lastRoll != null;
    final (key, stage) = _stage(
      game,
      intro: intro,
      hidden: now < _hiddenUntil,
      result: result,
      submitted: submitted,
    );
    if (game.loaded) {
      _shortHanded.update(game.playingUids, finished: game.finished);
    }
    if (game.shortHanded) {
      return Scaffold(
        body: GameShortHandedNotice(
          phone: true,
          players: game.shortHandedPlayers(_shortHanded.left),
          need: GameShortHandedNotice.needPlayers(game.players.length),
          onLobby: () => exitGameRoute(context),
        ),
      );
    }
    final mine = game.turnUid == _uid;
    return Scaffold(
      backgroundColor: intro ? HanokColors.phoneNight : _look.back,
      body: _Ground(
        look: _look,
        night: intro,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (game.loaded)
                _Header(
                  game: game,
                  me: game.player(_uid),
                  night: intro,
                  timed:
                      !intro &&
                      !result &&
                      now >= _hiddenUntil &&
                      !game.paused &&
                      (game.selecting
                          ? !submitted && game.player(_uid)?.alive == true
                          : mine && !game.finished),
                  onExit: _requestExit,
                ),
              if (game.paused)
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: HanokColors.ink,
                    borderRadius: HanokShape.option,
                  ),
                  child: MosiBalancedText(
                    HanokCopy.paused,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    style: HanokText.body(14, color: HanokColors.cream),
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: MosiMotion.swap,
                  switchInCurve: MosiMotion.curve,
                  child: KeyedSubtree(key: ValueKey(key), child: stage),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, Widget) _stage(
    YutGameView game, {
    required bool intro,
    required bool hidden,
    required bool result,
    required bool submitted,
  }) {
    if (!game.loaded) {
      return (
        'loading',
        const Center(
          child: CircularProgressIndicator(color: HanokColors.button),
        ),
      );
    }
    final me = game.player(_uid);
    if (intro && me != null) return ('intro', _Intro(game: game, me: me));
    if (hidden) return ('watch', const _WatchTablet());
    if (result) {
      return (
        'roll-${game.lastRoll!.createdAt}',
        _RollResult(game: game, me: me),
      );
    }
    final move = game.lastMove;
    if (move?.fate case final fate?
        when DateTime.now().millisecondsSinceEpoch < _fateUntil) {
      final keeper = game.pieceKeeper(
        move!.owner,
        move.pieceIds.firstOrNull ?? 0,
      );
      return (
        'fate-${move.createdAt}',
        _FaceNote(player: keeper, text: HanokCopy.fate(fate)),
      );
    }
    if (game.finished) return ('result', _PhoneResult(game: game, me: me));
    if (me == null || !me.alive) return ('wait', _Waiting(game: game));
    if (game.rankOf(_uid) > 0) {
      return ('ranked', _Ranked(rank: game.rankOf(_uid), me: me));
    }
    final mine = game.turnUid == _uid;
    if (game.selecting) {
      return (
        'pick-${game.round}-${game.pool.length}-${game.lastRoll?.createdAt}',
        _PickSide(
          game: game,
          me: me,
          submitted: submitted,
          busy: _busy,
          onSubmit: (front) =>
              _run(() => _service.command.choose(widget.roomCode, front)),
        ),
      );
    }
    if (game.rolling && mine) {
      return (
        'throw-${game.round}-${game.lastRoll?.createdAt}',
        _ThrowStage(
          game: game,
          enabled: !game.paused,
          onBegin: () => _service.command.beginThrow(widget.roomCode),
          onThrow: (held) => _run(
            () => _service.command.roll(
              widget.roomCode,
              heldMs: held.inMilliseconds,
            ),
          ),
        ),
      );
    }
    if (game.moving && mine) {
      return (
        'move-${game.round}-${game.lastMove?.createdAt}-${game.pool.length}',
        _MoveStage(
          game: game,
          busy: _busy || game.paused,
          onPreview: _preview,
          onMove: (option) => unawaited(
            _run(
              () => _service.command.move(
                widget.roomCode,
                option.pieceId,
                option.chip.index,
              ),
            ),
          ),
        ),
      );
    }
    return ('wait-${game.phase}-${game.turnUid}', _Waiting(game: game));
  }

  YutMoveOption? _previewNext;
  bool _previewSending = false;

  /// 고르는 중인 말을 태블릿에 비춥니다. 여러 번 바꿔도 마지막 선택만 보냅니다.
  /// 미리보기가 실패해도 게임은 그대로 이어지므로 오류를 알리지 않습니다.
  Future<void> _preview(YutMoveOption option) async {
    _previewNext = option;
    if (_previewSending) return;
    _previewSending = true;
    while (_previewNext != null && mounted) {
      final next = _previewNext!;
      _previewNext = null;
      try {
        await _service.command.preview(
          widget.roomCode,
          pieceId: next.pieceId,
          poolIndex: next.chip.index,
        );
      } catch (error) {
        debugPrint('윷놀이 미리보기 전송 실패: $error');
      }
    }
    _previewSending = false;
  }
}

/// 화면 바탕입니다. 게임마다 다른 그림과 색을 이 아래 화면에 알려 줍니다.
class _Ground extends StatelessWidget {
  const _Ground({required this.look, required this.night, required this.child});
  final YutLook look;
  final bool night;
  final Widget child;

  @override
  Widget build(BuildContext context) => YutLookScope(
    look: look,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (!night) YutPhoneGround(look: look),
        child,
      ],
    ),
  );
}

/// 내 얼굴과 닉네임, 나온 말, 남은 시간, 나가기입니다. 모든 장면에서 자리를 지킵니다.
class _Header extends StatelessWidget {
  const _Header({
    required this.game,
    required this.me,
    required this.night,
    required this.timed,
    required this.onExit,
  });
  final YutGameView game;
  final YutPlayerView? me;
  final bool night;
  final bool timed;
  final void Function(Offset origin) onExit;

  @override
  Widget build(BuildContext context) {
    final me = this.me;
    final front = night ? HanokColors.cream : HanokColors.ink;
    Widget rules(BuildContext _) => HanokPhoneRules(gameId: game.gameId);
    final style = ShowPhoneHeaderStyle(
      foreground: front,
      ring: HanokColors.green,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 18, 6),
      child: me == null
          ? Align(
              alignment: Alignment.centerRight,
              child: PhoneGameMenu(rules: rules, onExit: onExit),
            )
          : ShowPhoneHeader(
              characterId: me.characterId,
              nickname: me.nickname,
              style: style,
              ring: HanokTeam.color(me.team),
              below: _Goals(
                count: game.finishedCount(game.ownerKeyOf(me.uid)),
                me: me,
                color: front,
              ),
              showTimer: timed,
              expiresAt: game.deadlineAt,
              warnsTimeUp: timed,
              rules: rules,
              onExit: onExit,
            ),
    );
  }
}

/// 판을 다 돌아 나온 말입니다. 아직이면 흐리게 비워 둡니다.
class _Goals extends StatelessWidget {
  const _Goals({required this.count, required this.me, required this.color});
  final int count;
  final YutPlayerView me;
  final Color color;

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${HanokCopy.outPieces} $count',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MosiText(
          HanokCopy.outPieces,
          style: HanokText.body(14, color: color, weight: FontWeight.w600),
        ),
        for (var i = 0; i < 2; i++)
          Container(
            width: _size,
            height: _size,
            margin: const EdgeInsets.only(left: 5),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < count
                  ? HanokTeam.color(me.team)
                  : HanokTeam.color(me.team).withValues(alpha: .3),
            ),
            child: Opacity(
              opacity: i < count ? 1 : .35,
              child: ClipOval(
                child: MosiFace(characterId: me.characterId, size: _size - 4),
              ),
            ),
          ),
      ],
    ),
  );
}

/// 게임이 시작될 때 내가 누구인지 알려 줍니다.
class _Intro extends StatelessWidget {
  const _Intro({required this.game, required this.me});
  final YutGameView game;
  final YutPlayerView me;

  @override
  Widget build(BuildContext context) {
    final mate = game.strategy
        ? game.teamPlayers(me.team!).where((p) => p.uid != me.uid).firstOrNull
        : null;
    final color = HanokTeam.color(me.team);
    return _Centered(
      children: [
        ShowPhoneFace(
          characterId: me.characterId,
          size: 190,
          ring: color,
          ringWidth: 8,
        ),
        const SizedBox(height: 26),
        MosiBalancedText(
          HanokCopy.iAm(me.nickname),
          textAlign: TextAlign.center,
          style: HanokText.brush(46, color: HanokColors.cream, height: 1.26),
        ),
        if (mate != null) ...[
          const SizedBox(height: 14),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShowPhoneFace(
                characterId: mate.characterId,
                size: 48,
                ring: color,
                ringWidth: 4,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: MosiText(
                  HanokCopy.withMate(mate.nickname),
                  style: HanokText.body(20, color: HanokColors.cream),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 방금 던진 결과를 크게 보여 줍니다. 팀전은 누가 어느 면을 냈는지도 함께입니다.
class _RollResult extends StatelessWidget {
  const _RollResult({required this.game, required this.me});
  final YutGameView game;
  final YutPlayerView? me;

  @override
  Widget build(BuildContext context) {
    final roll = game.lastRoll!;
    final name = YutCopy.result(roll.result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MosiText(
                    name,
                    style: HanokText.brush(name.length > 1 ? 120 : 170),
                  ),
                  const SizedBox(height: 20),
                  if (game.strategy)
                    _teams(roll)
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (i, up) in roll.stickUps.indexed)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 7),
                            child: HanokStickIcon(
                              flat: !up,
                              width: 50,
                              backDo: i == 0,
                              outline: true,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        _Sheet(
          children: [
            SizedBox(
              height: 96,
              child: Center(
                child: MosiText(
                  HanokCopy.steps(roll.result.steps),
                  style: HanokText.body(28),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _teams(YutRollView roll) {
    final ours = me?.team ?? YutTeam.blue;
    final theirs = ours == YutTeam.blue ? YutTeam.white : YutTeam.blue;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final team in [ours, theirs])
          Container(
            width: 164,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 18),
            decoration: BoxDecoration(
              color: HanokTeam.color(team),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                MosiText(
                  team == ours ? HanokCopy.ourTeam : HanokCopy.theirTeam,
                  style: HanokText.body(19, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final player in game.teamPlayers(team))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        child: Column(
                          children: [
                            HanokStickIcon(
                              flat: !(roll.revealed[player.uid] ?? true),
                              width: 44,
                              cap: HanokTeam.stick(player),
                              outline: true,
                            ),
                            const SizedBox(height: 9),
                            HanokFace(
                              characterId: player.characterId,
                              size: 44,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 화면 가운데에 세로로 쌓고, 좁으면 함께 줄입니다.
class _Centered extends StatelessWidget {
  const _Centered({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 0, 22, 40),
    child: LayoutBuilder(
      builder: (context, box) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: box.maxWidth,
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    ),
  );
}

/// 화면 아래에 붙는 조작 판입니다.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: HanokColors.paper,
      borderRadius: HanokShape.sheet,
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

/// 할 일을 알리는 가운데 제목입니다. [face]가 있으면 차례인 사람 얼굴을 붙입니다.
class _Title extends StatelessWidget {
  const _Title({
    required this.title,
    this.body,
    this.face,
    this.color = HanokColors.ink,
  });
  final Color color;
  final String title;
  final String? body;
  final YutPlayerView? face;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (face case final player?) ...[
                ShowPhoneFace(
                  characterId: player.characterId,
                  size: 50,
                  ring: HanokTeam.color(player.team),
                  ringWidth: 4,
                ),
                const SizedBox(width: 12),
              ],
              MosiText(
                title,
                maxLines: 1,
                style: HanokText.brush(38, height: 1.3, color: color),
              ),
            ],
          ),
        ),
        if (body != null) ...[
          const SizedBox(height: 2),
          MosiBalancedText(
            body!,
            textAlign: TextAlign.center,
            style: HanokText.body(17, color: color),
          ),
        ],
      ],
    ),
  );
}

/// 이번 차례에 모아 둔 결과입니다. [selected]가 있으면 골라 쓸 수 있습니다.
class _Pool extends StatelessWidget {
  const _Pool({required this.pool, this.selected, this.onSelect});
  final List<YutChip> pool;
  final int? selected;
  final ValueChanged<YutChip>? onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final chip in pool)
        Semantics(
          button: onSelect != null,
          selected: selected == chip.index,
          label: '${YutCopy.result(chip.result)} ${YutCopy.steps(chip.result)}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onSelect == null ? null : () => onSelect!(chip),
            child: AnimatedContainer(
              duration: MosiMotion.state,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected == chip.index
                    ? HanokColors.ink
                    : HanokColors.paper,
                borderRadius: HanokShape.pill,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MosiText(
                    YutCopy.result(chip.result),
                    style: HanokText.brush(
                      25,
                      height: 1,
                      color: selected == chip.index
                          ? HanokColors.cream
                          : HanokColors.ink,
                    ),
                  ),
                  const SizedBox(width: 7),
                  MosiText(
                    YutCopy.steps(chip.result),
                    style: HanokText.body(
                      14,
                      height: 1,
                      color: selected == chip.index
                          ? HanokColors.cream
                          : HanokColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// 일반판: 흔들거나 꾹 눌러 윷 네 개를 던집니다.
class _ThrowStage extends StatefulWidget {
  const _ThrowStage({
    required this.game,
    required this.enabled,
    required this.onBegin,
    required this.onThrow,
  });
  final YutGameView game;
  final bool enabled;
  final Future<Object?> Function() onBegin;
  final Future<bool> Function(Duration held) onThrow;

  @override
  State<_ThrowStage> createState() => _ThrowStageState();
}

class _ThrowStageState extends State<_ThrowStage> with WidgetsBindingObserver {
  static const _motionChannel = EventChannel('mosigame/yut_motion/events');
  static const _gravity = 9.81;

  /// 이만큼 중력에서 벗어나면 흔드는 것으로 봅니다(m/s²).
  static const _threshold = 2.2;

  late final _cup = CupModel(onKnock: HapticFeedback.lightImpact);
  StreamSubscription<dynamic>? _motion;
  Offset _still = Offset.zero;
  bool _stillReady = false;
  bool _motionAvailable = true;

  DateTime? _startedAt;
  bool _pressing = false;
  bool _announced = false;
  Future<void> _begin = Future.value();
  Timer? _stopTimer;
  Timer? _announceTimer;
  Timer? _fallTimer;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  @override
  void didUpdateWidget(_ThrowStage old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) {
      if (widget.enabled) {
        _listen();
      } else {
        _cancel();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _listen();
    } else {
      _cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopListening();
    _stopTimer?.cancel();
    _announceTimer?.cancel();
    _fallTimer?.cancel();
    _cup.dispose();
    super.dispose();
  }

  void _listen() {
    if (_motion != null || !widget.enabled || _sent || !_motionAvailable) {
      return;
    }
    _motion = _motionChannel.receiveBroadcastStream().listen(
      _onMotion,
      onError: (Object _) {
        _stopListening();
        if (mounted) setState(() => _motionAvailable = false);
      },
    );
  }

  void _stopListening() {
    unawaited(_motion?.cancel());
    _motion = null;
    _stillReady = false;
  }

  /// 앱이 가려지거나 게임이 멈추면 던지지 않은 것으로 되돌립니다.
  void _cancel() {
    _stopListening();
    if (_startedAt != null && !_sent) _calm();
  }

  void _onMotion(dynamic event) {
    if (event is! List || event.length < 3 || _sent || _pressing) return;
    final x = (event[0] as num?)?.toDouble();
    final y = (event[1] as num?)?.toDouble();
    final z = (event[2] as num?)?.toDouble();
    if (x == null || y == null || z == null) return;
    // iOS(CoreMotion)는 안드로이드와 부호가 반대라 맞춥니다.
    final raw = defaultTargetPlatform == TargetPlatform.iOS
        ? Offset(-x, -y)
        : Offset(x, y);
    if (!_stillReady) {
      _still = raw;
      _stillReady = true;
    }
    _still = _still * .82 + raw * .18;
    final force = (math.sqrt(x * x + y * y + z * z) - _gravity).abs();
    if (force < _threshold) return;
    final started = _startedAt;
    if (started == null) {
      _start(pressing: false);
    } else if (DateTime.now().difference(started) >= YutTiming.minShake) {
      _announce();
    }
    _cup.kick(raw - _still);
    _stopTimer?.cancel();
    _stopTimer = Timer(YutTiming.shakeStop, _stopped);
  }

  void _start({required bool pressing}) {
    _startedAt = DateTime.now();
    _announced = false;
    setState(() => _pressing = pressing);
    _cup
      ..shaking = !pressing
      ..pressing = pressing
      ..kick(Offset.zero);
    if (pressing) _announceTimer = Timer(YutTiming.minShake, _announce);
    _fallTimer = Timer(
      YutTiming.fall + const Duration(milliseconds: 20),
      () => _send(),
    );
  }

  /// 스치듯 움직인 것은 알리지 않고, 정말 흔들거나 누를 때만 태블릿에 보여 줍니다.
  void _announce() {
    if (_announced || _sent) return;
    _announced = true;
    _begin = widget.onBegin().then<void>((_) {}).catchError((Object error) {
      debugPrint('윷 흔들기 시작 전송 실패: $error');
    });
  }

  void _stopped() {
    final started = _startedAt;
    if (started == null || _sent) return;
    if (!_announced) {
      _calm();
      return;
    }
    // 멈춘 것을 알아차리는 데 걸린 시간은 흔든 시간에서 뺍니다.
    final held = DateTime.now().difference(started) - YutTiming.shakeStop;
    unawaited(_send(held));
  }

  void _calm() {
    _announceTimer?.cancel();
    _fallTimer?.cancel();
    _stopTimer?.cancel();
    _startedAt = null;
    _cup
      ..shaking = false
      ..pressing = false;
    if (mounted) setState(() => _pressing = false);
  }

  Future<void> _send([Duration? held]) async {
    final started = _startedAt;
    if (_sent || started == null) return;
    final elapsed = held ?? DateTime.now().difference(started);
    _sent = true;
    _calm();
    _startedAt = started;
    _stopListening();
    HapticFeedback.heavyImpact();
    setState(() {});
    // 시작 알림이 던지기보다 늦게 도착해 다음 차례를 건드리지 않도록 기다립니다.
    await _begin;
    final ok = await widget.onThrow(elapsed);
    if (!ok && mounted) {
      setState(() {
        _sent = false;
        _startedAt = null;
      });
      _cup.reset();
      _listen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final again = widget.game.pool.isNotEmpty;
    final started = _sent ? null : _startedAt;
    // 던진 뒤에는 휴대폰의 윷을 치우고 태블릿을 보라고만 알립니다.
    return AnimatedSwitcher(
      duration: MosiMotion.swap,
      switchInCurve: MosiMotion.curve,
      child: _sent ? const _WatchTablet() : _throwing(again, started),
    );
  }

  Widget _throwing(bool again, DateTime? started) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (started == null)
          _Title(
            title: again ? HanokCopy.throwAgain : HanokCopy.myTurn,
            body: HanokCopy.throwGuide,
          )
        else
          HanokShakeCount(
            startedAt:
                started.millisecondsSinceEpoch + ServerClock.offsetMillis,
            builder: (context, seconds) => seconds > 1
                ? _Title(
                    title: HanokCopy.nowShaking,
                    body: HanokCopy.stopInTime,
                  )
                : _Title(
                    title: HanokCopy.throwNow,
                    body: HanokCopy.fallSoon,
                    color: HanokColors.warning,
                  ),
          ),
        if (again)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: _Pool(pool: widget.game.pool),
          ),
        Expanded(child: YutCup(model: _cup)),
        _Sheet(
          children: [
            const HanokResultChart(strategy: false),
            const SizedBox(height: 18),
            if (!_motionAvailable) ...[
              MosiBalancedText(
                HanokCopy.noShake,
                textAlign: TextAlign.center,
                style: HanokText.body(14, color: HanokColors.muted),
              ),
              const SizedBox(height: 10),
            ],
            _HoldButton(
              pressing: _pressing,
              enabled: widget.enabled,
              onDown: () {
                if (_startedAt == null) _start(pressing: true);
              },
              onUp: () {
                if (_pressing) unawaited(_send());
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 누르고 있는 동안 윷이 흔들리고, 떼면 던져지는 버튼입니다.
class _HoldButton extends StatelessWidget {
  const _HoldButton({
    required this.pressing,
    required this.enabled,
    required this.onDown,
    required this.onUp,
  });
  final bool pressing;
  final bool enabled;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: HanokCopy.throwButton,
    onTap: enabled
        ? () {
            // 화면 읽기 사용자는 누르고 있기 어려워 한 번에 던집니다.
            onDown();
            onUp();
          }
        : null,
    excludeSemantics: true,
    child: Listener(
      onPointerDown: enabled ? (_) => onDown() : null,
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: AnimatedContainer(
        duration: pressing ? MosiMotion.press : MosiMotion.release,
        height: 66,
        alignment: Alignment.center,
        transform: Matrix4.translationValues(
          0,
          pressing ? HanokShape.buttonDepth : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: enabled ? HanokColors.button : HanokColors.pale,
          borderRadius: HanokShape.button,
          boxShadow: [
            if (enabled && !pressing)
              const BoxShadow(
                color: HanokColors.buttonShade,
                offset: Offset(0, HanokShape.buttonDepth),
              ),
          ],
        ),
        child: MosiText(
          pressing ? HanokCopy.releaseToThrow : HanokCopy.shakeOrPress,
          maxLines: 1,
          softWrap: false,
          style: HanokText.body(
            21,
            color: enabled ? Colors.white : HanokColors.muted,
            height: 1,
          ),
        ),
      ),
    ),
  );
}

/// 전략판: 내 윷 하나의 앞·뒤를 몰래 고릅니다.
class _PickSide extends StatefulWidget {
  const _PickSide({
    required this.game,
    required this.me,
    required this.submitted,
    required this.busy,
    required this.onSubmit,
  });
  final YutGameView game;
  final YutPlayerView me;
  final bool submitted;
  final bool busy;
  final Future<bool> Function(bool front) onSubmit;

  @override
  State<_PickSide> createState() => _PickSideState();
}

class _PickSideState extends State<_PickSide> {
  bool _front = false;
  bool _sending = false;

  void _choose(bool front) {
    if (_front == front || _sending || widget.submitted) return;
    HapticFeedback.selectionClick();
    setState(() => _front = front);
  }

  Future<void> _submit() async {
    if (_sending || widget.submitted) return;
    setState(() => _sending = true);
    final ok = await widget.onSubmit(_front);
    if (!ok && mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game, me = widget.me;
    final mover = game.player(game.turnUid);
    final done = _sending || widget.submitted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(
          title: mover?.uid == me.uid
              ? HanokCopy.myTurn
              : HanokCopy.turnOf(mover?.nickname ?? ''),
          face: mover,
        ),
        if (!done) const _FlickUp(),
        if (game.pool.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: _Pool(pool: game.pool),
          ),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: !done,
                label: _front ? HanokCopy.frontSide : HanokCopy.backSide,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: done ? null : () => _choose(!_front),
                  onVerticalDragEnd: done
                      ? null
                      : (details) {
                          if ((details.primaryVelocity ?? 0) < -350) {
                            unawaited(_submit());
                          }
                        },
                  child: YutChoiceStick(
                    flat: !_front,
                    sent: done,
                    team: me.team,
                  ),
                ),
              ),
              if (done) Center(child: _AllChoices(game: game)),
            ],
          ),
        ),
        Center(
          child: Container(
            width: 280,
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: HanokColors.paper,
              borderRadius: HanokShape.pill,
              boxShadow: [
                BoxShadow(
                  color: YutLookScope.of(context).paperShade,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                for (final front in const [true, false]) ...[
                  if (!front) const SizedBox(width: 4),
                  Expanded(
                    child: _SideButton(
                      front: front,
                      selected: _front == front,
                      onTap: done ? null : () => _choose(front),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        _Sheet(
          children: [
            const HanokResultChart(strategy: true),
            const SizedBox(height: 18),
            HanokButton(
              label: done
                  ? HanokCopy.chosen(
                      math.max(1, game.choiceCount),
                      game.players.values.where((p) => p.alive).length,
                    )
                  : HanokCopy.throwButton,
              onPressed: done || widget.busy ? null : _submit,
              height: 64,
              fontSize: 24,
            ),
          ],
        ),
      ],
    );
  }
}

/// 윷을 위로 튕겨 던질 수 있다고 알리는 화살표입니다.
class _FlickUp extends StatefulWidget {
  const _FlickUp();

  @override
  State<_FlickUp> createState() => _FlickUpState();
}

class _FlickUpState extends State<_FlickUp>
    with SingleTickerProviderStateMixin {
  late final _nudge = AnimationController(
    vsync: this,
    duration: HanokMotion.turnBob,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context)) unawaited(_nudge.repeat());
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _nudge,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 6 - 8 * math.sin(_nudge.value * math.pi)),
        child: child,
      ),
      child: const Icon(
        Icons.keyboard_arrow_up_rounded,
        size: 48,
        color: HanokColors.ink,
      ),
    ),
  );
}

/// 네 사람 중 누가 골랐는지만 보여 줍니다. 무엇을 골랐는지는 알려 주지 않습니다.
class _AllChoices extends StatelessWidget {
  const _AllChoices({required this.game});
  final YutGameView game;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final player in game.seated)
        if (player.alive)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedOpacity(
              duration: MosiMotion.state,
              opacity: game.choiceUids.contains(player.uid) ? 1 : .45,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  HanokFace(
                    characterId: player.characterId,
                    size: 62,
                    ring: HanokTeam.color(player.team),
                  ),
                  if (game.choiceUids.contains(player.uid))
                    const Positioned(
                      right: -3,
                      top: -3,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: HanokColors.ink,
                        child: Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: HanokColors.cream,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
    ],
  );
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.front,
    required this.selected,
    required this.onTap,
  });
  final bool front;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: MosiPressable(
      onPressed: onTap,
      semanticLabel: front ? HanokCopy.frontSide : HanokCopy.backSide,
      builder: (context, pressed) => AnimatedContainer(
        duration: MosiMotion.state,
        height: 50,
        decoration: BoxDecoration(
          color: selected ? HanokColors.ink : HanokColors.pale,
          borderRadius: HanokShape.pill,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HanokStickIcon(flat: !front, width: 9, outline: true),
            const SizedBox(width: 11),
            MosiText(
              front ? HanokCopy.frontSide : HanokCopy.backSide,
              style: HanokText.body(
                20,
                height: 1,
                color: selected ? HanokColors.cream : HanokColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 쓸 결과와 움직일 말을 고릅니다. 말·길·버튼을 누르면 바로 움직입니다.
/// 고를 수 있는 도착 칸은 태블릿에도 같은 색으로 보입니다.
class _MoveStage extends StatefulWidget {
  const _MoveStage({
    required this.game,
    required this.busy,
    required this.onPreview,
    required this.onMove,
  });
  final YutGameView game;
  final bool busy;
  final ValueChanged<YutMoveOption> onPreview;
  final ValueChanged<YutMoveOption> onMove;

  @override
  State<_MoveStage> createState() => _MoveStageState();
}

class _MoveStageState extends State<_MoveStage> {
  int _chip = 0;

  List<YutMoveOption> _optionsOf(YutChip chip) =>
      widget.game.choicesFor(widget.game.turnOwner ?? '', chip);

  @override
  void initState() {
    super.initState();
    final pool = widget.game.pool;
    final usable = pool.where((chip) => _optionsOf(chip).isNotEmpty);
    _chip = (usable.firstOrNull ?? pool.first).index;
    if (pool.length > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
  }

  YutChip get _selectedChip => widget.game.pool.firstWhere(
    (chip) => chip.index == _chip,
    orElse: () => widget.game.pool.first,
  );

  /// 어느 결과를 고르는 중인지 태블릿에 알려 같은 도착 칸을 보이게 합니다.
  void _show() {
    if (!mounted) return;
    final first = _optionsOf(_selectedChip).firstOrNull;
    if (first != null) widget.onPreview(first);
  }

  void _move(YutMoveOption option) {
    if (widget.busy) return;
    HapticFeedback.selectionClick();
    widget.onMove(option);
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game, owner = game.turnOwner ?? '';
    final options = _optionsOf(_selectedChip);
    final single = game.pool.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                if (single) ...[
                  MosiText(
                    YutCopy.result(_selectedChip.result),
                    style: HanokText.brush(62, height: 1.16),
                  ),
                  const SizedBox(width: 14),
                ],
                MosiText(
                  single ? HanokCopy.whichPiece : HanokCopy.useWhich,
                  style: HanokText.body(23),
                ),
              ],
            ),
          ),
        ),
        if (!single)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _Pool(
              pool: game.pool,
              selected: _chip,
              onSelect: (chip) {
                if (chip.index == _chip) return;
                HapticFeedback.selectionClick();
                setState(() => _chip = chip.index);
                _show();
              },
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: HanokColors.paper,
                    borderRadius: HanokShape.card,
                    boxShadow: [
                      BoxShadow(
                        color: YutLookScope.of(context).paperShade,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _MiniBoard(
                    game: game,
                    owner: owner,
                    options: options,
                    onPick: _move,
                  ),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          child: Column(
            children: [
              if (options.isEmpty)
                MosiBalancedText(
                  HanokCopy.noPiece,
                  textAlign: TextAlign.center,
                  style: HanokText.body(17, color: HanokColors.muted),
                ),
              for (var row = 0; row < options.length; row += 2) ...[
                if (row > 0) const SizedBox(height: 14),
                Row(
                  children: [
                    for (
                      var i = row;
                      i < math.min(row + 2, options.length);
                      i++
                    ) ...[
                      if (i > row) const SizedBox(width: 10),
                      Expanded(
                        child: _isCrowded(options)
                            ? _PlainOption(
                                number: i + 1,
                                option: options[i],
                                onTap: widget.busy
                                    ? null
                                    : () => _move(options[i]),
                              )
                            : _OptionButton(
                                number: i + 1,
                                option: options[i],
                                face: game
                                    .pieceKeeper(owner, options[i].pieceId)
                                    ?.characterId,
                                onTap: widget.busy
                                    ? null
                                    : () => _move(options[i]),
                              ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

String? _optionTag(YutMoveOption option, YutLook look) => option.goesHome
    ? HanokCopy.goHome
    : look == YutLook.pond && option.end == YutBoard.heaven
    ? YutCopy.heaven
    : look == YutLook.pond && option.end == YutBoard.hell
    ? YutCopy.hell
    : option.captures
    ? HanokCopy.capture
    : option.stacks
    ? HanokCopy.stack
    : null;

/// 갈 곳이 셋 이상인지입니다. 그러면 얇은 길과 번호만 남겨 단순하게 보여 줍니다.
bool _isCrowded(List<YutMoveOption> options) => options.length > 2;

/// 갈 곳이 많을 때의 버튼입니다. 번호와 한 마디만 있습니다.
class _PlainOption extends StatelessWidget {
  const _PlainOption({
    required this.number,
    required this.option,
    required this.onTap,
  });
  final int number;
  final YutMoveOption option;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tag = _optionTag(option, YutLookScope.of(context)),
        style = HanokChoice.of(number - 1);
    final label = tag != null
        ? (option.goesHome ? tag : '$tag!')
        : option.from < 0
        ? HanokCopy.newPiece
        : HanokCopy.movePiece;
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: '$number, $label',
      builder: (context, pressed) => AnimatedContainer(
        duration: MosiMotion.press,
        height: 64,
        transform: Matrix4.translationValues(
          0,
          pressed ? HanokShape.buttonDepth : 0,
          0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: HanokColors.paper,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (!pressed)
              BoxShadow(
                color: YutLookScope.of(context).paperShade,
                offset: const Offset(0, HanokShape.buttonDepth),
              ),
          ],
        ),
        child: Row(
          spacing: 12,
          children: [
            _Number(number, size: 36, color: style.fill, ink: style.ink),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: MosiText(label, style: HanokText.body(20)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.number,
    required this.option,
    required this.face,
    required this.onTap,
  });
  final int number;
  final YutMoveOption option;
  final String? face;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = option.from < 0
        ? HanokCopy.newPiece
        : option.count > 1
        ? HanokCopy.carried(option.count)
        : HanokCopy.boardPiece;
    final tag = _optionTag(option, YutLookScope.of(context)),
        style = HanokChoice.of(number - 1);
    return MosiPressable(
      onPressed: onTap,
      semanticLabel: tag == null ? '$number, $label' : '$number, $label, $tag',
      builder: (context, pressed) => AnimatedContainer(
        duration: MosiMotion.press,
        height: 84,
        transform: Matrix4.translationValues(
          0,
          pressed ? HanokShape.buttonDepth : 0,
          0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: style.fill,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            if (!pressed)
              BoxShadow(
                color: style.shade,
                offset: const Offset(0, HanokShape.buttonDepth),
              ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ShowPhoneFace(
                      characterId: face,
                      size: 50,
                      ring: Colors.white,
                      ringWidth: 3,
                    ),
                    Positioned(
                      right: -6,
                      top: -6,
                      child: _Number(
                        number,
                        size: 25,
                        color: HanokColors.ink,
                        ink: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MosiText(
                      label,
                      style: HanokText.body(18, color: style.ink),
                    ),
                    if (tag != null)
                      MosiText(
                        option.goesHome ? tag : '$tag!',
                        style: HanokText.body(21, color: style.ink),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(
    this.number, {
    required this.size,
    required this.color,
    required this.ink,
    this.border = 0,
  });
  final int number;
  final double size;
  final Color color;
  final Color ink;
  final double border;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: border > 0
          ? Border.all(color: HanokColors.paper, width: border)
          : null,
    ),
    child: MosiText(
      '$number',
      style: HanokText.body(size * .6, color: ink, height: 1),
    ),
  );
}

/// 휴대폰 속 작은 윷판입니다. 말, 갈 길, 도착 칸 가운데 어디를 눌러도 고를 수 있습니다.
class _MiniBoard extends StatefulWidget {
  const _MiniBoard({
    required this.game,
    required this.owner,
    required this.options,
    required this.onPick,
  });
  final YutGameView game;
  final String owner;
  final List<YutMoveOption> options;
  final ValueChanged<YutMoveOption> onPick;

  @override
  State<_MiniBoard> createState() => _MiniBoardState();
}

class _MiniBoardState extends State<_MiniBoard>
    with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: HanokMotion.run);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.stop();
    } else if (!_run.isAnimating) {
      unawaited(_run.repeat());
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  /// 366칸 시안에서 판이 차지하는 자리입니다.
  static const _design = 366.0;

  static Offset _place(double k, int node) {
    final (x, z) = YardMap.node(node == YutBoard.home || node < 0 ? 0 : node);
    return Offset(
      (183 + x / YardMap.halfX * 145) * k,
      (180 + z / YardMap.halfZ * 140) * k,
    );
  }

  static List<Offset> _points(double k, YutMoveOption option) => [
    _place(k, option.from),
    for (final node in option.path) _place(k, node),
  ];

  static Offset _along(List<Offset> points, double t) {
    final lengths = [
      for (var i = 1; i < points.length; i++)
        (points[i] - points[i - 1]).distance,
    ];
    var left = lengths.fold(0.0, (sum, length) => sum + length) * t;
    for (final (i, length) in lengths.indexed) {
      if (left <= length || i == lengths.length - 1) {
        return Offset.lerp(
          points[i],
          points[i + 1],
          length == 0 ? 1 : clamp01(left / length),
        )!;
      }
      left -= length;
    }
    return points.last;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final k = box.biggest.shortestSide / _design;
      final game = widget.game, owner = widget.owner;
      final crowded = _isCrowded(widget.options);
      String? faceOf(String owner, int id) =>
          game.pieceKeeper(owner, id)?.characterId;
      Widget face(
        Offset at,
        String? character,
        double size,
        Color ring,
        double width, {
        double opacity = 1,
      }) => Positioned(
        left: at.dx - size * k / 2,
        top: at.dy - size * k / 2,
        child: Opacity(
          opacity: opacity,
          child: ShowPhoneFace(
            characterId: character,
            size: size * k,
            ring: ring,
            ringWidth: width * k,
          ),
        ),
      );
      final foes = <Widget>[];
      game.pieces.forEach((other, list) {
        if (other == owner) return;
        for (final piece in list) {
          if (!piece.onBoard) continue;
          foes.add(
            face(
              _place(k, piece.position),
              faceOf(other, piece.id),
              34,
              HanokTeam.color(game.teamOfOwner(other)),
              3,
            ),
          );
        }
      });
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _tap(details.localPosition, k),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _MiniPainter(widget.options, YutLookScope.of(context)),
              ),
            ),
            ...foes,
            if (crowded)
              for (final (i, option) in widget.options.indexed)
                Positioned(
                  left: _place(k, option.end).dx - 20 * k,
                  top: _place(k, option.end).dy - 20 * k,
                  child: _Number(
                    i + 1,
                    size: 40 * k,
                    color: HanokChoice.of(i).fill,
                    ink: HanokChoice.of(i).ink,
                    border: 4 * k,
                  ),
                )
            else
              for (final (i, option) in widget.options.indexed) ...[
                AnimatedBuilder(
                  animation: _run,
                  builder: (_, child) {
                    final t = _run.value;
                    final at = _along(
                      _points(k, option),
                      Curves.easeInOut.transform(clamp01(t / .74)),
                    );
                    return Positioned(
                      left: at.dx - 16.5 * k,
                      top: at.dy - 16.5 * k,
                      child: Opacity(
                        opacity: clamp01(math.min(t / .12, (.86 - t) / .12)),
                        child: child,
                      ),
                    );
                  },
                  child: ShowPhoneFace(
                    characterId: faceOf(owner, option.pieceId),
                    size: 33 * k,
                    ring: HanokChoice.of(i).fill,
                    ringWidth: 3 * k,
                  ),
                ),
                _end(option, i, k, faceOf),
              ],
            for (final (i, option) in widget.options.indexed) ...[
              face(
                _place(k, option.from),
                faceOf(owner, option.pieceId),
                50,
                HanokChoice.of(i).fill,
                5,
              ),
              Positioned(
                left: _place(k, option.from).dx + 5 * k,
                top: _place(k, option.from).dy - 32 * k,
                child: _Number(
                  i + 1,
                  size: 28 * k,
                  color: HanokChoice.of(i).fill,
                  ink: HanokChoice.of(i).ink,
                  border: 3 * k,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  /// 도착 칸입니다. 잡을 말이 있으면 그 얼굴을, 아니면 내 말을 흐리게 보여 줍니다.
  Widget _end(
    YutMoveOption option,
    int index,
    double k,
    String? Function(String owner, int id) faceOf,
  ) {
    final style = HanokChoice.of(index), at = _place(k, option.end);
    final tag = _optionTag(option, YutLookScope.of(context));
    String? foe;
    if (option.captures) {
      widget.game.pieces.forEach((other, list) {
        if (other == widget.owner) return;
        for (final piece in list) {
          if (piece.onBoard && piece.position == option.end) {
            foe = faceOf(other, piece.id);
          }
        }
      });
    }
    return Positioned(
      left: at.dx - 50 * k,
      top: at.dy - 53 * k,
      width: 100 * k,
      height: 106 * k,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56 * k,
            height: 56 * k,
            padding: EdgeInsets.all(6 * k),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: style.fill,
            ),
            child: ClipOval(
              child: ColoredBox(
                color: Colors.white,
                child: Opacity(
                  opacity: foe == null ? .5 : 1,
                  child: MosiFace(
                    characterId: foe ?? faceOf(widget.owner, option.pieceId),
                    size: 44 * k,
                  ),
                ),
              ),
            ),
          ),
          if (tag != null)
            Align(
              alignment: at.dy > 80 * k
                  ? Alignment.topCenter
                  : Alignment.bottomCenter,
              child: Container(
                height: 30 * k,
                padding: EdgeInsets.symmetric(horizontal: 11 * k),
                decoration: BoxDecoration(
                  color: style.fill,
                  borderRadius: HanokShape.pill,
                  border: Border.all(color: HanokColors.paper, width: 3 * k),
                ),
                child: Center(
                  widthFactor: 1,
                  child: MosiText(
                    tag,
                    maxLines: 1,
                    style: HanokText.body(15 * k, color: style.ink, height: 1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _tap(Offset at, double k) {
    YutMoveOption? best;
    var near = 34 * k;
    for (final option in widget.options) {
      final points = _points(k, option);
      for (var i = 0; i < points.length; i++) {
        // 말과 도착 칸은 넉넉하게, 지나는 길은 가깝게 눌렀을 때만 고릅니다.
        final edge = i == 0 || i == points.length - 1;
        final d = (points[i] - at).distance * (edge ? 1 : 1.6);
        if (d < near) {
          near = d;
          best = option;
        }
      }
    }
    if (best != null) widget.onPick(best);
  }
}

class _MiniPainter extends CustomPainter {
  const _MiniPainter(this.options, this.look);
  final List<YutMoveOption> options;
  final YutLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / _MiniBoardState._design;
    Offset at(int node) => _MiniBoardState._place(k, node);
    final road = Paint()
      ..color = look.boardLine
      ..strokeWidth = 8 * k
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in const [
      (0, 5),
      (5, 10),
      (10, 15),
      (15, 0),
      (5, 15),
      (10, 0),
    ]) {
      canvas.drawLine(at(a), at(b), road);
    }
    for (var n = 0; n < 29; n++) {
      final fate = look == YutLook.pond
          ? YutFate.values.where((fate) => fate.node == n).firstOrNull
          : null;
      canvas.drawCircle(
        at(n),
        (fate != null
                ? 19
                : YardMap.big.contains(n)
                ? 14
                : 8) *
            k,
        Paint()
          ..color = n == 0
              ? HanokColors.ink
              : switch (fate) {
                  YutFate.heaven => HanokColors.blue,
                  YutFate.hell => HanokColors.red,
                  null => look.boardDot,
                },
      );
      if (fate != null) {
        YutBoardLabels.paint(
          canvas,
          at(n),
          fate == YutFate.heaven ? YutCopy.heaven : YutCopy.hell,
          Colors.white,
          14 * k,
          32 * k,
        );
      }
    }
    for (final (i, option) in options.indexed) {
      final points = _MiniBoardState._points(k, option);
      final path = Path()..addPolygon(points, false);
      final crowded = _isCrowded(options);
      final width = crowded
          ? 5.0
          : i.isOdd
          ? 10.0
          : 14.0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawPath(
          path,
          paint
            ..color = HanokColors.paper
            ..strokeWidth = (width + 4) * k,
        )
        ..drawPath(
          path,
          paint
            ..color = HanokChoice.of(i).fill
            ..strokeWidth = width * k,
        );
      if (crowded) continue;
      for (final p in points.skip(1).take(math.max(0, points.length - 2))) {
        canvas.drawCircle(p, 4.5 * k, Paint()..color = Colors.white);
      }
    }
    final text = TextPainter(
      text: TextSpan(text: YutCopy.start, style: HanokText.body(14 * k)),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, at(0) + Offset(-text.width / 2, 26 * k));
  }

  @override
  bool shouldRepaint(_MiniPainter old) =>
      old.options != options || old.look != look;
}

class _WatchTablet extends StatelessWidget {
  const _WatchTablet();

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 150,
            height: 106,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: YutLookScope.of(context).back,
              borderRadius: HanokShape.option,
              border: Border.all(color: HanokColors.ink, width: 6),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HanokStickIcon(flat: false, width: 14, outline: true),
                SizedBox(width: 9),
                HanokStickIcon(flat: true, width: 14, outline: true),
                SizedBox(width: 9),
                HanokStickIcon(flat: false, width: 14, outline: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
          MosiText(
            HanokCopy.watchTablet,
            textAlign: TextAlign.center,
            style: HanokText.body(32),
          ),
        ],
      ),
    ),
  );
}

/// 다른 사람이 던지거나 말을 고르는 동안입니다.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.game});
  final YutGameView game;

  @override
  Widget build(BuildContext context) {
    final turn = game.player(game.turnUid);
    final name = turn?.nickname ?? '';
    return _FaceNote(
      player: turn,
      text: game.moving ? HanokCopy.moving(name) : HanokCopy.throwing(name),
      children: [
        if (game.pool.isNotEmpty) ...[
          const SizedBox(height: 18),
          _Pool(pool: game.pool),
        ],
      ],
    );
  }
}

/// 지금 움직이는 사람의 큰 얼굴과 한마디입니다.
class _FaceNote extends StatelessWidget {
  const _FaceNote({
    required this.player,
    required this.text,
    this.children = const [],
  });
  final YutPlayerView? player;
  final String text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => _Centered(
    children: [
      ShowPhoneFace(
        characterId: player?.characterId,
        size: 200,
        ring: HanokTeam.color(player?.team),
        ringWidth: 8,
      ),
      const SizedBox(height: 22),
      MosiBalancedText(
        text,
        textAlign: TextAlign.center,
        style: HanokText.body(30),
      ),
      ...children,
    ],
  );
}

/// 내 말은 모두 들어왔고 나머지 사람의 경기를 지켜보는 동안입니다.
class _Ranked extends StatelessWidget {
  const _Ranked({required this.rank, required this.me});
  final int rank;
  final YutPlayerView me;

  @override
  Widget build(BuildContext context) => _Outcome(
    players: [me],
    title: HanokCopy.finishedAt(rank),
    body: HanokCopy.watchOthers,
  );
}

class _PhoneResult extends StatelessWidget {
  const _PhoneResult({required this.game, required this.me});
  final YutGameView game;
  final YutPlayerView? me;

  @override
  Widget build(BuildContext context) {
    final me = this.me;
    final natural = game.finishReason == 'winner';
    if (!natural || me == null) {
      return _Outcome(
        players: [?me],
        title: HanokCopy.gameOver,
        body: HanokCopy.waitTablet,
      );
    }
    if (game.strategy) {
      final won = me.team == game.winningTeam;
      return _Outcome(
        players: game.teamPlayers(me.team!),
        title: won ? HanokCopy.weWon : HanokCopy.weLost,
        body: GameFlowCopy.resultButtonsOnTablet,
      );
    }
    final rank = game.rankOf(me.uid);
    return _Outcome(
      players: [me],
      title: rank > 0 ? HanokCopy.finishedAt(rank) : HanokCopy.gameOver,
      body: GameFlowCopy.resultButtonsOnTablet,
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({
    required this.players,
    required this.title,
    required this.body,
  });
  final List<YutPlayerView> players;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => _Centered(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final player in players)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ShowPhoneFace(
                characterId: player.characterId,
                size: players.length > 1 ? 116 : 160,
                ring: HanokTeam.color(player.team),
              ),
            ),
        ],
      ),
      const SizedBox(height: 26),
      MosiBalancedText(
        title,
        textAlign: TextAlign.center,
        style: HanokText.brush(50, height: 1.22),
      ),
      const SizedBox(height: 14),
      MosiBalancedText(
        body,
        textAlign: TextAlign.center,
        style: HanokText.body(17, color: HanokColors.muted),
      ),
    ],
  );
}
