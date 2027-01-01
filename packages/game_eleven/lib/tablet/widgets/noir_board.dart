// [noir_board.dart] 는 마주 앉는 태블릿 판 화면이다.
//
// - [Package] : ELEVEN
// - [Widget] : 상판 그림([ElevenDeskBoardPainter]·[ElevenDeskActorPainter]) 위에 누르는 것과
//   읽어 주는 것(뽑기 칸, 남은 시간, 남은 타일 표, 종료 버튼, 메뉴)을 올린다.
// - [Design] : docs/design/eleven/v3/README.md
//
// 서버가 공개한 색과 뽑기 숫자만 그린다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/desk_art.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_eleven/tablet/animations/desk_painter.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';

// ============================================================

class ElevenTabletBoardView extends StatefulWidget {
  const ElevenTabletBoardView({
    super.key,
    required this.game,
    required this.onPick,
    required this.onRules,
    required this.onSettings,
    required this.onRestart,
    required this.onHome,
    this.show,
    this.closing = false,
    this.leaving = false,
    this.nowMillis,
  });

  final ElevenGameState game;
  final ValueChanged<int> onPick;
  final VoidCallback onRules;
  final VoidCallback onSettings;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  /// 장면 재생기. null이면 연출 없이 [game]의 최종 모습만 그립니다.
  final ElevenDeskShow? show;

  /// 승부 없이 끝나 방으로 돌아가는 중인지입니다.
  final bool closing;

  /// 종료 화면에서 한 명이 이미 눌렀는지입니다. 두 사람 버튼이 함께 잠깁니다.
  final bool leaving;

  /// 시험·Preview용 시각 주입 지점입니다. 기본값은 서버 보정 시계입니다.
  final int Function()? nowMillis;

  @override
  State<ElevenTabletBoardView> createState() => _ElevenTabletBoardViewState();
}

class _ElevenTabletBoardViewState extends State<ElevenTabletBoardView> {
  final ElevenDeskWood _wood = ElevenDeskWood();
  ElevenDeskShow? _still;

