/// 무거운 13 휴대폰 조율판.
///
/// 서버 상태와 지금 시각으로 보여 줄 장면([HeavyPhoneStage])을 고르고 화면을 연결합니다.
/// 고르기·놓기·지켜보기 화면은 `widgets/`에 있습니다.
library;

import 'package:game_heavy_thirteen/shared/widgets/rule_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/phone/providers/game_stage.dart';
import 'package:game_heavy_thirteen/phone/widgets/pick_view.dart';
import 'package:game_heavy_thirteen/phone/widgets/place_view.dart';
import 'package:game_heavy_thirteen/phone/widgets/porter_cards.dart';
import 'package:game_heavy_thirteen/phone/widgets/watch_view.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_kit/phone/widgets/show_canvas.dart';
import 'package:game_kit/phone/widgets/show_frame.dart';
import 'package:game_kit/session/server_moment_builder.dart';

class HeavyPhoneGame extends StatelessWidget {
  const HeavyPhoneGame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.onExitRoom,
  });

  final HeavyCommands commands;
  final String roomCode;
  final Future<bool> Function() onExitRoom;

  @override
  Widget build(BuildContext context) => ShowPhoneFrame(
    commands: commands,
    roomCode: roomCode,
    onExitRoom: onExitRoom,
    background: HeavyColors.phone,
    indicator: HeavyColors.gold,
    builder: (_, scope) => HeavyPhoneBoard(
      view: HeavyView.fromPublic(scope.session.publicState),
      hand: HeavyHand.fromPrivate(scope.session.privateState),
      uid: scope.uid,
      busy: scope.busy,
      onPick: (pick) => scope.send(HeavyCommands.submitPick, {
        'stone': pick.stone,
        'chip': pick.chip.name,
      }),
      onPlace: (porter) =>
          scope.send(HeavyCommands.placeStone, {'porter': ?porter?.name}),
      onPass: () => scope.send(HeavyCommands.passTurn),
      onExit: scope.exit,
    ),
  );
}

/// 서버와 상관없이 값만으로 그리는 휴대폰 화면입니다. 미리보기와 테스트도 이것을 씁니다.
class HeavyPhoneBoard extends StatefulWidget {
  const HeavyPhoneBoard({
    super.key,
    required this.view,
    required this.hand,
    required this.uid,
    required this.busy,
    required this.onPick,
    required this.onPlace,
    required this.onPass,
    required this.onExit,
  });

  final HeavyView view;
  final HeavyHand hand;
  final String uid;
  final bool busy;
  final Future<bool> Function(HeavyPick pick) onPick;

  /// 무지개 칩일 때만 짐꾼을 넘깁니다.
  final Future<bool> Function(Porter? porter) onPlace;
  final Future<bool> Function() onPass;
  final void Function(Offset origin, String? characterId) onExit;

  @override
  State<HeavyPhoneBoard> createState() => _HeavyPhoneBoardState();
}

class _HeavyPhoneBoardState extends State<HeavyPhoneBoard> {
  int? _stone;
  HeavyChip? _chip;

  /// 무지개 칩으로 고른 짐꾼입니다.
  Porter? _porter;

  /// 서버 확인 전에 미리 '골랐어요'로 바꿔 보여 주는 값입니다. 전송이 실패하면 비웁니다.
  HeavyPick? _sent;
  int _round = 0;
  HeavyPhoneStage? _stage;

  @override
  void didUpdateWidget(HeavyPhoneBoard old) {
    super.didUpdateWidget(old);
    if (_round == _roundKey) return;
    _round = _roundKey;
    _stone = _chip = _porter = null;
    _sent = null;
  }

  int get _roundKey => Object.hash(widget.view.startedAt, widget.view.round);

  /// 내 차례가 열리거나 내가 가라앉힌 순간 진동으로 알립니다.
  void _onStage(HeavyPhoneStage stage) {
    if (_stage == stage) return;
    final first = _stage == null;
    _stage = stage;
    if (first) return;
    if (stage == HeavyPhoneStage.place) HapticFeedback.mediumImpact();
    if (stage == HeavyPhoneStage.sunk &&
        widget.view.lastPlacement?.uid == widget.uid) {
      HapticFeedback.heavyImpact();
    }
  }

