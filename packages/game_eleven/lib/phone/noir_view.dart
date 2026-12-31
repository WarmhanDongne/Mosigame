// [noir_view.dart] 는 ELEVEN 휴대폰 방 화면(v3)을 조립하는 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 위쪽 줄 + 코르크판 종이 + 내 캐릭터 + 손패 + 제출하기 버튼, 끝난 화면
//
// 어느 화면인지는 밖에서 정해 준 [ElevenPhoneScreen]만 믿는다. 화면이 바뀌어도 이 위젯은 그대로
// 남아 캐릭터가 이어서 움직인다. 재생은 ElevenRoomShow, 그리기는 room_painter.dart가 맡는다.

// ========================[ import ]==========================
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/animations/room_painter.dart';
import 'package:game_eleven/phone/animations/room_show.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/phone/widgets/cork_note.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/phone/widgets/turn_timer_chip.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';

// ============================================================

/// 844×390 방 한 장면. 작은 휴대폰에서는 통째로 줄고 남는 가장자리는 벽과 책상이 채운다.
class ElevenPhoneNoirView extends StatefulWidget {
  const ElevenPhoneNoirView({
    super.key,
    required this.game,
    required this.uid,
    required this.screen,
    required this.stage,
    required this.selected,
    required this.submitting,
    required this.onSelect,
    required this.onSubmit,
    required this.onExit,
    required this.onRules,
    this.show,
  });

  final ElevenGameState game;
  final String uid;
  final ElevenPhoneScreen screen;
  final ElevenPhoneStage stage;
  final int? selected;

  /// 제출 응답을 기다리는 중. 캐릭터는 기다리지 않고 먼저 민다.
  final bool submitting;

  /// 고른 타일. 고른 것을 다시 누르면 null.
  final ValueChanged<int?> onSelect;
  final VoidCallback onSubmit;
  final VoidCallback onExit;
  final VoidCallback onRules;

  /// 시험·Preview에서 장면을 직접 흘릴 때 넣습니다. 넣으면 스스로 재생하지 않습니다.
  final ElevenRoomShow? show;

  @override
  State<ElevenPhoneNoirView> createState() => _ElevenPhoneNoirViewState();
}

