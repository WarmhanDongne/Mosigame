import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/src/v2_copy.dart';
import 'package:game_eleven/tablet/widgets/draw_grid.dart';

/// 판정 직후에는 이번 기록을 작은 전적칸으로 확정하지 않습니다.
List<ElevenHistoryEntry> visibleElevenTabletHistory(ElevenGameState game) => [
  for (final entry in game.history)
    if (game.public.phase != 'roundResult' || entry.round != game.public.round)
      entry,
];

/// Page 1의 마주 앉는 태블릿 판. 서버가 공개한 색과 뽑기 숫자만 그립니다.
class ElevenTabletBoardView extends StatelessWidget {
  const ElevenTabletBoardView({
    super.key,
    required this.game,
    required this.screen,
    required this.onPick,
    required this.onRules,
    required this.onSettings,
    required this.onRestart,
    required this.onHome,
    this.animate = true,
    this.drawRevealed = true,
    this.resultEmphasized = true,
    this.resultWordVisible = true,
    this.resultOverlayOpacity = 1,
    this.resultCycle = 0,
    this.displayRound,
    this.showCream = true,
    this.showRing = true,
    this.drawTransitionStep = -1,
    this.drawTransition,
    this.transitionFlyProgress,
    this.transitionFlattenProgress,
    this.flyingCount = elevenDrawSlotCount,
    this.boardOpen = true,
    this.drawFirstScale,
    this.resultWordScale,
  });

  final ElevenGameState game;
  final ElevenTabletScreen screen;
  final ValueChanged<int> onPick;
  final VoidCallback onRules;
  final VoidCallback onSettings;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool animate;
  final bool drawRevealed;
  final bool resultEmphasized;
  final bool resultWordVisible;
  final double resultOverlayOpacity;
  final int resultCycle;
  final int? displayRound;
  final bool showCream;
  final bool showRing;
  final int drawTransitionStep;
  final ElevenDrawView? drawTransition;
  final double? transitionFlyProgress;
  final double? transitionFlattenProgress;
  final int flyingCount;
  final bool boardOpen;
  final double? drawFirstScale;
  final double? resultWordScale;

  bool get _isDraw => const {
    ElevenTabletScreen.t01DrawStart,
    ElevenTabletScreen.t02DrawSecondPick,
    ElevenTabletScreen.t02DrawBothPicked,
    ElevenTabletScreen.t03DrawReveal,
    ElevenTabletScreen.t03DrawFirst,
  }.contains(screen);

  bool get _isFinal => const {
    ElevenTabletScreen.t13Final,
    ElevenTabletScreen.t13Draw,
  }.contains(screen);

  bool get _isResult => const {
    ElevenTabletScreen.t07RoundWin,
    ElevenTabletScreen.t08RoundTie,
    ElevenTabletScreen.t10EarlyEnd,
    ElevenTabletScreen.t11AllRounds,
  }.contains(screen);