  Future<void> _submit() async {
    final stone = _stone, chip = _chip;
    if (stone == null || chip == null || _sent != null) return;
    setState(() => _sent = HeavyPick(stone, chip));
    final ok = await widget.onPick(_sent!);
    if (!ok && mounted) setState(() => _sent = null);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view, me = view.player(widget.uid);
    final mine = widget.hand.pick ?? _sent;
    return ServerMomentBuilder(
      moments: [
        view.deadline.opensAt,
        if (view.lastPlacement case final placement?) ...[
          placement.landedAt,
          placement.settledAt,
        ],
      ],
      builder: (context, now) {
        final stage = resolveHeavyPhoneStage(
          view: view,
          uid: widget.uid,
          picked: mine != null,
          now: now,
        );
        _onStage(stage);
        final sunkByMe =
            stage == HeavyPhoneStage.sunk &&
            view.lastPlacement?.uid == widget.uid;
        final won =
            stage == HeavyPhoneStage.result && view.winnerUid == widget.uid;
        final placing = stage == HeavyPhoneStage.place;
        final pick = placing
            ? view.picks[widget.uid]
            : stage == HeavyPhoneStage.pick && _stone != null && _chip != null
            ? HeavyPick(_stone!, _chip!)
            : null;
        final spot = placing
            ? pick?.chip.porter ?? _porter
            : stage == HeavyPhoneStage.pick
            ? _chip?.porter
            : null;
        final cards =
            stage != HeavyPhoneStage.intro && stage != HeavyPhoneStage.result;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          color: sunkByMe
              ? HeavyColors.phoneSunk
              : won
              ? HeavyColors.phoneWin
              : HeavyColors.phone,
          child: CustomPaint(
            painter: const _RipplePainter(),
            child: ShowPhoneCanvas(
              builder: (context, size) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ShowPhoneHeader(
                      characterId: me?.characterId,
                      nickname: me?.nickname ?? '',
                      style: HeavyStyle.header,
                      expiresAt: view.deadlineAt == 0 ? null : view.deadlineAt,
                      totalSeconds: view.deadline.limit.inSeconds,
                      showTimer:
                          stage == HeavyPhoneStage.pick ||
                          stage == HeavyPhoneStage.place,
                      warnsTimeUp: true,
                      rules: (_) => const HeavyPhoneRules(),
                      onExit: view.finished
                          ? null
                          : (origin) => widget.onExit(origin, me?.characterId),
                    ),
                    if (cards) ...[
                      const SizedBox(height: 12),
                      _RoundLine(
                        round: view.round,
                        penalty: view.penaltyOf(widget.uid),
                      ),
                      const SizedBox(height: 8),
                      PorterCards(
                        view: view,
                        spot: spot,
                        adding: pick?.stone ?? _pickingStone(stage),
                        onPick: placing && pick?.chip == HeavyChip.rainbow
                            ? (porter) => setState(() => _porter = porter)
                            : null,
                      ),
                    ],
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: MosiMotion.swap,
                        child: KeyedSubtree(
                          key: ValueKey(_keyOf(stage, view)),
                          child: _body(stage, view, mine, spot),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  int? _pickingStone(HeavyPhoneStage stage) =>
      stage == HeavyPhoneStage.pick ? _stone : null;

  String _keyOf(HeavyPhoneStage stage, HeavyView view) => switch (stage) {
    HeavyPhoneStage.turn => '$stage-${view.turnUid}-${view.passedUids.length}',
    HeavyPhoneStage.sunk ||
    HeavyPhoneStage.placed => '$stage-${view.lastPlacement?.createdAt}',
    _ => '$stage-${view.round}',
  };

  Widget _body(
    HeavyPhoneStage stage,
    HeavyView view,
    HeavyPick? mine,
    Porter? spot,
  ) => switch (stage) {
    HeavyPhoneStage.pick => HeavyPickView(
      hand: widget.hand,
      view: view,
      stone: _stone,
      chip: _chip,
      busy: widget.busy,
      onStone: (stone) => setState(() => _stone = stone),
      onChip: (chip) => setState(() => _chip = chip),
      onSubmit: _submit,
    ),
    HeavyPhoneStage.place => HeavyPlaceView(
      view: view,
      pick: view.picks[widget.uid]!,
      spot: spot,
      busy: widget.busy,
      onPlace: () => widget.onPlace(
        view.picks[widget.uid]!.chip == HeavyChip.rainbow ? spot : null,
      ),
      onPass: view.canPass ? widget.onPass : null,
    ),
    _ => HeavyWatchView(stage: stage, view: view, uid: widget.uid, mine: mine),
  };
}

class _RoundLine extends StatelessWidget {
  const _RoundLine({required this.round, required this.penalty});
  final int round;
  final int penalty;

  @override
  Widget build(BuildContext context) {
    final style = MosiFonts.sans(
      size: 16,
      weight: FontWeight.w700,
      color: HeavyColors.cream,
    );
    return Row(
      children: [
        MosiText(HeavyCopy.roundOf(round), style: style),
        const Spacer(),
        MosiText(HeavyCopy.myPenalty, style: style),
        const SizedBox(width: 7),
        Container(
          height: 28,
          constraints: const BoxConstraints(minWidth: 28),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: HeavyColors.red,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            widthFactor: 1,
            child: MosiText(
              '$penalty',
              style: style.copyWith(
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 바탕에 흐리게 깔린 물결입니다(390×844 좌표).
class _RipplePainter extends CustomPainter {
  const _RipplePainter();

  static const _waves = [
    (-10.0, 250.0, 2),
    (250.0, 300.0, 3),
    (40.0, 470.0, 2),
    (230.0, 560.0, 2),
    (-20.0, 690.0, 3),
    (260.0, 760.0, 2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 390, size.height / 844);
    final path = Path();
    for (final (x, y, count) in _waves) {
      path.moveTo(x, y);
      for (var i = 0; i < count; i++) {
        final up = i.isEven ? -16.0 : 16.0;
        path.relativeQuadraticBezierTo(24, up, 48, 0);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .07),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => false;
}