class _ElevenPhoneNoirViewState extends State<ElevenPhoneNoirView>
    with SingleTickerProviderStateMixin {
  late final ElevenRoomShow _own = ElevenRoomShow();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool _still = false;
  bool _started = false;

  ElevenHandOrder _order = const ElevenHandOrder();

  /// 방금 민 타일. 서버의 내 손패가 갱신되기 전에도 빈자리로 보이게 한다.
  int? _sent;

  /// 남은 시간 10초 안쪽인지.
  bool _low = false;
  Timer? _lowTimer;

  /// 내 차례 알림(진동)을 아직 하지 않았는지. 캐릭터가 내려오기 시작할 때 한 번 알린다.
  bool _announce = false;

  ElevenRoomShow get _show => widget.show ?? _own;
  ElevenPublicSnapshot get _pub => widget.game.public;

  @override
  void initState() {
    super.initState();
    _show.changed.addListener(_onChanged);
    _armLow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final turnedStill = still && !_still;
    _still = still;
    if (!_started) {
      _started = true;
      _enter(null);
    } else if (turnedStill) {
      _show.finish();
    }
    _run();
  }

  @override
  void didUpdateWidget(ElevenPhoneNoirView old) {
    super.didUpdateWidget(old);
    if (old.show != widget.show) {
      (old.show ?? _own).changed.removeListener(_onChanged);
      _show.changed.addListener(_onChanged);
    }
    // 라운드가 바뀌거나 새 판이 시작되면(1라운드에서 다시 시작하면 번호가 같다) 민 기록을 지운다.
    if (old.game.public.round != _pub.round ||
        old.game.public.startedAt != _pub.startedAt) {
      _sent = null;
      _show.newTurn();
    }
    // 밀던 중 시간이 끝나 서버가 다른 타일을 냈으면 서버를 따른다.
    if (_sent != null) {
      _sent = widget.game.private.submissionFor(_pub.round)?.value ?? _sent;
    }
    _armLow();
    _enter(old);
    _run();
  }

  @override
  void dispose() {
    _lowTimer?.cancel();
    _ticker.dispose();
    _show.changed.removeListener(_onChanged);
    _own.dispose();
    super.dispose();
  }

  // ---- 장면 ----
  static bool _choosing(ElevenPhoneScreen screen) => switch (screen) {
    ElevenPhoneScreen.p02FirstChoosing ||
    ElevenPhoneScreen.p05SecondChoosing ||
    ElevenPhoneScreen.p07LastTile => true,
    _ => false,
  };

  static bool _ended(ElevenPhoneScreen screen) => switch (screen) {
    ElevenPhoneScreen.p08Winner ||
    ElevenPhoneScreen.p09Loser ||
    ElevenPhoneScreen.p10Draw => true,
    _ => false,
  };

  /// 화면이 바뀐 이유에 맞는 동작을 시작합니다. [old]가 null이면(처음 열림·재접속) 바로 보입니다.
  void _enter(ElevenPhoneNoirView? old) {
    final screen = widget.screen;
    final animate =
        !_still && old != null && old.screen != ElevenPhoneScreen.connecting;
    CharacterTopArt.instance.preload([_characterId], turn: true);
    if (_ended(screen)) {
      _show.startEnd(animate: animate);
      return;
    }
    _show.clearEnd();
    final auto = screen == ElevenPhoneScreen.p06AutoSubmitted;
    if (auto && old != null && old.screen != screen && !_show.pushing) {
      final value = widget.game.private.submissionFor(_pub.round)?.value;
      if (value != null) _push(value, auto: true);
    } else if (old != null &&
        old.submitting &&
        !widget.submitting &&
        _choosing(screen)) {
      // 서버가 받지 않았다. 캐릭터가 카드를 들고 돌아온다.
      _sent = null;
      _show.cancelPush(animate: animate);
    }
    _show.sync(
      here: _choosing(screen),
      arriveAfter: old == null ? 0 : _arriveAfter(old.game.public.phase),
      animate: animate,
    );
    if (!_choosing(screen)) {
      _announce = false;
    } else if (animate && !_choosing(old.screen)) {
      _announce = true;
      _tellTurn();
    }
  }

  void _tellTurn() {
    if (!_announce || _waiting) return;
    _announce = false;
    unawaited(HapticFeedback.lightImpact());
  }

  /// 캐릭터는 한 기기에만 있으므로 태블릿에서 걸어 나간 뒤에 내려옵니다. 그동안 타일은 고를 수
  /// 있지만 내는 것은 도착한 뒤입니다.
  double _arriveAfter(String before) => switch (before) {
    'drawPick' || 'drawReveal' => ElevenRoomMotion.arriveAfterDraw,
    'roundResult' => ElevenRoomMotion.arriveAfterRound,
    'firstSubmit'
        when _pub.currentRound.autoSubmitted.contains(_pub.firstUid) =>
      ElevenRoomMotion.arriveAfterAuto,
    'firstSubmit' => ElevenRoomMotion.arriveAfterPush,
    _ => 0,
  };

  void _push(int value, {bool auto = false}) {
    _sent = value;
    _show.startPush(
      ElevenRoomPush(value: value, from: _order.centerOf(value), auto: auto),
      animate: !_still,
    );
  }

  void _submit(int value) {
    // 다시 그려지기 전에 연달아 눌러도 한 번만 낸다.
    if (!_canSend || _sent != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _push(value));
    _run();
    widget.onSubmit();
  }

  void _onChanged() {
    if (!mounted) return;
    _tellTurn();
    // 화면을 그리는 도중에 바뀐 것은 이번 그리기에 이미 들어간다.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      return;
    }
    setState(() {});
  }

  /// 움직이는 것이 있을 때만 시간을 흘립니다.
  void _run() {
    if (widget.show != null) return;
    if (_still || !_show.moving) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _show.advance(step);
    if (!_show.moving) _ticker.stop();
  }

  // ---- 남은 시간 10초 ----
  void _armLow() {
    _lowTimer?.cancel();
    final deadline = widget.stage.canSubmit ? _pub.turnDeadlineAt : null;
    if (deadline == null) {
      _low = false;
      return;
    }
    final wait =
        ServerClock.remainingUntil(deadline) - ElevenV2RingMotion.warnFrom;
    _low = wait <= Duration.zero;
    if (!_low) {
      _lowTimer = Timer(wait, () {
        if (mounted) setState(() => _low = true);
      });
    }
  }

  // ---- 값 ----
  String get _characterId => _pub.players[widget.uid]?.characterId ?? '';

  String get _opponentUid =>
      _pub.players.keys.firstWhere((id) => id != widget.uid, orElse: () => '');

  /// 휴대폰이 태블릿보다 먼저 라운드 결과를 말하지 않도록, 결과가 공개되기 전까지는 이전 점수를
  /// 보여 줍니다.
  int _score(String uid) {
    final score = _pub.scores[uid] ?? 0;
    final last = _pub.lastRoundResult;
    final hidden = _pub.phase == 'roundResult' || _pub.isFinished;
    final justWon =
        hidden && last?.winnerUid == uid && last?.round == _pub.round;
    return justWon && score > 0 ? score - 1 : score;
  }

  bool get _busy => widget.submitting || _show.pushing;

  /// 캐릭터가 태블릿에서 나오는 중이라 아직 내 차례를 알리지 않는지. 태블릿도 이때는 시간을
  /// 보여 주지 않는다. 시간이 얼마 남지 않았으면(화면을 껐다 켠 때) 기다리지 않는다.
  bool get _waiting => _show.waiting && !_low;

  /// 지금 낼 수 있는지: 캐릭터가 휴대폰에 도착한 뒤.
  bool get _canSend =>
      widget.stage.canSubmit && !_busy && (!_show.arriving || _low);

  /// 지금 제출할 타일. 마지막 한 장은 고르지 않아도 됩니다.
  int? get _chosen {
    if (_sent != null) return null;
    final tiles = widget.game.private.tiles;
    if (widget.selected != null) return widget.selected;
    return widget.stage.canSubmit && tiles.length == 1 ? tiles.single : null;
  }

  (String, String) get _status {
    final round = _pub.round;
    String ask(String message) => _waiting
        ? ''
        : widget.submitting || _sent != null
        ? ElevenScreenCopy.submittingNow
        : _low
        ? ElevenScreenCopy.timeAlmostUp
        : message;
    return switch (widget.screen) {
      ElevenPhoneScreen.p01DrawWait ||
      ElevenPhoneScreen.g1DrawMyTurn ||
      ElevenPhoneScreen.g2DrawOtherFirst ||
      ElevenPhoneScreen.g3DrawPicked ||
      ElevenPhoneScreen.g4DrawResultFirst ||
      ElevenPhoneScreen.g5DrawResultSecond => (
        ElevenScreenCopy.tagFirstDraw,
        '',
      ),
      ElevenPhoneScreen.p02FirstChoosing => (
        ElevenScreenCopy.tagFirst(round),
        ask(ElevenScreenCopy.firstChoose),
      ),
      ElevenPhoneScreen.p05SecondChoosing => (
        ElevenScreenCopy.tagSecond(round),
        ask(ElevenScreenCopy.secondChoose),
      ),
      ElevenPhoneScreen.p07LastTile => (
        _pub.firstUid == widget.uid
            ? ElevenScreenCopy.tagFirst(round)
            : ElevenScreenCopy.tagSecond(round),
        ask(ElevenScreenCopy.lastTileStatus),
      ),
      ElevenPhoneScreen.p03SecondPreselect => (
        ElevenScreenCopy.tagSecond(round),
        '',
      ),
      ElevenPhoneScreen.p04FirstSubmitted => (
        ElevenScreenCopy.tagFirst(round),
        '',
      ),
      ElevenPhoneScreen.p06AutoSubmitted => (
        ElevenScreenCopy.tagTimeout(round),
        '',
      ),
      ElevenPhoneScreen.g6RoundResultWait => (
        ElevenScreenCopy.tagRoundResult(round),
        ElevenScreenCopy.resultChecking,
      ),
      ElevenPhoneScreen.g7EarlyEnd => (ElevenScreenCopy.tagEarlyEnd, ''),
      _ => ('', ''),
    };
  }

  /// 코르크판 종이에 쓸 말. 내가 고르는 동안과 미는 동안은 없습니다.
  String? get _note {
    if (_busy) return null;
    return switch (widget.screen) {
      ElevenPhoneScreen.p01DrawWait ||
      ElevenPhoneScreen.g1DrawMyTurn => ElevenScreenCopy.drawOnTablet,
      ElevenPhoneScreen.g2DrawOtherFirst => ElevenScreenCopy.drawOtherFirst,
      ElevenPhoneScreen.g3DrawPicked =>
        _pub.phase == 'drawReveal'
            ? ElevenScreenCopy.noteRevealing
            : ElevenScreenCopy.noteOtherDrawing,
      ElevenPhoneScreen.g4DrawResultFirst => ElevenScreenCopy.drawIAmFirst,
      ElevenPhoneScreen.g5DrawResultSecond => ElevenScreenCopy.drawOtherIsFirst,
      ElevenPhoneScreen.p03SecondPreselect =>
        ElevenScreenCopy.noteOtherChoosing,
      ElevenPhoneScreen.p04FirstSubmitted => ElevenScreenCopy.noteSubmitted,
      ElevenPhoneScreen.p06AutoSubmitted => ElevenScreenCopy.noteAutoSubmitted,
      ElevenPhoneScreen.g6RoundResultWait =>
        ElevenScreenCopy.checkResultOnTablet,
      ElevenPhoneScreen.g7EarlyEnd => ElevenScreenCopy.earlyEndTitle,
      _ => null,
    };
  }

  /// 위쪽 안내 칸이 빨간색인지: 지금 내가 할 일이 있거나 내 타일을 내는 동안.
  bool get _hot => switch (widget.screen) {
    ElevenPhoneScreen.g1DrawMyTurn => true,
    _ => (_choosing(widget.screen) && !_waiting) || _show.pushing,
  };

  // ---- 그리기 ----
  // 844×390 고정 시안을 통째로 줄이고 늘린다. 기기 글자 배율까지 곱하면 칸에서 잘린다.
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final ended = _ended(widget.screen);
        final note = ended ? null : _note;
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('eleven-room'),
                  painter: ElevenRoomPainter(ended: ended, memos: note == null),
                ),
              ),
              FittedBox(
                child: SizedBox.fromSize(
                  size: ElevenRoomLayout.size,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: ended
                        ? [_verdict()]
                        : _playing(note, _shift(constraints.biggest)),
                  ),
                ),
              ),
              if (ended && _show.endFooter)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _Footer(
                    scale: ElevenRoomFrame(constraints.biggest).scale,
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );

  /// 카메라 구멍(다이내믹 아일랜드)이 있는 높이의 버튼을 안쪽으로 옮길 만큼(왼쪽, 오른쪽)입니다.
  (double, double) _shift(Size size) {
    final safe = MediaQuery.paddingOf(context);
    final scale = ElevenRoomFrame(size).scale;
    final side = (size.width - ElevenRoomLayout.size.width * scale) / 2;
    double inset(double padding, double margin) =>
        math.max(0, (padding - side) / scale - margin);
    return (
      inset(safe.left, ElevenRoomLayout.sort.left),
      inset(
        safe.right,
        ElevenRoomLayout.size.width - ElevenRoomLayout.submit.right,
      ),
    );
  }

  List<Widget> _playing(String? note, (double, double) shift) {
    final screen = widget.screen;
    final chosen = _chosen;
    final canSort = switch (screen) {
      ElevenPhoneScreen.p02FirstChoosing ||
      ElevenPhoneScreen.p03SecondPreselect ||
      ElevenPhoneScreen.p04FirstSubmitted ||
      ElevenPhoneScreen.p05SecondChoosing ||
      ElevenPhoneScreen.p06AutoSubmitted ||
      ElevenPhoneScreen.p07LastTile ||
      ElevenPhoneScreen.g6RoundResultWait => true,
      _ => false,
    };
    return [
      if (note != null)
        ElevenCorkNote(
          key: ValueKey(note),
          message: note,
          tile: screen == ElevenPhoneScreen.p06AutoSubmitted
              ? widget.game.private.submissionFor(_pub.round)?.value
              : null,
        ),
      if (screen != ElevenPhoneScreen.connecting &&
          screen != ElevenPhoneScreen.closing)
        Positioned.fromRect(
          rect: ElevenRoomLayout.hand,
          child: ElevenTileRack(
            remaining: _remaining,
            selected: chosen,
            enabled: widget.stage.canSelect && !_busy && _sent == null,
            onSelect: widget.onSelect,
            order: _order,
            onReorder: canSort
                ? (order) => setState(() => _order = order)
                : null,
            playOrderOf: widget.game.private.playOrderOf,
          ),
        ),
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              key: const ValueKey('eleven-room-actor'),
              painter: ElevenRoomActorPainter(
                show: _show,
                characterId: _characterId,
                nervous: _low,
              ),
            ),
          ),
        ),
      ),
      _topBar(),
      if (canSort) _sortButton(shift.$1),
      if (_canSend && chosen != null) _submitButton(chosen, shift.$2),
    ];
  }

  /// 아직 낼 수 있는 타일. 손패가 오기 전(뽑기 중)에는 11장이 모두 보이고, 일찍 끝나면 모두 흐려집니다.
  List<int> get _remaining {
    if (widget.screen == ElevenPhoneScreen.g7EarlyEnd) return const [];
    final hand = widget.game.private;
    if (widget.stage == ElevenPhoneStage.drawWaiting && hand.tiles.isEmpty) {
      return ElevenHandOrder.byColor;
    }
    return [
      for (final tile in hand.tiles)
        if (tile != _sent) tile,
    ];
  }

  /// 상단 줄: [점수 칸] [안내 칸] [?] [나가기]. 끝난 화면에는 없습니다.
  Widget _topBar() {
    final (tag, message) = _status;
    return Positioned.fromRect(
      rect: ElevenRoomLayout.topBar,
      child: Row(
        children: [
          _scoreChip(),
          const SizedBox(width: ElevenRoomLayout.topBarGap),
          Expanded(
            child: ElevenPhoneStatusChip(
              tag: tag,
              message: message,
              hot: _hot,
              timer:
                  _choosing(widget.screen) &&
                      !_waiting &&
                      !_busy &&
                      _sent == null &&
                      _pub.turnDeadlineAt != null
                  ? ElevenPhoneTurnTimerChip(
                      turnDeadlineAt: _pub.turnDeadlineAt,
                      visible: true,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: ElevenRoomLayout.topBarGap),
          _button(
            key: const ValueKey('eleven-phone-rules'),
            label: ElevenScreenCopy.rules,
            onPressed: widget.onRules,
            child: Text(
              '?',
              style: ElevenNoirText.body(26, weight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: ElevenRoomLayout.topBarGap),
          _button(
            key: const ValueKey('eleven-phone-exit'),
            label: ElevenCopy.toLobby,
            onPressed: widget.onExit,
            child: const ElevenNoirIcon(ElevenNoirIconKind.exit),
          ),
        ],
      ),
    );
  }

  Widget _button({
    required Key key,
    required String label,
    required VoidCallback onPressed,
    required Widget child,
    Size size = ElevenRoomLayout.button,
    double radius = ElevenRoomLayout.buttonRadius,
    double depth = ElevenRoomLayout.buttonDepth,
    Color background = ElevenRoomColors.button,
  }) => MosiSurfaceButton(
    key: key,
    onPressed: onPressed,
    semanticLabel: label,
    background: background,
    borderColor: ElevenRoomColors.buttonLine,
    shadowColor: ElevenRoomColors.buttonLine,
    width: size.width,
    height: size.height,
    radius: radius,
    borderWidth: ElevenNoirBorder.regular,
    shadowDepth: depth,
    shadowStraightDown: true,
    child: Center(child: child),
  );

  /// 고른 타일을 내는 빨간 버튼. 글자에는 타일 이름을 넣지 않고 화면 읽기에만 알려 준다.
  Widget _submitButton(int value, double shift) {
    const rect = ElevenRoomLayout.submit;
    return Positioned(
      left: rect.left - shift,
      top: rect.top,
      child: _button(
        key: const ValueKey('eleven-phone-submit'),
        label: ElevenScreenCopy.submitSemantics(elevenTileLabel(value)),
        onPressed: () => _submit(value),
        size: rect.size,
        depth: ElevenRoomLayout.submitDepth,
        background: ElevenRoomColors.submit,
        child: Text(
          ElevenScreenCopy.submit,
          maxLines: 1,
          style: ElevenNoirText.submitButton(),
        ),
      ),
    );
  }

  Widget _sortButton(double shift) {
    final (name, icon) = switch (_order.sort) {
      ElevenHandSort.number => (
        ElevenScreenCopy.sortNumber,
        Text(
          '123',
          style: ElevenNoirText.number(19, letterSpacing: 1, height: 1),
        ),
      ),
      ElevenHandSort.color => (
        ElevenScreenCopy.sortColor,
        const CustomPaint(size: Size(30, 18), painter: _SortIcon(mine: false)),
      ),
      ElevenHandSort.mine => (
        ElevenScreenCopy.sortMine,
        const CustomPaint(size: Size(38, 18), painter: _SortIcon(mine: true)),
      ),
    };
    const rect = ElevenRoomLayout.sort;
    return Positioned(
      left: rect.left + shift,
      top: rect.top,
      child: _button(
        key: const ValueKey('eleven-phone-sort'),
        label: ElevenScreenCopy.sortSemantics(name),
        onPressed: () => setState(() => _order = _order.next()),
        size: rect.size,
        radius: ElevenRoomLayout.sortRadius,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 20, child: Center(child: icon)),
            const SizedBox(height: 2),
            Text(
              name,
              maxLines: 1,
              style: ElevenNoirText.body(
                13,
                weight: FontWeight.w900,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 점수 칸: [내 얼굴] [내 점수 : 상대 점수] [상대 얼굴].
  Widget _scoreChip() {
    final mine = _score(widget.uid);
    final theirs = _score(_opponentUid);
    return Semantics(
      key: const ValueKey('eleven-phone-score-chip'),
      container: true,
      label: ElevenScreenCopy.scoreLabel(mine, theirs),
      child: ExcludeSemantics(
        child: Container(
          height: ElevenRoomLayout.topBar.height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: ElevenRoomColors.bar,
            borderRadius: BorderRadius.circular(ElevenRoomLayout.barRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _avatar('eleven-phone-avatar-me', widget.uid, 0),
              const SizedBox(width: 8),
              _ScorePop(text: '$mine : $theirs', still: _still),
              const SizedBox(width: 8),
              _avatar('eleven-phone-avatar-opponent', _opponentUid, 1),
            ],
          ),
        ),
      ),
    );
  }

  /// 방에서 고른 캐릭터 얼굴. 캐릭터 값이 없을 때만 좌석 글자(A/B)를 씁니다.
  Widget _avatar(String key, String uid, int fallbackSeat) {
    final player = _pub.players[uid];
    final id = player?.characterId ?? '';
    const size = 42.0;
    return SizedBox.square(
      key: ValueKey(key),
      dimension: size,
      child: id.isEmpty
          ? Center(
              child: Text(
                (player?.seatIndex ?? fallbackSeat) == 0 ? 'A' : 'B',
                style: ElevenNoirText.avatar().copyWith(
                  color: ElevenRoomColors.barText,
                ),
              ),
            )
          : ClipOval(
              child: MosiFace(
                key: ValueKey('eleven-avatar-$id'),
                characterId: id,
                size: size,
              ),
            ),
    );
  }

  /// 끝난 화면의 수사 보드.
  Widget _verdict() {
    final mine = _pub.scores[widget.uid] ?? 0;
    final theirs = _pub.scores[_opponentUid] ?? 0;
    final (outcome, stamp, word) = switch (widget.screen) {
      ElevenPhoneScreen.p08Winner => (
        ElevenRoomOutcome.win,
        ElevenScreenCopy.pillWin,
        ElevenScreenCopy.caseWon,
      ),
      ElevenPhoneScreen.p09Loser => (
        ElevenRoomOutcome.lose,
        ElevenScreenCopy.pillLose,
        ElevenScreenCopy.caseLost,
      ),
      _ => (
        ElevenRoomOutcome.draw,
        ElevenScreenCopy.gameDraw,
        ElevenScreenCopy.caseShared,
      ),
    };
    return Positioned.fill(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: _show.endRevealed
            ? ElevenScreenCopy.finalSemantics(stamp, mine, theirs)
            : ElevenScreenCopy.gameOver,
        child: RepaintBoundary(
          child: CustomPaint(
            key: const ValueKey('eleven-room-verdict'),
            painter: ElevenRoomVerdictPainter(
              show: _show,
              outcome: outcome,
              mine: mine,
              theirs: theirs,
              mineName: ElevenScreenCopy.me,
              theirName: ElevenScreenCopy.rival,
              stamp: stamp,
              word: word,
            ),
          ),
        ),
      ),
    );
  }
}

/// 점수가 바뀌면 한 번 톡 커집니다.
class _ScorePop extends StatelessWidget {
  const _ScorePop({required this.text, required this.still});

  final String text;
  final bool still;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(text),
    tween: Tween(begin: 0, end: 1),
    duration: still ? Duration.zero : ElevenRoomMotion.scorePop,
    builder: (context, t, child) =>
        Transform.scale(scale: 1 + .22 * ElevenEase.hump(t), child: child),
    child: Text(
      text,
      style: ElevenNoirText.body(
        22,
        weight: FontWeight.w700,
        color: ElevenRoomColors.barText,
      ),
    ),
  );
}

/// 정렬 버튼 그림: 흑·백 두 칸, 또는 좌우로 옮기는 타일.
class _SortIcon extends CustomPainter {
  const _SortIcon({required this.mine});

  final bool mine;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = mine ? 2.2 : 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ElevenRoomColors.whiteText;
    RRect box(double left, double top, double width, double height) =>
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width, height),
          const Radius.circular(3.2),
        );
    if (mine) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(8, 5)
            ..lineTo(4, 9)
            ..lineTo(8, 13)
            ..moveTo(30, 5)
            ..lineTo(34, 9)
            ..lineTo(30, 13),
          line,
        )
        ..drawRRect(box(13.5, 1.5, 11, 15), line);
      return;
    }
    canvas
      ..drawRRect(
        box(.8, .8, 12, 16.4),
        Paint()..color = ElevenRoomColors.whiteText,
      )
      ..drawRRect(
        box(17.2, .8, 12, 16.4),
        Paint()..color = ElevenRoomColors.white,
      )
      ..drawRRect(box(17.2, .8, 12, 16.4), line);
  }

  @override
  bool shouldRepaint(_SortIcon old) => old.mine != mine;
}