  String? _uid(int seat) {
    for (final player in game.public.seatedPlayers) {
      if (player.seatIndex == seat) return player.uid;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final motion =
        animate && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 1194,
        height: 834,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (_isDraw)
              ..._drawSurface(motion)
            else if (_isFinal)
              ..._finalSurface()
            else
              ..._gameSurface(motion),
            if (drawTransitionStep >= 0) ..._drawToGameSurface(motion),
            if (screen == ElevenTabletScreen.closing)
              Center(
                child: Text(
                  ElevenTabletV2Copy.gameEnd,
                  style: ElevenNoirText.toast(),
                ),
              ),
            Positioned(
              top: 20,
              right: 20,
              child: Row(
                children: [
                  _menuButton(true, ElevenScreenCopy.menuRules, onRules),
                  const SizedBox(width: 8),
                  _menuButton(false, ElevenScreenCopy.menuSettings, onSettings),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _drawToGameSurface(bool motion) {
    final step = drawTransitionStep;
    final fly = step < 2 ? 0.0 : transitionFlyProgress ?? 1.0;
    return [
      if (step < 2)
        const Positioned.fill(
          child: ColoredBox(color: ElevenV2Colors.turnCream),
        ),
      for (var slot = 0; slot < elevenDrawSlotCount; slot++)
        AnimatedPositioned(
          key: ValueKey('eleven-flying-card-$slot'),
          duration: motion && step >= 2
              ? ElevenV2DrawToGameMotion.flyEnd -
                    ElevenV2DrawToGameMotion.flyAt -
                    ElevenV2DrawToGameMotion.flyStagger *
                        (elevenDrawSlotCount - 1)
              : Duration.zero,
          curve: ElevenV2Curves.fly,
          left:
              _deckLeft(slot) +
              (_columnLeft(slot + 1) - _deckLeft(slot)) *
                  (slot < flyingCount ? fly : 0),
          top:
              _deckTop(slot) +
              (365 - _deckTop(slot)) * (slot < flyingCount ? fly : 0),
          width: 94 - 16 * (slot < flyingCount ? fly : 0),
          height: 126 - 22 * (slot < flyingCount ? fly : 0),
          child: AnimatedOpacity(
            opacity: step >= 3 ? 1 - (transitionFlattenProgress ?? 1.0) : 1,
            duration: motion && step >= 3
                ? ElevenV2DrawToGameMotion.flattenEnd -
                      ElevenV2DrawToGameMotion.flyEnd
                : Duration.zero,
            child: const FittedBox(
              fit: BoxFit.fill,
              child: ElevenNoirTile(
                face: ElevenTileFace.back,
                spec: ElevenTileSpec.tabletDrawSlot,
              ),
            ),
          ),
        ),
      if (step < 2 && drawTransition != null)
        for (final seat in [1, 0])
          if (_uid(seat) != null)
            Positioned(
              left: 522,
              top: seat == 1 ? 27 : 606,
              width: 150,
              height: 201,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: step == 0 ? 1 : 0.01),
                duration: motion
                    ? ElevenV2DrawToGameMotion.foldEnd -
                          ElevenV2DrawToGameMotion.foldAt
                    : Duration.zero,
                builder: (context, scale, child) =>
                    Transform.scale(scaleX: scale, child: child),
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: ElevenNoirTile(
                    face: step == 0
                        ? ElevenTileFace.ofValue(
                            drawTransition!.revealed[_uid(seat)] ?? 0,
                          )
                        : ElevenTileFace.back,
                    spec: ElevenTileSpec.tabletDrawSlot,
                    value: step == 0
                        ? drawTransition!.revealed[_uid(seat)]
                        : null,
                  ),
                ),
              ),
            ),
    ];
  }

  double _deckLeft(int slot) =>
      (slot < 6 ? 267 + slot * 132 : 333 + (slot - 6) * 132) - 47.0;

  double _deckTop(int slot) => (slot < 6 ? 341 : 493) - 63.0;

  List<Widget> _drawSurface(bool motion) {
    final draw = game.public.draw;
    final a = _uid(0);
    final b = _uid(1);
    final picker = draw?.nextPickerUid;
    final revealed =
        drawRevealed &&
        (screen == ElevenTabletScreen.t03DrawReveal ||
            screen == ElevenTabletScreen.t03DrawFirst);
    final creamA = revealed || picker == a;
    final creamB = revealed || picker == b;
    return [
      const Positioned.fill(child: ColoredBox(color: ElevenV2Colors.turnInk)),
      AnimatedPositioned(
        duration: motion ? ElevenV2DrawMotion.bandInNext : Duration.zero,
        curve: ElevenV2Curves.linear,
        left: 0,
        right: 0,
        top: creamB ? 0 : -584,
        height: 584,
        child: const ColoredBox(color: ElevenV2Colors.turnCream),
      ),
      AnimatedPositioned(
        duration: motion ? ElevenV2DrawMotion.bandIn : Duration.zero,
        curve: ElevenV2Curves.linear,
        left: 0,
        right: 0,
        top: creamA ? 250 : 834,
        height: 584,
        child: const ColoredBox(color: ElevenV2Colors.turnCream),
      ),
      if (draw != null)
        ElevenDrawGrid(
          draw: draw,
          enabled: !revealed,
          onPick: onPick,
          animate: motion,
        ),
      if (a != null)
        _drawPlayerSlot(a, 0, draw?.picks.containsKey(a) ?? false, revealed),
      if (b != null)
        _drawPlayerSlot(b, 1, draw?.picks.containsKey(b) ?? false, revealed),
      if (screen == ElevenTabletScreen.t03DrawFirst && draw?.winnerUid != null)
        ..._drawFirstOverlay(draw!.winnerUid!, motion),
    ];
  }

  Widget _drawPlayerSlot(String uid, int seat, bool picked, bool revealed) {
    final value = revealed ? game.public.draw?.revealed[uid] : null;
    final turn = game.public.draw?.nextPickerUid == uid;
    final face = value == null
        ? picked
              ? ElevenTileFace.back
              : ElevenTileFace.empty
        : ElevenTileFace.ofValue(value);
    return Positioned(
      left: 522,
      top: seat == 0 ? 606 : 27,
      child: RotatedBox(
        quarterTurns: seat == 0 ? 0 : 2,
        child: Column(
          children: [
            SizedBox(
              width: 150,
              height: 201,
              child: FittedBox(
                fit: BoxFit.fill,
                child: ElevenNoirTile(
                  face: face,
                  spec: ElevenTileSpec.tabletDrawSlot,
                  value: value,
                  state: revealed && game.public.draw?.winnerUid == uid
                      ? ElevenTileState.win
                      : turn
                      ? ElevenTileState.picked
                      : ElevenTileState.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _drawFirstOverlay(String winnerUid, bool motion) => [
    const Positioned.fill(child: ColoredBox(color: ElevenV2Colors.dim)),
    Positioned(
      top: _uid(1) == winnerUid ? 105 : 559,
      left: 0,
      width: 1194,
      child: RotatedBox(
        quarterTurns: _uid(1) == winnerUid ? 2 : 0,
        child: Center(
          child: _V2Pop(
            duration: ElevenV2DrawMotion.firstPop,
            from: ElevenV2ResultMotion.popFrom,
            peak: ElevenV2ResultMotion.popPeak,
            animate: motion,
            fixedScale: drawFirstScale,
            child: Text(
              ElevenTabletV2Copy.first,
              style: ElevenNoirText.body(
                132,
                weight: FontWeight.w900,
                color: ElevenV2Colors.win,
              ),
            ),
          ),
        ),
      ),
    ),
  ];

  List<Widget> _gameSurface(bool motion) {
    final pub = game.public;
    final a = _uid(0);
    final b = _uid(1);
    final turnA = showCream && pub.turnUid == a;
    final turnB = showCream && pub.turnUid == b;
    final result = _isResult;
    return [
      const Positioned.fill(child: ColoredBox(color: ElevenV2Colors.turnInk)),
      AnimatedPositioned(
        key: const ValueKey('eleven-turn-cream-top'),
        duration: motion ? ElevenV2TurnMotion.duration : Duration.zero,
        curve: ElevenV2Curves.linear,
        top: turnB ? 0 : -417,
        left: 0,
        right: 0,
        height: 417,
        child: const ColoredBox(color: ElevenV2Colors.turnCream),
      ),
      AnimatedPositioned(
        key: const ValueKey('eleven-turn-cream-bottom'),
        duration: motion ? ElevenV2TurnMotion.duration : Duration.zero,
        curve: ElevenV2Curves.linear,
        top: turnA ? 417 : 834,
        left: 0,
        right: 0,
        height: 417,
        child: const ColoredBox(color: ElevenV2Colors.turnCream),
      ),
      Positioned(
        top: 415,
        left: 0,
        width: 1194,
        child: Container(height: 4, color: ElevenNoirColors.ink),
      ),
      for (var round = 1; round <= elevenMaxRounds; round++)
        _roundColumn(round, motion),
      if (drawTransitionStep < 0 && a != null) _remaining(b, 0, turnA),
      if (drawTransitionStep < 0 && b != null) _remaining(a, 1, turnB),
      if (showRing &&
          pub.turnUid != null &&
          pub.turnDeadlineAt != null &&
          !result)
        _ring(pub.turnUid == a ? 0 : 1, pub.turnDeadlineAt!, motion),
      if (result && resultEmphasized) ..._resultOverlay(motion),
    ];
  }

  double _columnLeft(int round) {
    final current = (displayRound ?? game.public.round).clamp(
      1,
      elevenMaxRounds,
    );
    var left = 69.0;
    for (var r = 1; r < round; r++) {
      left += (r == current ? 156 : 78) + 12;
    }
    return left;
  }

  Widget _roundColumn(int round, bool motion) {
    final pub = game.public;
    final current = (displayRound ?? pub.round).clamp(1, elevenMaxRounds);
    final big = round == current;
    final entry = _historyFor(round);
    final a = _uid(0);
    final b = _uid(1);
    return AnimatedPositioned(
      key: ValueKey('eleven-history-$round'),
      duration: motion && screen == ElevenTabletScreen.t09RoundIntro
          ? ElevenV2NextRoundMotion.slotMove
          : Duration.zero,
      curve: ElevenV2Curves.open,
      left: _columnLeft(round),
      top: 0,
      width: big ? 156 : 78,
      height: 834,
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: drawTransitionStep < 0 ? 1 : 0,
          end: drawTransitionStep < 0 || boardOpen ? 1 : 0,
        ),
        duration: motion && drawTransitionStep >= 0
            ? ElevenV2DrawToGameMotion.openEnd - ElevenV2DrawToGameMotion.openAt
            : Duration.zero,
        curve: ElevenV2Curves.open,
        builder: (context, progress, child) =>
            Transform.scale(scaleY: progress, child: child),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _roundTile(round, b, 1, big, entry, motion),
            _roundTile(round, a, 0, big, entry, motion),
            if (!big && entry != null)
              for (final seat in [1, 0]) _historyResult(round, seat, entry),
          ],
        ),
      ),
    );
  }

  Widget _historyResult(int round, int seat, ElevenHistoryEntry entry) {
    final uid = _uid(seat);
    final won = entry.winnerUid == uid && !entry.isTie;
    final word = entry.isTie
        ? ElevenTabletV2Copy.draw
        : won
        ? ElevenTabletV2Copy.win
        : ElevenTabletV2Copy.lose;
    return Positioned(
      key: ValueKey('eleven-history-result-$round-$seat'),
      top: seat == 1 ? 142.5 : 691.5,
      left: -8,
      width: 94,
      child: RotatedBox(
        quarterTurns: seat == 1 ? 2 : 0,
        child: Center(
          child: Text(
            word,
            style: ElevenNoirText.number(
              22,
              color: entry.isTie
                  ? ElevenNoirColors.ink
                  : won
                  ? ElevenV2Colors.win
                  : ElevenV2Colors.mutedOnDim,
            ),
          ),
        ),
      ),
    );
  }

  Widget _firstBadge(bool big, int round, int seat) => Positioned(
    key: ValueKey('eleven-first-$round-$seat'),
    top: big ? -10 : -8,
    left: big ? -10 : -8,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ElevenV2Colors.ring,
        border: Border.all(color: ElevenNoirColors.ink, width: 2),
        borderRadius: BorderRadius.circular(big ? 7 : 6),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: big ? 5 : 4),
        child: Text(
          ElevenTabletV2Copy.firstBadge,
          style: ElevenNoirText.firstBadge(inHistoryRow: !big),
        ),
      ),
    ),
  );

  ElevenHistoryEntry? _historyFor(int round) {
    for (final entry in visibleElevenTabletHistory(game)) {
      if (entry.round == round) return entry;
    }
    return null;
  }

  Widget _roundTile(
    int round,
    String? uid,
    int seat,
    bool big,
    ElevenHistoryEntry? entry,
    bool motion,
  ) {
    final pub = game.public;
    final currentColor = uid == pub.firstUid
        ? pub.currentRound.firstColor
        : uid == pub.secondUid
        ? pub.currentRound.secondColor
        : null;
    final color = big && round == pub.round ? currentColor : entry?.colors[uid];
    final face = color == null
        ? ElevenTileFace.empty
        : ElevenTileFace.of(color);
    final width = big ? 156.0 : 78.0;
    final height = big ? 208.0 : 104.0;
    final top = seat == 1
        ? big
              ? 189.0
              : 293.0
        : 437.0;
    final auto =
        big &&
        uid != null &&
        pub.currentRound.autoSubmitted.contains(uid) &&
        color != null;
    final firstUid = entry?.firstUid ?? (big ? pub.firstUid : null);
    final tile = color == null
        ? DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: big && pub.turnUid == uid
                    ? ElevenV2Colors.ring
                    : ElevenNoirColors.greyBeige,
                width: big ? 3 : 2,
              ),
              borderRadius: BorderRadius.circular(big ? 16 : 10),
            ),
            child: Center(
              child: Text(
                round.toString(),
                style: ElevenNoirText.number(
                  big ? 72 : 30,
                  color: big && pub.turnUid == uid
                      ? ElevenV2Colors.ring
                      : ElevenNoirColors.greyBeige,
                ),
              ),
            ),
          )
        : FittedBox(
            fit: BoxFit.fill,
            child: ElevenNoirTile(
              face: face,
              spec: ElevenTileSpec.tabletSlot,
              state: entry != null && entry.winnerUid == uid
                  ? ElevenTileState.win
                  : entry != null && !entry.isTie
                  ? ElevenTileState.lose
                  : ElevenTileState.normal,
            ),
          );
    final markedTile = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: tile),
        if (uid != null && uid == firstUid) _firstBadge(big, round, seat),
      ],
    );
    return Positioned(
      top: top,
      width: width,
      height: height,
      child: RotatedBox(
        quarterTurns: seat == 1 ? 2 : 0,
        child: auto && motion
            ? TweenAnimationBuilder<double>(
                key: ValueKey('eleven-auto-$round-$uid'),
                tween: Tween(begin: 0, end: 1),
                duration: ElevenV2AutoSubmitMotion.duration,
                curve: ElevenV2Curves.linear,
                builder: (context, progress, child) => Opacity(
                  opacity:
                      (progress *
                              ElevenV2AutoSubmitMotion.duration.inMilliseconds /
                              ElevenV2AutoSubmitMotion.fadeIn.inMilliseconds)
                          .clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(
                      0,
                      ElevenV2AutoSubmitMotion.offsetY * (1 - progress),
                    ),
                    child: child,
                  ),
                ),
                child: markedTile,
              )
            : markedTile,
      ),
    );
  }

  int _remainingColor(String? opponent, ElevenTileColor color) {
    if (opponent == null) return color == ElevenTileColor.black ? 6 : 5;
    final pub = game.public;
    var used = 0;
    for (final entry in game.history) {
      if (entry.round < pub.round && entry.colors[opponent] == color) used++;
    }
    final current = opponent == pub.firstUid
        ? pub.currentRound.firstColor
        : pub.currentRound.secondColor;
    if (current == color) used++;
    return ((color == ElevenTileColor.black ? 6 : 5) - used).clamp(0, 6);
  }

  Widget _remaining(String? opponent, int seat, bool cream) {
    final black = _remainingColor(opponent, ElevenTileColor.black);
    final white = _remainingColor(opponent, ElevenTileColor.white);
    return Positioned(
      top: seat == 1 ? 34 : 716,
      left: 330,
      width: 534,
      child: RotatedBox(
        quarterTurns: seat == 1 ? 2 : 0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              ElevenTabletV2Copy.remainingTiles,
              style: ElevenNoirText.body(
                26,
                weight: FontWeight.w700,
                color: cream ? ElevenNoirColors.ink : ElevenNoirColors.cream,
              ),
            ),
            const SizedBox(width: 18),
            _remainingChip(black, ElevenTileColor.black, cream, seat),
            const SizedBox(width: 16),
            _remainingChip(white, ElevenTileColor.white, cream, seat),
          ],
        ),
      ),
    );
  }

  Widget _remainingChip(
    int count,
    ElevenTileColor color,
    bool cream,
    int seat,
  ) => Row(
    key: ValueKey('eleven-rem-$seat-${color.name}'),
    children: [
      Container(
        width: 26,
        height: 34,
        decoration: BoxDecoration(
          color: color == ElevenTileColor.black
              ? ElevenNoirColors.blackTile
              : ElevenNoirColors.whiteTile,
          border: Border.all(
            color: cream ? ElevenNoirColors.ink : ElevenNoirColors.cream,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(5),
        ),
      ),
      const SizedBox(width: 5),
      Text(
        count.toString(),
        style: ElevenNoirText.number(
          46,
          color: cream ? ElevenNoirColors.ink : ElevenNoirColors.cream,
        ),
      ),
    ],
  );

  Widget _ring(int seat, int deadline, bool motion) {
    final left = _columnLeft(game.public.round.clamp(1, elevenMaxRounds));
    return Positioned(
      left: left - 10,
      top: seat == 1 ? 179 : 427,
      width: 184,
      height: 240,
      child: GameTurnCountdown(
        expiresAt: deadline,
        builder: (context, remaining) {
          final left = remaining ?? Duration.zero;
          final fraction =
              (left.inMilliseconds / ElevenV2RingMotion.lap.inMilliseconds)
                  .clamp(0.0, 1.0);
          if (fraction <= 0) return const SizedBox.shrink();
          return Semantics(
            label: ElevenTabletV2Copy.remainingSeconds(left.inSeconds),
            child: _RingPulse(
              fraction: fraction,
              warning: left <= ElevenV2RingMotion.warnFrom,
              animate: motion,
            ),
          );
        },
      ),
    );
  }

  List<Widget> _resultOverlay(bool motion) {
    final pub = game.public;
    final result = game.currentRoundResult;
    final winner =
        result?.winnerUid ??
        (game.lastHistory?.round == pub.round
            ? game.lastHistory?.winnerUid
            : null);
    final tie = screen == ElevenTabletScreen.t08RoundTie || winner == null;
    final end =
        screen == ElevenTabletScreen.t10EarlyEnd ||
        screen == ElevenTabletScreen.t11AllRounds;
    return [
      Positioned.fill(
        child: AnimatedOpacity(
          opacity: resultOverlayOpacity,
          duration: motion ? ElevenV2ResultMotion.out : Duration.zero,
          child: TweenAnimationBuilder<double>(
            key: ValueKey('eleven-result-cycle-$resultCycle'),
            tween: Tween(begin: 0, end: 1),
            duration: motion ? ElevenV2ResultMotion.dimIn : Duration.zero,
            builder: (context, opacity, child) =>
                Opacity(opacity: opacity, child: child),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: ElevenV2Colors.dim),
                ),
                if (resultWordVisible && _uid(1) != null)
                  _resultWord(
                    1,
                    tie
                        ? ElevenTabletV2Copy.draw
                        : winner == _uid(1)
                        ? ElevenTabletV2Copy.win
                        : ElevenTabletV2Copy.lose,
                    motion,
                  ),
                if (resultWordVisible && _uid(0) != null)
                  _resultWord(
                    0,
                    tie
                        ? ElevenTabletV2Copy.draw
                        : winner == _uid(0)
                        ? ElevenTabletV2Copy.win
                        : ElevenTabletV2Copy.lose,
                    motion,
                  ),
                if (end)
                  Positioned(
                    top: 397,
                    left: 0,
                    width: 1194,
                    child: Center(
                      child: Text(
                        screen == ElevenTabletScreen.t10EarlyEnd
                            ? ElevenTabletV2Copy.earlyEnd
                            : ElevenTabletV2Copy.gameEnd,
                        style: ElevenNoirText.body(
                          34,
                          weight: FontWeight.w900,
                          color: ElevenNoirColors.cream,
                        ),
                      ),
                    ),
                  ),
                // 결과 문구가 뜬 동안 두 제출 칸은 딤 위에 둡니다.
                for (final seat in [1, 0])
                  Positioned(
                    left: _columnLeft(pub.round.clamp(1, elevenMaxRounds)),
                    top: seat == 1 ? 189 : 437,
                    width: 156,
                    height: 208,
                    child: _resultCard(seat),
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _resultCard(int seat) {
    final uid = _uid(seat);
    final pub = game.public;
    final color = uid == pub.firstUid
        ? pub.currentRound.firstColor
        : pub.currentRound.secondColor;
    return FittedBox(
      fit: BoxFit.fill,
      child: ElevenNoirTile(
        face: color == null ? ElevenTileFace.empty : ElevenTileFace.of(color),
        spec: ElevenTileSpec.tabletSlot,
      ),
    );
  }

  Widget _resultWord(int seat, String word, bool motion) => Positioned(
    top: seat == 1 ? 74 : 632,
    left: 0,
    width: 1194,
    child: RotatedBox(
      quarterTurns: seat == 1 ? 2 : 0,
      child: Center(
        child: _V2Pop(
          duration: ElevenV2ResultMotion.wordIn,
          from: ElevenV2ResultMotion.popFrom,
          peak: ElevenV2ResultMotion.popPeak,
          animate: motion,
          fixedScale: resultWordScale,
          child: Text(
            word,
            style: ElevenNoirText.body(
              ElevenV2ResultMotion.wordSize,
              weight: FontWeight.w900,
              color: word == ElevenTabletV2Copy.win
                  ? ElevenV2Colors.win
                  : word == ElevenTabletV2Copy.lose
                  ? ElevenV2Colors.lose
                  : ElevenV2Colors.drawWord,
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _finalSurface() {
    final pub = game.public;
    return [
      const Positioned.fill(child: ColoredBox(color: ElevenV2Colors.turnInk)),
      Positioned(
        top: 416,
        left: 24,
        width: 1146,
        child: Container(height: 2, color: ElevenV2Colors.ringTrackOnInk),
      ),
      for (final seat in [1, 0])
        Positioned(
          top: seat == 1 ? 76 : 458,
          left: 0,
          width: 1194,
          height: 300,
          child: RotatedBox(
            quarterTurns: seat == 1 ? 2 : 0,
            child: _finalGroup(seat, pub.isDraw),
          ),
        ),
    ];
  }

  Widget _finalGroup(int seat, bool draw) {
    final pub = game.public;
    final uid = _uid(seat);
    final other = _uid(1 - seat);
    final won = !draw && uid == pub.winnerUid;
    final ownScore = pub.scores[uid] ?? 0;
    final otherScore = pub.scores[other] ?? 0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (won) const ElevenNoirCrown() else const SizedBox(height: 40),
        Text(
          draw
              ? ElevenTabletV2Copy.finalDraw
              : won
              ? ElevenScreenCopy.pillWin
              : ElevenScreenCopy.pillLose,
          style: ElevenNoirText.body(
            30,
            weight: FontWeight.w900,
            color: won ? ElevenV2Colors.win : ElevenNoirColors.cream,
          ),
        ),
        Text(
          ElevenTabletV2Copy.finalScore,
          style: ElevenNoirText.body(20, color: ElevenV2Colors.lose),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              ownScore.toString(),
              style: ElevenNoirText.number(84, color: ElevenNoirColors.cream),
            ),
            Text(
              ' : ',
              style: ElevenNoirText.number(
                64,
                color: ElevenV2Colors.mutedOnDim,
              ),
            ),
            Text(
              otherScore.toString(),
              style: ElevenNoirText.number(
                84,
                color: ElevenV2Colors.mutedOnDim,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _finalButton(
              ElevenScreenCopy.restart,
              onRestart,
              ElevenNoirColors.warnRed,
            ),
            const SizedBox(width: 16),
            _finalButton(ElevenScreenCopy.home, onHome, ElevenNoirColors.ink),
          ],
        ),
      ],
    );
  }

  Widget _finalButton(String label, VoidCallback action, Color color) =>
      SizedBox(
        width: 176,
        height: 56,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: color,
            foregroundColor: ElevenNoirColors.cream,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: ElevenNoirColors.ink, width: 3),
            ),
          ),
          onPressed: action,
          child: Text(label, style: ElevenNoirText.tabletButton()),
        ),
      );

  Widget _menuButton(bool rules, String label, VoidCallback action) => SizedBox(
    width: 72,
    height: 72,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ElevenNoirColors.cream,
        border: Border.all(color: ElevenNoirColors.ink, width: 3),
        borderRadius: BorderRadius.circular(18),
      ),
      child: IconButton(
        tooltip: label,
        onPressed: action,
        icon: ElevenNoirIcon.tablet(
          rules ? ElevenNoirIconKind.rules : ElevenNoirIconKind.settings,
        ),
      ),
    ),
  );
}

class _V2Pop extends StatefulWidget {
  const _V2Pop({
    required this.duration,
    required this.from,
    required this.peak,
    required this.animate,
    required this.child,
    this.fixedScale,
  });

  final Duration duration;
  final double from;
  final double peak;
  final bool animate;
  final double? fixedScale;
  final Widget child;

  @override
  State<_V2Pop> createState() => _V2PopState();
}

class _V2PopState extends State<_V2Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: widget.from, end: widget.peak),
        weight: 1,
      ),
      TweenSequenceItem(tween: Tween(begin: widget.peak, end: 1), weight: 1),
    ]).animate(_controller);
    if (widget.animate && widget.fixedScale == null) {
      _controller.forward();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(_V2Pop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate && oldWidget.animate) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.fixedScale != null
      ? Transform.scale(scale: widget.fixedScale!, child: widget.child)
      : AnimatedBuilder(
          animation: _scale,
          builder: (context, child) =>
              Transform.scale(scale: _scale.value, child: child),
          child: widget.child,
        );
}

