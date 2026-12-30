import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_dashed_box.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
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
    this.resultClock,
    this.resultTimeline = ElevenResultTimeline.round,
    this.displayRound,
    this.showCream = true,
    this.showRing = true,
    this.drawTransitionStep = -1,
    this.drawTransition,
    this.transitionFlyProgress,
    this.transitionFlattenProgress,
    this.transitionReturned = true,
    this.flownSlots,
    this.flattenedSlots,
    this.introFade = false,
    this.boardOpen = true,
    this.drawFirstScale,
    this.drawFirstOut = false,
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

  /// 라운드 결과 '카드 모으기' 연출의 시계(0–1, [resultTimeline] 전체 길이 기준).
  /// null이면 연출 없이 최종 상태를 그린다(재접속·동작 줄이기·정지 화면).
  final Animation<double>? resultClock;
  final ElevenResultTimeline resultTimeline;
  final int? displayRound;
  final bool showCream;
  final bool showRing;
  final int drawTransitionStep;
  final ElevenDrawView? drawTransition;
  final double? transitionFlyProgress;
  final double? transitionFlattenProgress;

  /// 뽑힌 두 덱 자리에 카드 뒷면이 돌아왔는지(DrawToGameV2 `.c.ret`, 1.92초).
  /// false면 그 자리는 점선 빈칸으로 남는다.
  final bool transitionReturned;

  /// 날기 시작한 덱 자리. null이면 [drawTransitionStep] 2 이상에서 모두 출발한 것으로 본다.
  final Set<int>? flownSlots;

  /// 납작해지기 시작한 덱 자리. null이면 [drawTransitionStep] 3에서 모두.
  final Set<int>? flattenedSlots;

  /// 뽑기 → 본게임 전환 직후 남은 타일 표시·링이 0.24초 뒤 0.72초 동안 나타납니다
  /// (DrawToGameV2 `.rem,.ring` 54–60%).
  final bool introFade;
  final bool boardOpen;
  final double? drawFirstScale;

  /// T03-F4-D 언딤: '선공' 문구와 딤이 [ElevenV2DrawMotion.firstOut] 동안 사라진다.
  final bool drawFirstOut;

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
    // 1194×834 고정 시안을 FittedBox로 통째로 줄이고 늘린다. 기기 '텍스트 크기'
    // 배율까지 곱하면 글자 높이에 딱 맞춘 칸(예: 150px '선공')에서 아래가 잘린다.
    return MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bleed = _designBleed(constraints);
          return Stack(
            fit: StackFit.expand,
            children: [
              FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _designWidth,
                  height: _designHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_isDraw)
                        ..._drawSurface(
                          motion,
                          bleed,
                          mosiTheme: MosiColorTheme.of(context),
                        )
                      else if (_isFinal)
                        ..._finalSurface(
                          bleed,
                          mosiTheme: MosiColorTheme.of(context),
                        )
                      else
                        ..._gameSurface(
                          motion,
                          bleed,
                          mosiTheme: MosiColorTheme.of(context),
                        ),
                      if (drawTransitionStep >= 0)
                        ..._drawToGameSurface(
                          motion,
                          bleed,
                          mosiTheme: MosiColorTheme.of(context),
                        ),
                      if (screen == ElevenTabletScreen.closing)
                        Center(
                          child: Text(
                            ElevenScreenCopy.toastGameOver,
                            style: ElevenNoirText.toast(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              _screenMenu(
                _designScale(constraints),
                mosiTheme: MosiColorTheme.of(context),
              ),
            ],
          );
        },
      ),
    );
  }

  static const double _designWidth = 1194;
  static const double _designHeight = 834;

  /// 고정 시안이 화면에 맞춰 줄거나 늘어난 배율입니다. 버튼 크기를 판과 같게 맞춥니다.
  static double _designScale(BoxConstraints constraints) {
    final scale = math.min(
      constraints.maxWidth / _designWidth,
      constraints.maxHeight / _designHeight,
    );
    return scale.isFinite && scale > 0 ? scale : 1;
  }

  /// 화면 비율이 1194:834와 달라 시안 둘레에 생기는 여백(시안 좌표 단위, 한쪽 기준).
  /// 배경 레이어는 이만큼 시안 밖으로 늘려 화면 끝까지 칠합니다.
  static EdgeInsets _designBleed(BoxConstraints constraints) {
    final scale = _designScale(constraints);
    double side(double screen, double design) {
      final extra = (screen / scale - design) / 2;
      return extra.isFinite && extra > 0 ? extra : 0;
    }

    final x = side(constraints.maxWidth, _designWidth);
    final y = side(constraints.maxHeight, _designHeight);
    return EdgeInsets.symmetric(horizontal: x, vertical: y);
  }

  /// 시안 전체를 덮는 배경을 [bleed]만큼 바깥으로 늘려 화면 끝까지 채웁니다.
  static Widget _bleedFill(EdgeInsets bleed, Widget child, {Key? key}) =>
      Positioned(
        key: key,
        left: -bleed.left,
        top: -bleed.top,
        right: -bleed.right,
        bottom: -bleed.bottom,
        child: child,
      );

  /// 룰북·설정 버튼은 고정 시안이 아니라 실제 화면의 오른쪽 위에 붙입니다.
  /// 기기 화면 비율이 1194:834와 다르면 시안 둘레에 여백이 생기는데, 시안 안에
  /// 두면 버튼이 그 여백만큼 안쪽으로 밀려 보입니다.
  Widget _screenMenu(
    double scale, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.all(24 * scale),
        child: SizedBox(
          key: const ValueKey('eleven-tablet-menu'),
          width: 130 * scale,
          height: 60 * scale,
          child: FittedBox(
            fit: BoxFit.contain,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _menuButton(
                  true,
                  ElevenScreenCopy.menuRules,
                  onRules,
                  mosiTheme: mosiTheme,
                ),
                const SizedBox(width: 10),
                _menuButton(
                  false,
                  ElevenScreenCopy.menuSettings,
                  onSettings,
                  mosiTheme: mosiTheme,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _drawToGameSurface(
    bool motion,
    EdgeInsets bleed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final step = drawTransitionStep;
    final draw = drawTransition;
    // DrawToGameV2: 크림 바탕은 카드가 납작해지는 동안(38–46%) 사라진다.
    return [
      _bleedFill(
        bleed,
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: step < 3 ? 1 : 0,
            duration: motion && step >= 3
                ? ElevenV2DrawToGameMotion.bgFade
                : Duration.zero,
            child: ColoredBox(
              color: mosiTheme.resolve(ElevenV2Colors.turnCream),
            ),
          ),
        ),
        key: const ValueKey('eleven-transition-cream'),
      ),
      // 뽑힌 덱 자리의 점선은 카드가 돌아오는 동안(1.92–2.40초) 사라진다(`.c.gone`).
      if (step < 2 && draw != null)
        for (var slot = 0; slot < elevenDrawSlotCount; slot++)
          if (draw.isTaken(slot))
            Positioned(
              key: ValueKey('eleven-transition-gap-$slot'),
              left: _deckLeft(slot),
              top: _deckTop(slot),
              width: 94,
              height: 126,
              child: AnimatedOpacity(
                opacity: transitionReturned ? 0 : 1,
                duration: motion
                    ? ElevenV2DrawToGameMotion.returnGapFade
                    : Duration.zero,
                child: const CustomPaint(
                  painter: ElevenDashedBorderPainter(
                    radius: 10,
                    width: 2,
                    color: ElevenV2Colors.mutedOnDim,
                  ),
                ),
              ),
            ),
      for (var slot = 0; slot < elevenDrawSlotCount; slot++)
        _flyingCard(slot, draw?.isTaken(slot) ?? false, step, motion),
      if (step < 2 && draw != null)
        for (final seat in [1, 0])
          if (_uid(seat) case final uid?)
            Positioned(
              key: ValueKey('eleven-transition-seat-$seat'),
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
                builder: (context, scale, child) => Opacity(
                  opacity: scale.clamp(0.0, 1.0),
                  child: Transform.scale(scaleX: scale, child: child),
                ),
                child: RotatedBox(
                  quarterTurns: seat == 1 ? 2 : 0,
                  // 시작 장면은 T03-F4-D 끝: 이긴 쪽 카드의 빨간 외곽선이 함께 접힌다.
                  child: _withWinnerOutline(
                    ElevenNoirTile(
                      face: ElevenTileFace.ofValue(draw.revealed[uid] ?? 0),
                      spec: ElevenTileSpec.tabletDrawSeat,
                      value: draw.revealed[uid],
                      creamEdge: true,
                    ),
                    winner: draw.winnerUid == uid,
                    mosiTheme: mosiTheme,
                  ),
                ),
              ),
            ),
    ];
  }

  /// 덱 카드 한 장. 자기 칸 가운데(y 417)로 날아가며 scale(.9,.3), 이어서 scaleY .05로
  /// 납작해지며 사라진다(DrawToGameV2 `.fly`). 뽑힌 자리([taken])는 점선으로 시작해
  /// 1.92초에 scaleX 0→1로 돌아오고 2.88초에 출발한다(`.c.ret`). 모든 카드는
  /// `4.56초 + 40ms·slot`에 도착한다.
  Widget _flyingCard(int slot, bool taken, int step, bool motion) {
    const w = 94.0;
    const h = 126.0;
    final flown = step >= 2 && (flownSlots?.contains(slot) ?? true);
    final flattening = flown && (flattenedSlots?.contains(slot) ?? step >= 3);
    final fly = flown ? transitionFlyProgress ?? 1.0 : 0.0;
    final flatten = flattening ? transitionFlattenProgress ?? 1.0 : 0.0;
    final fromX = _deckLeft(slot) + w / 2;
    final fromY = _deckTop(slot) + h / 2;
    final toX = _flyTargetX(slot);
    const toY = 417.0;
    final cx = fromX + (toX - fromX) * fly;
    final cy = fromY + (toY - fromY) * fly;
    final sx = 1 - 0.1 * fly;
    final sy = (1 - 0.7 * fly) - (0.3 - 0.05) * flatten;
    final flyTime =
        ElevenV2DrawToGameMotion.flyEnd -
        (taken
            ? ElevenV2DrawToGameMotion.returnFlyAt
            : ElevenV2DrawToGameMotion.flyAt);
    final flattenTime =
        ElevenV2DrawToGameMotion.flattenEnd - ElevenV2DrawToGameMotion.flyEnd;
    final shown = !taken || transitionReturned;
    return AnimatedPositioned(
      key: ValueKey('eleven-flying-card-$slot'),
      duration: !motion || !flown
          ? Duration.zero
          : flattening
          ? flattenTime
          : flyTime,
      curve: ElevenV2Curves.fly,
      left: cx - w * sx / 2,
      top: cy - h * sy / 2,
      width: w * sx,
      height: h * sy,
      child: AnimatedOpacity(
        opacity: 1 - flatten,
        duration: motion && flattening ? flattenTime : Duration.zero,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: shown ? 1 : 0, end: shown ? 1 : 0),
          duration: motion
              ? ElevenV2DrawToGameMotion.returnEnd -
                    ElevenV2DrawToGameMotion.returnAt
              : Duration.zero,
          builder: (context, scaleX, child) => Opacity(
            opacity: scaleX.clamp(0.0, 1.0),
            child: Transform.scale(scaleX: scaleX, scaleY: 1, child: child),
          ),
          child: const FittedBox(
            fit: BoxFit.fill,
            child: ElevenNoirTile(
              face: ElevenTileFace.back,
              spec: ElevenTileSpec.tabletDrawCard,
              creamEdge: true,
            ),
          ),
        ),
      ),
    );
  }

  /// 날아간 카드가 내려앉는 x. 11장은 94px(작은 칸 84 + 사이 10) 간격으로 한 줄로
  /// 고르게 선다(DrawToGameV2: 177, 271 … 1117). 2–11라운드는 각 칸 가운데와 같고,
  /// 1라운드 카드는 큰 칸 가운데가 아니라 2라운드 바로 왼쪽(177)에 선다.
  double _flyTargetX(int slot) =>
      _columnLeft(2) + _smallW / 2 + (_smallW + _colGap) * (slot - 1);

  double _deckLeft(int slot) =>
      (slot < 6 ? 267 + slot * 132 : 333 + (slot - 6) * 132) - 47.0;

  double _deckTop(int slot) => (slot < 6 ? 341 : 493) - 63.0;

  List<Widget> _drawSurface(
    bool motion,
    EdgeInsets bleed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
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
      _bleedFill(
        bleed,
        ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnInk)),
        key: const ValueKey('eleven-draw-ink'),
      ),
      AnimatedPositioned(
        key: const ValueKey('eleven-draw-cream-top'),
        duration: motion ? ElevenV2DrawMotion.bandInNext : Duration.zero,
        curve: ElevenV2Curves.linear,
        left: -bleed.left,
        right: -bleed.right,
        top: creamB ? -bleed.top : -584 - bleed.top,
        height: 584 + bleed.top,
        child: ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnCream)),
      ),
      AnimatedPositioned(
        key: const ValueKey('eleven-draw-cream-bottom'),
        duration: motion ? ElevenV2DrawMotion.bandIn : Duration.zero,
        curve: ElevenV2Curves.linear,
        left: -bleed.left,
        right: -bleed.right,
        top: creamA ? 250 : 834 + bleed.bottom,
        height: 584 + bleed.bottom,
        child: ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnCream)),
      ),
      if (draw != null)
        ElevenDrawGrid(
          draw: draw,
          enabled: !revealed,
          onPick: onPick,
          animate: motion,
        ),
      if (a != null)
        _drawPlayerSlot(
          a,
          0,
          draw?.picks.containsKey(a) ?? false,
          revealed,
          mosiTheme: mosiTheme,
        ),
      if (b != null)
        _drawPlayerSlot(
          b,
          1,
          draw?.picks.containsKey(b) ?? false,
          revealed,
          mosiTheme: mosiTheme,
        ),
      if (screen == ElevenTabletScreen.t03DrawFirst && draw?.winnerUid != null)
        // T03-F4-D 언딤: 머문 뒤 딤·'선공'이 함께 사라져 연결 시작 장면(언딤)으로 이어진다.
        Positioned.fill(
          key: const ValueKey('eleven-draw-first'),
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: drawFirstOut ? 0 : 1,
              duration: motion ? ElevenV2DrawMotion.firstOut : Duration.zero,
              child: Stack(
                clipBehavior: Clip.none,
                children: _drawFirstOverlay(
                  draw!.winnerUid!,
                  motion,
                  bleed,
                  mosiTheme: mosiTheme,
                ),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _drawPlayerSlot(
    String uid,
    int seat,
    bool picked,
    bool revealed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final value = revealed ? game.public.draw?.revealed[uid] : null;
    final turn = game.public.draw?.nextPickerUid == uid;
    final winner = revealed && game.public.draw?.winnerUid == uid;
    // DrawFace4T01–T03 `.slot`: 기다림(회색 점선 ?), 차례(빨간 4px 실선 ?), 뽑음(뒷면),
    // 공개(앞면, 이긴 쪽 빨간 외곽선 6px·간격 5).
    final Widget body;
    if (value != null) {
      body = ElevenNoirTile(
        face: ElevenTileFace.ofValue(value),
        spec: ElevenTileSpec.tabletDrawSeat,
        value: value,
        creamEdge: true,
      );
    } else if (picked) {
      body = const ElevenNoirTile(
        face: ElevenTileFace.back,
        spec: ElevenTileSpec.tabletDrawSeat,
        creamEdge: true,
      );
    } else if (turn) {
      body = Container(
        decoration: BoxDecoration(
          color: mosiTheme.resolve(
            ElevenNoirColors.red.withValues(alpha: 0.06),
          ),
          border: Border.all(
            color: mosiTheme.resolve(ElevenNoirColors.red),
            width: 4,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: Text(
          '?',
          style: ElevenNoirText.number(
            66,
            color: mosiTheme.resolve(ElevenNoirColors.red),
          ),
        ),
      );
    } else {
      body = CustomPaint(
        painter: ElevenDashedBorderPainter(
          radius: 18,
          width: 2,
          color: ElevenV2Colors.mutedOnDim,
          mosiTheme: mosiTheme,
        ),
        child: Center(
          child: Text(
            '?',
            style: ElevenNoirText.number(
              66,
              color: mosiTheme.resolve(ElevenV2Colors.mutedOnDim),
            ),
          ),
        ),
      );
    }
    return Positioned(
      left: 522,
      top: seat == 0 ? 606 : 27,
      width: 150,
      height: 201,
      child: RotatedBox(
        quarterTurns: seat == 0 ? 0 : 2,
        child: _withWinnerOutline(body, winner: winner, mosiTheme: mosiTheme),
      ),
    );
  }

  /// 공개된 자리 카드. 이긴 쪽은 빨간 외곽선 6px·간격 5(DrawFace4T03 `.fa`).
  static Widget _withWinnerOutline(
    Widget body, {
    required bool winner,
    required MosiColorTheme mosiTheme,
  }) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(child: body),
      if (winner)
        Positioned(
          left: -11,
          top: -11,
          right: -11,
          bottom: -11,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: mosiTheme.resolve(ElevenNoirColors.accentRed),
                  width: 6,
                ),
                borderRadius: BorderRadius.circular(29),
              ),
            ),
          ),
        ),
    ],
  );

  /// T03-F4-D: 딤은 덱 위·자리 아래에 깔리고 공개된 두 카드는 딤 위에 남는다.
  /// '선공'은 화면 가운데(top 342, 높이 150)에 150px·자간 18로, 선공인 쪽을 향한다.
  List<Widget> _drawFirstOverlay(
    String winnerUid,
    bool motion,
    EdgeInsets bleed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final draw = game.public.draw;
    return [
      _bleedFill(
        bleed,
        ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.dim)),
        key: const ValueKey('eleven-draw-first-dim'),
      ),
      for (final seat in [1, 0])
        if (_uid(seat) case final uid?)
          _drawPlayerSlot(
            uid,
            seat,
            draw?.picks.containsKey(uid) ?? false,
            true,
            mosiTheme: mosiTheme,
          ),
      Positioned(
        top: 342,
        left: 0,
        width: 1194,
        height: 150,
        child: RotatedBox(
          quarterTurns: _uid(1) == winnerUid ? 2 : 0,
          child: Center(
            child: _V2Pop(
              duration: ElevenV2DrawMotion.firstPop,
              from: ElevenV2ResultMotion.popFrom,
              peak: ElevenV2ResultMotion.popPeak,
              animate: motion,
              fixedScale: drawFirstScale,
              child: Padding(
                padding: const EdgeInsets.only(left: 18),
                child: _strokedText(
                  ElevenScreenCopy.firstMark,
                  ElevenNoirText.body(
                    150,
                    weight: FontWeight.w900,
                    color: mosiTheme.resolve(ElevenV2Colors.win),
                    letterSpacing: 18,
                    height: 1,
                  ),
                  mosiTheme: mosiTheme,
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  /// 외곽선 10px 잉크 + 아래 그림자 `0 8px 0` 글자(`-webkit-text-stroke:10px`,
  /// `paint-order:stroke fill`, `text-shadow:0 8px 0`).
  Widget _strokedText(
    String text,
    TextStyle fill, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final stroke = fill.copyWith(
      color: null,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ElevenV2ResultMotion.wordStroke
        ..strokeJoin = StrokeJoin.round
        ..color = mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
    );
    return Stack(
      children: [
        Transform.translate(
          offset: const Offset(0, 8),
          child: Text(text, style: stroke),
        ),
        Transform.translate(
          offset: const Offset(0, 8),
          child: Text(
            text,
            style: fill.copyWith(
              color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
            ),
          ),
        ),
        Text(text, style: stroke),
        Text(text, style: fill),
      ],
    );
  }

  List<Widget> _gameSurface(
    bool motion,
    EdgeInsets bleed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final pub = game.public;
    final a = _uid(0);
    final b = _uid(1);
    final turnA = showCream && pub.turnUid == a;
    final turnB = showCream && pub.turnUid == b;
    final result = _isResult;
    return [
      _bleedFill(
        bleed,
        ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnInk)),
        key: const ValueKey('eleven-game-ink'),
      ),
      AnimatedPositioned(
        key: const ValueKey('eleven-turn-cream-top'),
        duration: motion ? ElevenV2TurnMotion.duration : Duration.zero,
        curve: ElevenV2Curves.linear,
        top: turnB ? -bleed.top : -417 - bleed.top,
        left: -bleed.left,
        right: -bleed.right,
        height: 417 + bleed.top,
        child: ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnCream)),
      ),
      AnimatedPositioned(
        key: const ValueKey('eleven-turn-cream-bottom'),
        duration: motion ? ElevenV2TurnMotion.duration : Duration.zero,
        curve: ElevenV2Curves.linear,
        top: turnA ? 417 : 834 + bleed.bottom,
        left: -bleed.left,
        right: -bleed.right,
        height: 417 + bleed.bottom,
        child: ColoredBox(color: mosiTheme.resolve(ElevenV2Colors.turnCream)),
      ),
      Positioned(
        key: const ValueKey('eleven-center-line'),
        top: 415,
        left: -bleed.left,
        width: 1194 + bleed.horizontal,
        child: Container(
          height: 4,
          color: mosiTheme.pick(
            MosiColorRole.textMuted,
            ElevenNoirColors.greyBeige,
          ),
        ),
      ),
      for (var round = 1; round <= elevenMaxRounds; round++)
        _roundColumn(round, motion, mosiTheme: mosiTheme),
      if (drawTransitionStep < 0 && a != null)
        _introFaded(_remaining(b, 0, turnA, mosiTheme: mosiTheme), motion),
      if (drawTransitionStep < 0 && b != null)
        _introFaded(_remaining(a, 1, turnB, mosiTheme: mosiTheme), motion),
      if (showRing &&
          pub.turnUid != null &&
          pub.turnDeadlineAt != null &&
          !result)
        _introFaded(
          _ring(pub.turnUid == a ? 0 : 1, pub.turnDeadlineAt!, motion),
          motion,
        ),
      if (result && resultClock != null) _resultOverlay(resultClock!, bleed),
    ];
  }

  /// [introFade]일 때 자식(Positioned)을 0.24초 뒤 0.72초 동안 나타나게 합니다.
  Widget _introFaded(Widget positioned, bool motion) {
    if (!introFade || !motion || positioned is! Positioned) return positioned;
    return Positioned(
      left: positioned.left,
      top: positioned.top,
      right: positioned.right,
      bottom: positioned.bottom,
      width: positioned.width,
      height: positioned.height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration:
            ElevenV2DrawToGameMotion.extrasDelay +
            ElevenV2DrawToGameMotion.extrasFade,
        curve: Interval(
          ElevenV2DrawToGameMotion.extrasDelay.inMilliseconds /
              (ElevenV2DrawToGameMotion.extrasDelay +
                      ElevenV2DrawToGameMotion.extrasFade)
                  .inMilliseconds,
          1,
        ),
        builder: (context, value, child) =>
            Opacity(opacity: value, child: child),
        child: positioned.child,
      ),
    );
  }

  static const _smallW = 84.0;
  static const _smallH = 112.0;
  static const _bigW = 168.0;
  static const _bigH = 224.0;
  static const _bigMargin = 8.0;
  static const _colGap = 10.0;

  /// 칸 위쪽 y. B(위)는 180° 돌려 그린다.
  static double _slotTop(int seat, bool big) => seat == 1
      ? big
            ? 96.5
            : 152.5
      : big
      ? 513.5
      : 569.5;

  double _columnLeft(int round) {
    final current = (displayRound ?? game.public.round).clamp(
      1,
      elevenMaxRounds,
    );
    // T04-N·DrawToGameV2: 판 안쪽 35px부터 작은 칸 84, 큰 칸 168(+좌우 8), 사이 10.
    var left = 35.0;
    for (var r = 1; r < round; r++) {
      left += (r == current ? _bigW + _bigMargin * 2 : _smallW) + _colGap;
    }
    return round == current ? left + _bigMargin : left;
  }

  Widget _roundColumn(
    int round,
    bool motion, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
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
      width: big ? _bigW : _smallW,
      height: 834,
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: drawTransitionStep < 0 ? 1 : 0,
          end: drawTransitionStep < 0 || boardOpen ? 1 : 0,
        ),
        // DrawToGameV2 `.cl .a/.b`: 가운데 선에서 scaleY .1·투명으로 시작해 칸마다 40ms씩
        // 늦게 1.44초 동안 펼쳐진다.
        duration: motion && drawTransitionStep >= 0
            ? ElevenV2DrawToGameMotion.openEnd -
                  ElevenV2DrawToGameMotion.openAt +
                  ElevenV2DrawToGameMotion.flyStagger * (round - 1)
            : Duration.zero,
        curve: Interval(
          ElevenV2DrawToGameMotion.flyStagger.inMilliseconds *
              (round - 1) /
              (ElevenV2DrawToGameMotion.openEnd -
                      ElevenV2DrawToGameMotion.openAt +
                      ElevenV2DrawToGameMotion.flyStagger * (round - 1))
                  .inMilliseconds,
          1,
          curve: ElevenV2Curves.open,
        ),
        builder: (context, progress, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            _opening(
              _roundTile(round, b, 1, big, entry, motion, mosiTheme: mosiTheme),
              1,
              progress,
            ),
            _opening(
              _roundTile(round, a, 0, big, entry, motion, mosiTheme: mosiTheme),
              0,
              progress,
            ),
            if (!big && entry != null)
              for (final seat in [1, 0])
                _opening(
                  _historyResult(round, seat, entry, mosiTheme: mosiTheme),
                  seat,
                  progress,
                ),
          ],
        ),
      ),
    );
  }

  /// DrawToGameV2 `.cl .b/.a`: 칸마다 가운데 선(y 417)에서 translateY(±208)·scaleY .1·
  /// 투명으로 시작해 제자리로 펼쳐진다. [progress]가 1이면 그대로 둔다.
  static Widget _opening(Widget tile, int seat, double progress) {
    if (progress == 1 || tile is! Positioned) return tile;
    return Positioned(
      left: tile.left,
      top: tile.top,
      right: tile.right,
      bottom: tile.bottom,
      width: tile.width,
      height: tile.height,
      child: Opacity(
        opacity: progress.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (seat == 1 ? 208 : -208) * (1 - progress)),
          child: Transform.scale(
            scaleX: 1,
            scaleY: 0.1 + 0.9 * progress,
            child: tile.child,
          ),
        ),
      ),
    );
  }

  Widget _historyResult(
    int round,
    int seat,
    ElevenHistoryEntry entry, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final uid = _uid(seat);
    final won = entry.winnerUid == uid && !entry.isTie;
    final word = entry.isTie
        ? ElevenScreenCopy.resultDraw
        : won
        ? ElevenScreenCopy.resultWin
        : ElevenScreenCopy.resultLose;
    // T05-N `.wl`: WIN 빨강, LOSE·DRAW는 그 반쪽 배경의 반대색.
    return Positioned(
      key: ValueKey('eleven-history-result-$round-$seat'),
      top: seat == 1 ? null : 691.5,
      bottom: seat == 1 ? 834 - 142.5 : null,
      left: -8,
      width: _smallW + 16,
      child: RotatedBox(
        quarterTurns: seat == 1 ? 2 : 0,
        child: Center(
          child: Text(
            word,
            style: ElevenNoirText.number(
              22,
              color: won
                  ? ElevenV2Colors.win
                  : showCream && uid != null && game.public.turnUid == uid
                  ? mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink)
                  : mosiTheme.pick(
                      MosiColorRole.surface,
                      ElevenNoirColors.cream,
                    ),
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _firstBadge(
    bool big,
    int round,
    int seat, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Positioned(
    key: ValueKey('eleven-first-$round-$seat'),
    top: big ? -10 : -8,
    left: big ? -10 : -8,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ElevenV2Colors.ring,
        border: Border.all(
          color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(big ? 7 : 6),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: big ? 5 : 4),
        child: Text(
          ElevenScreenCopy.firstBadge,
          style: ElevenNoirText.firstBadge(
            inHistoryRow: !big,
            mosiTheme: mosiTheme,
          ),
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
    bool motion, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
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
    final width = big ? _bigW : _smallW;
    final height = big ? _bigH : _smallH;
    final top = _slotTop(seat, big);
    // 빈 칸 숫자는 그 칸이 놓인 반쪽 배경의 반대색 45%다(T04-N `.ht.e .rn`).
    final creamHalf = showCream && uid != null && pub.turnUid == uid;
    final emptyInk =
        (creamHalf
                ? mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink)
                : mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream))
            .withValues(alpha: 0.45);
    final auto =
        big &&
        uid != null &&
        pub.currentRound.autoSubmitted.contains(uid) &&
        color != null;
    final firstUid = entry?.firstUid ?? (big ? pub.firstUid : null);
    final tile = color == null
        ? CustomPaint(
            painter: ElevenDashedBorderPainter(radius: big ? 16 : 10, width: 2),
            child: Center(
              child: Text(
                round.toString(),
                style: ElevenNoirText.number(big ? 78 : 32, color: emptyInk),
              ),
            ),
          )
        : ElevenNoirTile(
            face: face,
            spec: big
                ? ElevenTileSpec.tabletBoardBig
                : ElevenTileSpec.tabletBoardSmall,
            creamEdge: true,
            // 전적 칸은 승패 표시 없이 그대로 둔다(T05-N `.cl .ht.win{outline:none}`,
            // `.cl .ht.lose{filter:none}`). 이번 라운드 큰 칸만 결과 외곽선을 쓴다.
            state: big && entry != null && entry.winnerUid == uid
                ? ElevenTileState.win
                : ElevenTileState.normal,
          );
    final markedTile = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: tile),
        // 현재 라운드 큰 칸에는 선 표시를 하지 않는다(전적 칸만, 2026-11-29 하준 요청).
        if (!big && uid != null && uid == firstUid)
          _firstBadge(big, round, seat, mosiTheme: mosiTheme),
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

  Widget _remaining(
    String? opponent,
    int seat,
    bool cream, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final black = _remainingColor(opponent, ElevenTileColor.black);
    final white = _remainingColor(opponent, ElevenTileColor.white);
    final ink = cream
        ? mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink)
        : mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream);
    // T04-N `.rem`: A는 오른쪽 아래, B는 왼쪽 위(180°). 띠 높이 110, 오른쪽·왼쪽 여백 28.
    return Positioned(
      top: seat == 1 ? 0 : null,
      bottom: seat == 1 ? null : 0,
      left: seat == 1 ? 28 : null,
      right: seat == 1 ? null : 28,
      height: 110,
      child: RotatedBox(
        quarterTurns: seat == 1 ? 2 : 0,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: 0.6,
              child: Text(
                ElevenScreenCopy.remainingTiles,
                style: ElevenNoirText.body(
                  26,
                  weight: FontWeight.w900,
                  color: ink,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(width: 22),
            _remainingChip(
              black,
              ElevenTileColor.black,
              ink,
              seat,
              mosiTheme: mosiTheme,
            ),
            const SizedBox(width: 22),
            _remainingChip(
              white,
              ElevenTileColor.white,
              ink,
              seat,
              mosiTheme: mosiTheme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _remainingChip(
    int count,
    ElevenTileColor color,
    Color ink,
    int seat, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Row(
    key: ValueKey('eleven-rem-$seat-${color.name}'),
    children: [
      Container(
        width: 30,
        height: 40,
        decoration: BoxDecoration(
          color: color == ElevenTileColor.black
              ? ElevenNoirColors.blackTile
              : ElevenNoirColors.whiteTile,
          border: Border.all(
            color: color == ElevenTileColor.black
                ? mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream)
                : mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: color == ElevenTileColor.black
              ? [
                  BoxShadow(
                    color: mosiTheme.pick(
                      MosiColorRole.text,
                      ElevenNoirColors.ink,
                    ),
                    spreadRadius: 1.5,
                  ),
                ]
              : null,
        ),
      ),
      const SizedBox(width: 10),
      Text(count.toString(), style: ElevenNoirText.number(50, color: ink)),
    ],
  );

  Widget _ring(int seat, int deadline, bool motion) {
    final left = _columnLeft(game.public.round.clamp(1, elevenMaxRounds));
    // 링 SVG 184×240은 큰 칸(168×224) 둘레 8px 밖에 놓인다(T04-N `.ring` left/top −10, 테두리 2).
    return Positioned(
      left: left - 8,
      top: _slotTop(seat, true) - 8,
      width: 184,
      height: 240,
      child: GameTurnCountdown(
        expiresAt: deadline,
        // ELEVEN은 2인 대결이고 링이 누구 차례인지 보여 주므로 공용 화면에서도
        // 화면 경고를 켭니다(#270). 링 경고와 같은 10초에 P05-W 번쩍임으로 켭니다(#291).
        warnsTimeUp: true,
        warnThreshold: ElevenV2RingMotion.warnFrom,
        warningBuilder: ElevenTimeWarningFlash.builder,
        builder: (context, remaining) {
          final left = remaining ?? Duration.zero;
          final fraction =
              (left.inMilliseconds / ElevenV2RingMotion.lap.inMilliseconds)
                  .clamp(0.0, 1.0);
          if (fraction <= 0) return const SizedBox.shrink();
          return Semantics(
            label: ElevenScreenCopy.remainingSeconds(left.inSeconds),
            child: _RingPulse(
              fraction: fraction,
              warning: ElevenV2TimeWarnMotion.isWarning(left),
              animate: motion,
            ),
          );
        },
      ),
    );
  }

  /// 라운드 결과 '카드 모으기'(T07/T08/T10/T11-N-D). 딤 → 두 제출 카드가 들려 A는 x 330,
  /// B는 x 864로 모임 → 문구 팝 → 문구 퇴장 → 카드 복귀 → 언딤. 게임 끝이면 이어서
  /// 딤 0.4 → 0.86과 '게임 조기 종료'/'게임 종료'. 값은 모두 [resultClock] 하나에서 계산한다.
  Widget _resultOverlay(Animation<double> clock, EdgeInsets bleed) {
    final pub = game.public;
    final result = game.currentRoundResult;
    final winner =
        result?.winnerUid ??
        (game.lastHistory?.round == pub.round
            ? game.lastHistory?.winnerUid
            : null);
    final tie = screen == ElevenTabletScreen.t08RoundTie || winner == null;
    final timeline = resultTimeline;
    final totalMs = ElevenV2ResultTimeline.total(timeline).inMilliseconds;
    final slotLeft = _columnLeft(pub.round.clamp(1, elevenMaxRounds));
    final endWord = screen == ElevenTabletScreen.t10EarlyEnd
        ? ElevenScreenCopy.toastEarlyEnd
        : ElevenScreenCopy.toastGameOver;
    return Positioned.fill(
      key: const ValueKey('eleven-result-overlay'),
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: clock,
          builder: (context, _) {
            final ms = clock.value * totalMs;
            final dim = ElevenV2ResultTimeline.dim(ms, timeline);
            final cardOpacity = ElevenV2ResultTimeline.cardOpacity(
              ms,
              timeline,
            );
            final gather = ElevenV2ResultTimeline.cardGather(ms);
            final wordOpacity = ElevenV2ResultTimeline.wordOpacity(
              ms,
              timeline,
            );
            final wordScale = ElevenV2ResultTimeline.wordScale(ms);
            final bannerOpacity = ElevenV2ResultTimeline.bannerOpacity(
              ms,
              timeline,
            );
            final bannerScale = ElevenV2ResultTimeline.bannerScale(ms);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                _bleedFill(
                  bleed,
                  ColoredBox(color: ElevenV2Colors.dim.withValues(alpha: dim)),
                  key: const ValueKey('eleven-result-dim'),
                ),
                // 두 제출 카드는 큰 칸 자리에서 딤 위로 들려 모이는 자리로 간다(`.lift` z 6).
                if (cardOpacity > 0)
                  for (final seat in [1, 0])
                    if (_uid(seat) != null)
                      Positioned(
                        key: ValueKey('eleven-result-card-$seat'),
                        left:
                            slotLeft + (_gatherLeft(seat) - slotLeft) * gather,
                        top: _slotTop(seat, true),
                        width: _bigW,
                        height: _bigH,
                        child: Opacity(
                          opacity: cardOpacity,
                          child: RotatedBox(
                            quarterTurns: seat == 1 ? 2 : 0,
                            child: _resultCard(seat),
                          ),
                        ),
                      ),
                // 문구는 카드 위에 그린다(`.rtx` z 7). B쪽은 180° 돌린다.
                if (wordOpacity > 0)
                  for (final seat in [1, 0])
                    if (_uid(seat) != null)
                      _timelineWord(
                        key: ValueKey('eleven-result-word-$seat'),
                        center: seat == 1
                            ? ElevenV2ResultTimeline.wordCenterB
                            : ElevenV2ResultTimeline.wordCenterA,
                        width: ElevenV2ResultTimeline.wordWidth,
                        flip: seat == 1,
                        opacity: wordOpacity,
                        scale: wordScale,
                        word: tie
                            ? ElevenScreenCopy.resultBannerDraw
                            : winner == _uid(seat)
                            ? ElevenScreenCopy.resultBannerWin
                            : ElevenScreenCopy.resultBannerLose,
                        color: tie
                            ? ElevenV2Colors.drawWord
                            : winner == _uid(seat)
                            ? ElevenV2Colors.win
                            : ElevenV2Colors.lose,
                        size: ElevenV2ResultMotion.wordSize,
                        letterSpacing: 14,
                        mosiTheme: MosiColorTheme.of(context),
                      ),
                if (bannerOpacity > 0)
                  for (final seat in [1, 0])
                    _timelineWord(
                      key: ValueKey('eleven-result-banner-$seat'),
                      center: seat == 1
                          ? ElevenV2ResultTimeline.bannerCenterB
                          : ElevenV2ResultTimeline.bannerCenterA,
                      width: ElevenV2ResultTimeline.bannerWidth,
                      flip: seat == 1,
                      opacity: bannerOpacity,
                      scale: bannerScale,
                      word: endWord,
                      color: MosiColorTheme.of(
                        context,
                      ).pick(MosiColorRole.surface, ElevenNoirColors.cream),
                      size: ElevenV2GameEndBannerMotion.size,
                      letterSpacing: ElevenV2GameEndBannerMotion.letterSpacing,
                      mosiTheme: MosiColorTheme.of(context),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 모이는 자리의 카드 왼쪽 x: 중심 A 330, B 864에서 큰 칸 폭의 절반을 뺀 값.
  static double _gatherLeft(int seat) =>
      (seat == 1
          ? ElevenV2ResultTimeline.gatherCenterB
          : ElevenV2ResultTimeline.gatherCenterA) -
      _bigW / 2;

  Widget _resultCard(int seat) {
    final uid = _uid(seat);
    final pub = game.public;
    final color = uid == pub.firstUid
        ? pub.currentRound.firstColor
        : pub.currentRound.secondColor;
    // 현재 라운드 큰 칸이라 선 표시는 붙이지 않는다. 이긴 칸 빨강 외곽선(보드 `.lift.win`)도
    // 타이머 링처럼 보여 쓰지 않는다(2026-11-29 하준 요청). 승패는 문구로만 알린다.
    return ElevenNoirTile(
      face: color == null ? ElevenTileFace.empty : ElevenTileFace.of(color),
      spec: ElevenTileSpec.tabletBoardBig,
      creamEdge: true,
    );
  }

  /// 결과·종료 문구(`.btx`): 900, 외곽선 10px 잉크, 아래 그림자 `0 8px 0`, 왼쪽 여백 14.
  /// [center]를 중심으로 [width]×160 상자에 놓고, [flip]이면 180° 돌린다.
  Widget _timelineWord({
    required Key key,
    required Offset center,
    required double width,
    required bool flip,
    required double opacity,
    required double scale,
    required String word,
    required Color color,
    required double size,
    required double letterSpacing,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    const height = ElevenV2ResultTimeline.wordHeight;
    final fill = ElevenNoirText.body(
      size,
      weight: FontWeight.w900,
      color: color,
      letterSpacing: letterSpacing,
      height: 1,
    );
    return Positioned(
      key: key,
      left: center.dx - width / 2,
      top: center.dy - height / 2,
      width: width,
      height: height,
      child: RotatedBox(
        quarterTurns: flip ? 2 : 0,
        child: Center(
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              // 보드 `.btx{white-space:nowrap}`: 긴 번역도 한 줄로, 상자보다 길면 줄인다.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _strokedText(word, fill, mosiTheme: mosiTheme),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _finalSurface(
    EdgeInsets bleed, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final pub = game.public;
    // T13-N·T13-D-N: 줄무늬 바탕, 가운데 점선, 마주 앉은 두 묶음.
    return [
      _bleedFill(
        bleed,
        UsageTelemetryView.result(
          gameId: 'eleven',
          instance: pub.startedAt,
          child: const ElevenNoirStage(),
        ),
        key: const ValueKey('eleven-final-stage'),
      ),
      Positioned(
        top: 416,
        left: 24,
        width: 1146,
        height: 2,
        child: CustomPaint(
          painter: _DashedLinePainter(
            color: ElevenV2Colors.ringTrackOnInk,
            mosiTheme: mosiTheme,
          ),
        ),
      ),
      for (final seat in [1, 0])
        Positioned(
          top: seat == 1 ? 76 : 458,
          left: 0,
          width: 1194,
          height: 300,
          child: RotatedBox(
            quarterTurns: seat == 1 ? 2 : 0,
            // T13 `.grp`는 높이 300 안에 가운데 맞춤이고 넘치는 부분도 그대로 보인다.
            child: OverflowBox(
              maxHeight: double.infinity,
              child: _finalGroup(seat, pub.isDraw, mosiTheme: mosiTheme),
            ),
          ),
        ),
    ];
  }

  Widget _finalGroup(
    int seat,
    bool draw, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final pub = game.public;
    final uid = _uid(seat);
    final other = _uid(1 - seat);
    final won = !draw && uid == pub.winnerUid;
    final ownScore = pub.scores[uid] ?? 0;
    final otherScore = pub.scores[other] ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (won) ...[
          const ElevenNoirCrown(size: Size(64, 40)),
          const SizedBox(height: 8),
        ] else
          const SizedBox(height: 42),
        _finalPill(
          draw
              ? ElevenScreenCopy.gameDraw
              : won
              ? ElevenScreenCopy.pillWin
              : ElevenScreenCopy.pillLose,
          on: won,
          mosiTheme: mosiTheme,
        ),
        const SizedBox(height: 18),
        Text(
          ElevenScreenCopy.finalScoreLabel,
          style: ElevenNoirText.body(
            20,
            weight: FontWeight.w700,
            color: mosiTheme.pick(
              MosiColorRole.textMuted,
              ElevenNoirColors.greyBeige,
            ),
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              ownScore.toString(),
              style: ElevenNoirText.number(
                84,
                color: mosiTheme.pick(
                  MosiColorRole.surface,
                  ElevenNoirColors.cream,
                ),
                letterSpacing: 2,
                height: 1,
              ),
            ),
            const SizedBox(width: 18),
            Text(
              ':',
              style: ElevenNoirText.number(
                64,
                color: ElevenV2Colors.mutedOnDim,
                height: 1,
              ),
            ),
            const SizedBox(width: 18),
            Text(
              otherScore.toString(),
              style: ElevenNoirText.number(
                84,
                color: ElevenV2Colors.mutedOnDim,
                letterSpacing: 2,
                height: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _finalButton(
              ElevenScreenCopy.restart,
              ElevenNoirIconKind.restart,
              onRestart,
              home: false,
              mosiTheme: mosiTheme,
            ),
            const SizedBox(width: 16),
            _finalButton(
              ElevenScreenCopy.home,
              ElevenNoirIconKind.home,
              onHome,
              home: true,
              mosiTheme: mosiTheme,
            ),
          ],
        ),
      ],
    );
  }

  /// T13 `.pill`: 높이 72, 반경 18, 테두리 3, 그림자 `0 5px 0`, 30/900 자간 2.
  /// 이긴 쪽은 빨강 바탕·크림 글자, 진 쪽·무승부는 크림 바탕·잉크 글자.
  Widget _finalPill(
    String label, {
    required bool on,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Container(
    height: 72,
    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
    decoration: BoxDecoration(
      color: on
          ? ElevenNoirColors.red
          : mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream),
      border: Border.all(
        color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
        width: 3,
      ),
      borderRadius: BorderRadius.circular(18),
      boxShadow: ElevenNoirShadow.regular,
    ),
    child: Text(
      label,
      style: ElevenNoirText.body(
        30,
        weight: FontWeight.w900,
        color: on
            ? mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream)
            : mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
        letterSpacing: 2,
      ),
    ),
  );

  /// T13 `.pbtn`: 높이 56, 최소 폭 176, 반경 16, 아이콘 24 + 글자 21/900.
  /// 다시하기는 빨강, HOME은 잉크 바탕에 크림 테두리 + 바깥 잉크 2px.
  Widget _finalButton(
    String label,
    ElevenNoirIconKind icon,
    VoidCallback action, {
    required bool home,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: action,
      child: Container(
        height: 56,
        constraints: const BoxConstraints(minWidth: 176),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: home
              ? mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink)
              : ElevenNoirColors.warnRed,
          border: Border.all(
            color: home
                ? mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream)
                : mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
            width: 3,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: home
                  ? ElevenV2Colors.homeDrop
                  : mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
              offset: const Offset(0, 5),
            ),
            if (home)
              BoxShadow(
                color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
                spreadRadius: 2,
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevenNoirIcon(
              icon,
              size: 24,
              strokeWidth: 2.6,
              color: mosiTheme.pick(
                MosiColorRole.surface,
                ElevenNoirColors.cream,
              ),
            ),
            const SizedBox(width: 10),
            ExcludeSemantics(
              child: Text(
                label,
                style: ElevenNoirText.body(
                  21,
                  weight: FontWeight.w900,
                  color: mosiTheme.pick(
                    MosiColorRole.surface,
                    ElevenNoirColors.cream,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _menuButton(
    bool rules,
    String label,
    VoidCallback action, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => SizedBox(
    width: 60,
    height: 60,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream),
        border: Border.all(
          color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
          width: 3,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: ElevenNoirShadow.regular,
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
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
          mosiTheme: MosiColorTheme.of(context),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _RingPainter({
    required this.fraction,
    required this.colorProgress,
    required this.visible,
    this.mosiTheme = MosiColorTheme.base,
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
      ..color = mosiTheme.resolve(ElevenV2Colors.ringTrackOnCream)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ElevenV2RingMotion.strokeWidth;
    final progress = Paint()
      ..color = Color.lerp(
        mosiTheme.resolve(ElevenV2Colors.ring),
        mosiTheme.resolve(ElevenV2Colors.ringWarn),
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
      oldDelegate.mosiTheme != mosiTheme ||
      (oldDelegate.fraction != fraction ||
          oldDelegate.colorProgress != colorProgress ||
          oldDelegate.visible != visible);
}

/// 가로 점선(`border-top:2px dashed`). 대시 6, 간격 6.
class _DashedLinePainter extends CustomPainter {
  final MosiColorTheme mosiTheme;

  const _DashedLinePainter({
    required this.color,
    this.mosiTheme = MosiColorTheme.base,
  });
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = mosiTheme.resolve(color)
      ..strokeWidth = size.height;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, y), Offset(x + 6, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.mosiTheme != mosiTheme || (oldDelegate.color != color);
}