/// 끝난 화면 아래 띠: “태블릿에서 선택을 기다리는 중 …”. 누를 수 있는 것이 아니다.
class _Footer extends StatefulWidget {
  const _Footer({required this.scale});

  final double scale;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> with SingleTickerProviderStateMixin {
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: ElevenRoomMotion.footerDots,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _dots.stop();
    } else if (!_dots.isAnimating) {
      unawaited(_dots.repeat());
    }
  }

  @override
  void dispose() {
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scale;
    return Container(
      key: const ValueKey('eleven-phone-waiting'),
      width: double.infinity,
      height: ElevenRoomLayout.footerHeight * scale,
      decoration: const BoxDecoration(
        color: ElevenRoomColors.footer,
        border: Border(
          top: BorderSide(color: ElevenRoomColors.footerLine, width: 2),
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ElevenScreenCopy.waitingForTablet,
            style: ElevenNoirText.body(
              20 * scale,
              weight: FontWeight.w700,
              color: ElevenRoomColors.barText,
            ),
          ),
          SizedBox(width: 10 * scale),
          CustomPaint(size: Size(28, 14) * scale, painter: _DotsPainter(_dots)),
        ],
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.motion) : super(repaint: motion);

  final Animation<double> motion;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final k = (motion.value - i / 6) % 1;
      canvas.drawCircle(
        Offset(size.width * (.1 + i * .36), size.height * .72),
        size.width * .09,
        Paint()
          ..color = ElevenRoomColors.barText.withValues(
            alpha: .25 + .75 * ElevenEase.hump(ElevenEase.seg(k, 0, .7)),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => false;
}

/// 상단 안내 칸. 할 일이 있을 때만 [hot](빨강)이다.
/// 안내가 있으면 꼬리표를 작게, 없으면 꼬리표만 크게 쓴다.
class ElevenPhoneStatusChip extends StatelessWidget {
  const ElevenPhoneStatusChip({
    super.key,
    required this.tag,
    required this.message,
    this.hot = false,
    this.timer,
  });

  final String tag;
  final String message;
  final bool hot;

  /// 오른쪽 남은 시간. 없으면 문구가 그 자리까지 쓴다.
  final Widget? timer;

  @override
  Widget build(BuildContext context) {
    final color = hot ? ElevenRoomColors.white : ElevenRoomColors.barText;
    return Container(
      height: ElevenRoomLayout.topBar.height,
      decoration: BoxDecoration(
        color: hot ? ElevenRoomColors.barHot : ElevenRoomColors.bar,
        borderRadius: BorderRadius.circular(ElevenRoomLayout.barRadius),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Text(
            tag,
            style: ElevenNoirText.body(
              message.isEmpty ? 22 : 17,
              weight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: message.isEmpty
                ? const SizedBox.shrink()
                : ElevenPhoneStatusText(message: message, color: color),
          ),
          if (timer case final timer?) ...[const SizedBox(width: 10), timer],
        ],
      ),
    );
  }
}

/// 상태 문구 맞춤 규칙:
/// 1. 17에서 [ElevenNoirSpacing.statusMinFontSize]까지 줄이며 한 줄에 맞춘다.
/// 2. 최소 크기에서도 넘치면 2줄을 허용하고, 2줄이 칩 안에 들어가는 가장 큰 크기를
///    고른다(하한 [ElevenNoirSpacing.statusTwoLineMinFontSize]).
/// 말줄임(…)은 쓰지 않는다.
class ElevenPhoneStatusText extends StatelessWidget {
  const ElevenPhoneStatusText({
    super.key,
    required this.message,
    this.color = ElevenRoomColors.barText,
  });

  static const textKey = ValueKey('eleven-phone-status-message');

  final String message;
  final Color color;

  /// 크기·줄 수에 맞춘 문구 글자 모양(2줄은 줄 간격을 조금 좁힌다).
  static TextStyle style(
    double size,
    int lines, {
    Color color = ElevenRoomColors.barText,
  }) => ElevenNoirText.topBar(
    color: color,
  ).copyWith(fontSize: size, height: lines > 1 ? 1.15 : null);

  /// 주어진 칸에서 쓸 (글자 크기, 줄 수). 테스트도 이 계산을 그대로 쓴다.
  static (double, int) fit(
    String message,
    BoxConstraints constraints, {
    TextScaler textScaler = TextScaler.noScaling,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    final maxWidth = constraints.maxWidth;
    final maxHeight = constraints.maxHeight;
    bool fits(double size, int lines) {
      final painter = TextPainter(
        text: TextSpan(text: message, style: style(size, lines)),
        maxLines: lines,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(maxWidth: maxWidth);
      final ok =
          !painter.didExceedMaxLines &&
          painter.width <= maxWidth + .01 &&
          painter.height <= maxHeight + .01;
      painter.dispose();
      return ok;
    }

    const step = ElevenNoirSpacing.statusFontStep;
    for (
      var size = ElevenNoirSpacing.statusFontSize;
      size >= ElevenNoirSpacing.statusMinFontSize;
      size -= step
    ) {
      if (fits(size, 1)) return (size, 1);
    }
    for (
      var size = ElevenNoirSpacing.statusMinFontSize;
      size >= ElevenNoirSpacing.statusTwoLineMinFontSize;
      size -= step
    ) {
      if (fits(size, 2)) return (size, 2);
    }
    return (ElevenNoirSpacing.statusTwoLineMinFontSize, 2);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final (size, lines) = fit(
        message,
        constraints,
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      );
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          message,
          key: textKey,
          maxLines: lines,
          softWrap: lines > 1,
          style: style(size, lines, color: color),
        ),
      );
    },
  );
}