class _RingPulse extends StatefulWidget {
  const _RingPulse({
    required this.fraction,
    required this.warning,
    required this.animate,
  });
  final double fraction;
  final bool warning;
  final bool animate;

  @override
  State<_RingPulse> createState() => _RingPulseState();
}

class _RingPulseState extends State<_RingPulse> {
  Timer? _timer;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(_RingPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.warning != widget.warning ||
        oldWidget.animate != widget.animate) {
      _timer?.cancel();
      _tick = 0;
      _arm();
    }
  }

  void _arm() {
    if (!widget.warning || !widget.animate) return;
    _timer = Timer.periodic(ElevenV2RingMotion.blinkFast, (_) {
      if (mounted) setState(() => _tick++);
      if (_tick >= 18) _timer?.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorProgress = widget.warning
        ? widget.animate
              ? (_tick *
                        ElevenV2RingMotion.blinkFast.inMilliseconds /
                        ElevenV2RingMotion.warnColorChange.inMilliseconds)
                    .clamp(0.0, 1.0)
              : 1.0
        : 0.0;
    final scale = !widget.warning || !widget.animate
        ? 1.0
        : _tick < 4
        ? ElevenV2RingMotion.warnScales[0] +
              (ElevenV2RingMotion.warnScales[1] -
                      ElevenV2RingMotion.warnScales[0]) *
                  (_tick / 4)
        : ElevenV2RingMotion.warnScales[1] +
              (ElevenV2RingMotion.warnScales[2] -
                      ElevenV2RingMotion.warnScales[1]) *
                  ((_tick - 4) / 4).clamp(0.0, 1.0);
    final visible = _tick < 12
        ? (_tick ~/ 2).isEven
        : _tick < 18
        ? (_tick - 12).isEven
        : true;
    return Transform.scale(
      scale: scale,
      child: CustomPaint(
        painter: _RingPainter(
          fraction: widget.fraction,
          colorProgress: colorProgress,
          visible: visible,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.fraction,
    required this.colorProgress,
    required this.visible,
  });
  final double fraction;
  final double colorProgress;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 3.0;
    const corner = 22.0;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final path = Path()
      ..moveTo(size.width / 2, inset)
      ..lineTo(right - corner, inset)
      ..arcToPoint(
        Offset(right, inset + corner),
        radius: const Radius.circular(corner),
      )
      ..lineTo(right, bottom - corner)
      ..arcToPoint(
        Offset(right - corner, bottom),
        radius: const Radius.circular(corner),
      )
      ..lineTo(inset + corner, bottom)
      ..arcToPoint(
        Offset(inset, bottom - corner),
        radius: const Radius.circular(corner),
      )
      ..lineTo(inset, inset + corner)
      ..arcToPoint(
        Offset(inset + corner, inset),
        radius: const Radius.circular(corner),
      )
      ..lineTo(size.width / 2, inset)
      ..close();
    final track = Paint()
      ..color = ElevenV2Colors.ringTrackOnCream
      ..style = PaintingStyle.stroke
      ..strokeWidth = ElevenV2RingMotion.strokeWidth;
    final progress = Paint()
      ..color = Color.lerp(
        ElevenV2Colors.ring,
        ElevenV2Colors.ringWarn,
        colorProgress,
      )!
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = colorProgress > 0
          ? ElevenV2RingMotion.warnStrokeFrom +
                (ElevenV2RingMotion.warnStrokeTo -
                        ElevenV2RingMotion.warnStrokeFrom) *
                    colorProgress
          : ElevenV2RingMotion.strokeWidth;
    final metric = path.computeMetrics().first;
    canvas.drawPath(path, track);
    if (visible) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * fraction),
        progress,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.colorProgress != colorProgress ||
      oldDelegate.visible != visible;
}