  ElevenDeskShow get _show => widget.show ?? (_still ??= ElevenDeskShow());

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(ElevenTabletBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.show == null) _show.sync(widget.game, animate: false);
    CharacterTopArt.instance.preload(_characters.nonNulls, turn: true);
  }

  @override
  void dispose() {
    _still?.dispose();
    _wood.dispose();
    super.dispose();
  }

  List<String?> get _characters => [
    for (final uid in elevenDeskSeats(widget.game))
      uid == null ? null : widget.game.public.players[uid]?.characterId ?? '',
  ];

  // 1194×834 고정 시안을 통째로 줄이고 늘린다. 기기 '텍스트 크기' 배율까지 곱하면
  // 글자 높이에 딱 맞춘 칸에서 잘리므로 글자 배율은 끈다.
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final bleed = _designBleed(constraints);
        return Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              child: SizedBox.fromSize(
                size: ElevenDeskLayout.size,
                child: ListenableBuilder(
                  listenable: _show.board,
                  builder: (context, _) => _surface(bleed),
                ),
              ),
            ),
            // 시작 인트로에서는 불이 켜질 때 버튼이 나타난다.
            ListenableBuilder(
              listenable: _show.board,
              builder: (context, menu) =>
                  _show.dark ? const SizedBox.shrink() : menu!,
              child: _screenMenu(_designScale(constraints)),
            ),
          ],
        );
      },
    ),
  );

  Widget _surface(EdgeInsets bleed) {
    final show = _show;
    final state = show.state;
    final timerSeat = _timerSeat(show, state);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              key: const ValueKey('eleven-desk'),
              painter: ElevenDeskBoardPainter(
                show: show,
                wood: _wood,
                bleed: bleed,
                timerSeat: timerSeat,
              ),
            ),
          ),
        ),
        if (state != null && !widget.closing) ...[
          if (_ticketState(show, state) case final shown?)
            for (final seat in [1, 0]) _ticket(shown, seat),
          if (timerSeat != null) _timer(state, timerSeat),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const ValueKey('eleven-desk-actors'),
                  painter: ElevenDeskActorPainter(
                    show: show,
                    characters: _characters,
                    bleed: bleed,
                    art: CharacterTopArt.instance,
                  ),
                ),
              ),
            ),
          ),
          if (state.mode == ElevenDeskMode.draw &&
              show.beat?.kind != ElevenDeskBeatKind.intro &&
              show.beat?.kind != ElevenDeskBeatKind.toBoard) ...[
            for (final seat in [1, 0]) ?_drawTicket(show, state, seat),
            ..._drawSlots(show, state),
          ],
          if (state.mode == ElevenDeskMode.board) ..._readout(state),
          if (_target.mode == ElevenDeskMode.end) ..._finish(show),
        ],
        if (widget.closing)
          Center(
            child: Text(
              ElevenScreenCopy.toastGameOver,
              style: ElevenNoirText.toast(),
            ),
          ),
      ],
    );
  }

  /// 지금 서버 상태가 뜻하는 최종 모습입니다. 장면이 남아 있으면 화면보다 앞서 있습니다.
  ElevenDeskState get _target =>
      elevenDeskStateOf(widget.game) ??
      const ElevenDeskState(mode: ElevenDeskMode.board);

  // ---- 남은 시간 ----
  /// 차례 연출이 끝난 뒤에만 시간 선을 두릅니다.
  int? _timerSeat(ElevenDeskShow show, ElevenDeskState? state) {
    if (state == null || show.playing || widget.closing) return null;
    if (state.mode != ElevenDeskMode.board || state.away == null) return null;
    return widget.game.public.turnDeadlineAt == null ? null : state.away;
  }

  Widget _timer(ElevenDeskState state, int seat) {
    final rect = elevenBigSlotRect(
      seat,
      state.round,
    ).inflate(ElevenDeskLayout.timerInset);
    return Positioned.fromRect(
      key: ValueKey('eleven-turn-timer-$seat'),
      rect: rect,
      child: GameTurnCountdown(
        expiresAt: widget.game.public.turnDeadlineAt,
        nowMillis: widget.nowMillis,
        // 휴대폰 칩과 같은 순간에 숫자가 바뀐다.
        onWholeSeconds: true,
        // ELEVEN은 2인 대결이고 시간 선이 누구 차례인지 보여 주므로 공용 화면에서도
        // 화면 경고를 켭니다(#270). 휴대폰과 같은 10초입니다(#291).
        warnsTimeUp: true,
        warnThreshold: ElevenV2RingMotion.warnFrom,
        warningBuilder: ElevenTimeWarningFlash.builder,
        builder: (context, remaining) {
          final left = remaining ?? Duration.zero;
          final seconds = (left.inMilliseconds + 999) ~/ 1000;
          final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
          return Semantics(
            label: ElevenScreenCopy.remainingSeconds(seconds),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                end:
                    (left.inMilliseconds /
                            ElevenV2RingMotion.lap.inMilliseconds)
                        .clamp(0.0, 1.0),
              ),
              duration: still ? Duration.zero : ElevenV2TimeWarnMotion.period,
              builder: (context, fraction, _) => CustomPaint(
                painter: _TimerPainter(
                  fraction: fraction,
                  seat: seat,
                  round: state.round,
                  seconds: ElevenV2TimeWarnMotion.isWarning(left)
                      ? seconds
                      : null,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---- 종이 표 ----
  Widget _seated(int seat, Rect rect, Widget child, {Key? key}) {
    final size = ElevenDeskLayout.size;
    final placed = seat == 0
        ? rect
        : Rect.fromLTWH(
            size.width - rect.right,
            size.height - rect.bottom,
            rect.width,
            rect.height,
          );
    return Positioned.fromRect(
      key: key,
      rect: placed,
      child: RotatedBox(quarterTurns: seat == 0 ? 0 : 2, child: child),
    );
  }

  Widget _paper(int seat, double width, Widget child, {Key? key}) => _seated(
    seat,
    Rect.fromLTWH(
      ElevenDeskLayout.ticketRight - width,
      ElevenDeskLayout.ticketCenterY - ElevenDeskLayout.ticketHeight / 2,
      width,
      ElevenDeskLayout.ticketHeight,
    ),
    key: key,
    Transform.rotate(
      angle: ElevenDeskLayout.ticketTilt,
      child: CustomPaint(
        painter: const ElevenTicketPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    ),
  );

  Widget _ticket(ElevenDeskState state, int seat) => _paper(
    seat,
    ElevenDeskLayout.ticketWidth,
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          ElevenScreenCopy.remainingTiles,
          style: ElevenNoirText.body(
            ElevenDeskLayout.ticketText,
            weight: FontWeight.w900,
            color: ElevenDeskColors.inkOnCream,
          ),
        ),
        for (final color in ElevenTileColor.values) ...[
          const SizedBox(width: ElevenDeskLayout.ticketGap + 6),
          Row(
            key: ValueKey('eleven-rem-$seat-${color.name}'),
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.fromSize(
                size: ElevenDeskLayout.ticketSwatch,
                child: CustomPaint(painter: _SwatchPainter(color)),
              ),
              const SizedBox(width: ElevenDeskLayout.ticketGap),
              Text(
                '${_left(state, 1 - seat, color)}',
                style: ElevenNoirText.number(
                  ElevenDeskLayout.ticketNumber,
                  color: ElevenDeskColors.inkOnCream,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ],
    ),
    key: ValueKey('eleven-ticket-$seat'),
  );

  /// '상대 남은 타일' 표가 보일 때의 상태입니다. 판이 새겨진 뒤부터 끝날 때 쓸리기 전까지입니다.
  static ElevenDeskState? _ticketState(
    ElevenDeskShow show,
    ElevenDeskState state,
  ) => switch (show.beat?.kind) {
    ElevenDeskBeatKind.toBoard =>
      show.beatTime > ElevenDeskMotion.toBoardClear ? show.beat!.after : null,
    ElevenDeskBeatKind.end =>
      show.beatTime < ElevenDeskMotion.endHold ? state : null,
    // 낸 카드가 자리에 놓이는 순간 남은 수가 줄어든다.
    ElevenDeskBeatKind.push =>
      show.beatTime >= show.beat!.slamAt ? show.beat!.after : state,
    _ => state.mode == ElevenDeskMode.board ? state : null,
  };

  /// [seat]이 아직 내지 않은 [color] 타일 수입니다. 공개된 색만 셉니다.
  static int _left(ElevenDeskState state, int seat, ElevenTileColor color) {
    var used = state.colors[seat] == color ? 1 : 0;
    for (final MapEntry(key: round, value: entry) in state.history.entries) {
      if (round < state.round && entry.colors[seat] == color) used++;
    }
    return ((color == ElevenTileColor.black ? 6 : 5) - used).clamp(0, 6);
  }

  /// 기다리는 사람 앞에는 종이를 두지 않습니다.
  Widget? _drawTicket(ElevenDeskShow show, ElevenDeskState state, int seat) {
    final winner = state.drawWinner;
    final revealing = show.beat?.kind == ElevenDeskBeatKind.reveal;
    final decided =
        winner ??
        (revealing && show.beatTime > ElevenDeskMotion.revealStamp
            ? show.beat!.after.drawWinner
            : null);
    final text = decided != null
        ? decided == seat
              ? ElevenScreenCopy.ticketIAmFirst
              : ElevenScreenCopy.ticketOtherIsFirst
        : revealing || state.picks.every((pick) => pick != null)
        ? ElevenScreenCopy.ticketHighFirst
        : state.light.lights(seat)
        ? ElevenScreenCopy.ticketPick
        : null;
    if (text == null) return null;
    final style = ElevenNoirText.body(
      ElevenDeskLayout.ticketText,
      weight: FontWeight.w900,
      color: ElevenDeskColors.inkOnCream,
    );
    return _paper(
      seat,
      ElevenInk.measure(text, style).width + ElevenDeskLayout.drawTicketPadding,
      Text(text, style: style),
      key: ValueKey('eleven-draw-ticket-$seat'),
    );
  }

  // ---- 뽑기 칸 ----
  List<Widget> _drawSlots(ElevenDeskShow show, ElevenDeskState state) {
    final draw = widget.game.public.draw;
    // 앞사람 카드가 자리에 놓이기 전에 또 눌러 다음 사람 것을 대신 뽑지 않게 한다.
    final open =
        !show.playing &&
        widget.game.public.phase == 'drawPick' &&
        draw?.nextPickerUid != null;
    return [
      for (var slot = 0; slot < elevenDrawSlotCount; slot++)
        if (!state.picks.contains(slot))
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: elevenDeckCenter(slot),
              width: ElevenDeskLayout.deckPitch,
              height: ElevenDeskLayout.deckTile.height + 24,
            ),
            child: MosiPressable(
              key: ValueKey('eleven-draw-slot-$slot'),
              semanticLabel: ElevenScreenCopy.drawCard(slot + 1),
              onPressed: open && draw!.canPick(slot)
                  ? () => widget.onPick(slot)
                  : null,
              builder: (context, pressed) => const SizedBox.expand(),
            ),
          ),
    ];
  }

  // ---- 화면 낭독용 전적 ----
  List<Widget> _readout(ElevenDeskState state) => [
    for (final MapEntry(key: round, value: entry) in state.history.entries)
      if (round < state.round)
        for (var seat = 0; seat < 2; seat++)
          _seated(
            seat,
            Rect.fromCenter(
              center: Offset(
                seat == 0
                    ? elevenColumnX(round, state.round.toDouble())
                    : ElevenDeskLayout.size.width -
                          elevenColumnX(round, state.round.toDouble()),
                ElevenDeskLayout.smallY + 30,
              ),
              width: ElevenDeskLayout.smallCell,
              height: 170,
            ),
            Semantics(
              label: ElevenScreenCopy.historySemantics(
                round,
                entry.colors[seat] == ElevenTileColor.black
                    ? ElevenScreenCopy.black
                    : ElevenScreenCopy.white,
                entry.winnerSeat == null
                    ? ElevenScreenCopy.resultDraw
                    : entry.winnerSeat == seat
                    ? ElevenScreenCopy.resultWin
                    : ElevenScreenCopy.resultLose,
              ),
              child: const SizedBox.expand(),
            ),
            key: ValueKey('eleven-history-$round-$seat'),
          ),
  ];

  // ---- 종료 ----
  List<Widget> _finish(ElevenDeskShow show) {
    final beat = show.beat;
    final ready =
        beat == null ||
        (beat.kind == ElevenDeskBeatKind.end &&
            show.beatTime >
                ElevenDeskMotion.endHold + ElevenDeskMotion.endButtons);
    if (!ready) return const [];
    final target = _target;
    return [
      Positioned.fill(
        child: IgnorePointer(
          child: UsageTelemetryView.result(
            gameId: 'eleven',
            instance: widget.game.public.startedAt,
            child: const SizedBox.expand(key: ValueKey('eleven-final-stage')),
          ),
        ),
      ),
      for (final seat in [1, 0]) ...[
        _seated(
          seat,
          const Rect.fromLTWH(397, 430, 400, 210),
          Semantics(
            label: ElevenScreenCopy.finalSemantics(
              target.winnerSeat == null
                  ? ElevenScreenCopy.gameDraw
                  : target.winnerSeat == seat
                  ? ElevenScreenCopy.resultBannerWin
                  : ElevenScreenCopy.resultBannerLose,
              target.scores[seat],
              target.scores[1 - seat],
            ),
            child: const SizedBox.expand(),
          ),
          key: ValueKey('eleven-final-score-$seat'),
        ),
        _seated(
          seat,
          Rect.fromLTRB(
            760,
            ElevenDeskLayout.size.height - 100,
            ElevenDeskLayout.size.width - ElevenDeskLayout.endButtonsRight,
            ElevenDeskLayout.size.height - ElevenDeskLayout.endButtonsBottom,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _endButton(
                ElevenScreenCopy.restart,
                ElevenNoirIconKind.restart,
                widget.onRestart,
                width: ElevenDeskLayout.endRestartWidth,
                background: ElevenDeskColors.stampRed,
                foreground: ElevenDeskColors.glove,
                key: ValueKey('eleven-final-restart-$seat'),
              ),
              const SizedBox(width: 12),
              _endButton(
                ElevenScreenCopy.home,
                ElevenNoirIconKind.home,
                widget.onHome,
                width: ElevenDeskLayout.endHomeWidth,
                background: ElevenNoirColors.cream,
                foreground: ElevenNoirColors.ink,
                key: ValueKey('eleven-final-home-$seat'),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _endButton(
    String label,
    ElevenNoirIconKind icon,
    VoidCallback action, {
    required double width,
    required Color background,
    required Color foreground,
    required Key key,
  }) => MosiSurfaceButton(
    key: key,
    onPressed: widget.leaving ? null : action,
    semanticLabel: label,
    width: width,
    height: ElevenDeskLayout.endButtonHeight,
    radius: 16,
    borderWidth: ElevenNoirBorder.regular,
    shadowDepth: 5,
    shadowStraightDown: true,
    background: background,
    borderColor: ElevenNoirColors.ink,
    shadowColor: ElevenNoirColors.ink,
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevenNoirIcon(icon, size: 28, strokeWidth: 2.6, color: foreground),
            const SizedBox(width: 9),
            Text(
              label,
              style: ElevenNoirText.body(
                24,
                weight: FontWeight.w900,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  // ---- 메뉴 ----
  /// 룰북·설정 버튼은 고정 시안이 아니라 실제 화면의 오른쪽 위에 붙입니다.
  /// 기기 화면 비율이 1194:834와 다르면 시안 둘레에 여백이 생기는데, 시안 안에
  /// 두면 버튼이 그 여백만큼 안쪽으로 밀려 보입니다.
  Widget _screenMenu(double scale) => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.all(24 * scale),
        child: SizedBox(
          key: const ValueKey('eleven-tablet-menu'),
          width: 136 * scale,
          height: 64 * scale,
          child: FittedBox(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _menuButton(
                  ElevenNoirIconKind.rules,
                  ElevenScreenCopy.menuRules,
                  widget.onRules,
                ),
                const SizedBox(width: 12),
                _menuButton(
                  ElevenNoirIconKind.settings,
                  ElevenScreenCopy.menuSettings,
                  widget.onSettings,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _menuButton(
    ElevenNoirIconKind icon,
    String label,
    VoidCallback action,
  ) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: MosiSurfaceButton(
      onPressed: action,
      semanticLabel: label,
      width: ElevenDeskLayout.menuButton.width,
      height: ElevenDeskLayout.menuButton.height,
      radius: 16,
      borderWidth: ElevenNoirBorder.regular,
      shadowDepth: 4,
      shadowStraightDown: true,
      background: ElevenNoirColors.cream,
      borderColor: ElevenNoirColors.ink,
      shadowColor: ElevenNoirColors.ink,
      child: Center(child: ElevenNoirIcon.tablet(icon)),
    ),
  );

  /// 고정 시안이 화면에 맞춰 줄거나 늘어난 배율입니다. 버튼 크기를 판과 같게 맞춥니다.
  static double _designScale(BoxConstraints constraints) {
    final scale = math.min(
      constraints.maxWidth / ElevenDeskLayout.size.width,
      constraints.maxHeight / ElevenDeskLayout.size.height,
    );
    return scale.isFinite && scale > 0 ? scale : 1;
  }

  /// 화면 비율이 1194:834와 달라 시안 둘레에 생기는 여백(시안 좌표 단위, 한쪽 기준).
  /// 상판은 이만큼 시안 밖으로 늘려 화면 끝까지 그립니다.
  static EdgeInsets _designBleed(BoxConstraints constraints) {
    final scale = _designScale(constraints);
    double side(double screen, double design) {
      final extra = (screen / scale - design) / 2;
      return extra.isFinite && extra > 0 ? extra : 0;
    }

    return EdgeInsets.symmetric(
      horizontal: side(constraints.maxWidth, ElevenDeskLayout.size.width),
      vertical: side(constraints.maxHeight, ElevenDeskLayout.size.height),
    );
  }
}

/// 큰 칸의 점선과 라운드 숫자(10초부터는 남은 초), 12시에서 줄어드는 빨간 선입니다.
class _TimerPainter extends CustomPainter {
  const _TimerPainter({
    required this.fraction,
    required this.seat,
    required this.round,
    required this.seconds,
  });

  final double fraction;
  final int seat;
  final int round;
  final int? seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final turn = seat == 0 ? 0.0 : math.pi;
    final left = seconds;
    if (left == null) {
      paintElevenSlot(
        canvas,
        center,
        big: 1,
        label: '$round',
        ink: ElevenDeskColors.inkOnCream,
        rotation: turn,
      );
    } else {
      ElevenInk.text(
        canvas,
        '$left',
        center,
        ElevenNoirText.number(98, color: ElevenDeskColors.stampRed, height: 1),
        rotation: turn,
        maxWidth: size.width * .72,
      );
    }
    canvas
      ..translate(center.dx, center.dy)
      ..rotate(turn)
      ..translate(-center.dx, -center.dy);
    final box = (Offset.zero & size).deflate(ElevenDeskLayout.timerWidth / 2);
    const r = Radius.circular(ElevenDeskLayout.timerRadius);
    final path = Path()
      ..moveTo(box.center.dx, box.top)
      ..lineTo(box.right - r.x, box.top)
      ..arcToPoint(Offset(box.right, box.top + r.y), radius: r)
      ..lineTo(box.right, box.bottom - r.y)
      ..arcToPoint(Offset(box.right - r.x, box.bottom), radius: r)
      ..lineTo(box.left + r.x, box.bottom)
      ..arcToPoint(Offset(box.left, box.bottom - r.y), radius: r)
      ..lineTo(box.left, box.top + r.y)
      ..arcToPoint(Offset(box.left + r.x, box.top), radius: r)
      ..close();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ElevenDeskLayout.timerWidth
      ..color = ElevenDeskColors.inkOnCream.withValues(alpha: .14);
    canvas.drawPath(path, line);
    if (fraction <= 0) return;
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * fraction),
      line
        ..strokeCap = StrokeCap.round
        ..color = ElevenDeskColors.ring,
    );
  }

  @override
  bool shouldRepaint(_TimerPainter old) =>
      old.fraction != fraction ||
      old.seat != seat ||
      old.round != round ||
      old.seconds != seconds;
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.color);

  final ElevenTileColor color;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(5),
    );
    final black = color == ElevenTileColor.black;
    canvas
      ..drawRRect(
        shape,
        Paint()
          ..color = black ? ElevenDeskColors.blackFace : ElevenDeskColors.glove,
      )
      ..drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ElevenDeskColors.inkOnCream,
      );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.color != color;
}
