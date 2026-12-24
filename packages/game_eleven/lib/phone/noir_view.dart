import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/phone/widgets/turn_timer_chip.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_dashed_box.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';

/// The 844×390 design surface, scaled as a whole for smaller landscape phones.
class ElevenPhoneNoirView extends StatelessWidget {
  static const _submittedTileSpec = ElevenTileSpec(
    size: Size(110, 146),
    radius: 16,
    numberSize: 56,
    innerInset: 5,
    innerRadius: ElevenNoirRadius.tileInner,
    dotRadius: 1.5,
    dotAnchor: Offset(8, 12),
  );
  static const _drawDecorTileSpec = ElevenTileSpec(
    size: Size(58, 78),
    radius: ElevenNoirRadius.tile,
    numberSize: 0,
    shadow: [BoxShadow(color: ElevenV2Colors.decorDrop, offset: Offset(0, 5))],
  );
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
    this.turnProgress = 1,
    this.selectionProgress = 1,
    this.endProgress = 1,
  });

  final ElevenGameState game;
  final String uid;
  final ElevenPhoneScreen screen;
  final ElevenPhoneStage stage;
  final int? selected;
  final bool submitting;
  final ValueChanged<int> onSelect;
  final VoidCallback onSubmit;
  final VoidCallback onExit;
  final VoidCallback onRules;
  final double turnProgress;
  final double selectionProgress;
  final double endProgress;

  @override
  Widget build(BuildContext context) {
    final pub = game.public;
    final opponentUid = pub.players.keys.firstWhere(
      (id) => id != uid,
      orElse: () => '',
    );
    final mySeat = pub.players[uid]?.seatIndex ?? 0;
    final myScore = pub.scores[uid] ?? 0;
    final theirScore = pub.scores[opponentUid] ?? 0;
    final status = _status();
    final isEnd =
        screen == ElevenPhoneScreen.p08Winner ||
        screen == ElevenPhoneScreen.p09Loser ||
        screen == ElevenPhoneScreen.p10Draw;
    final isTurnStage =
        pub.phase == 'firstSubmit' || pub.phase == 'secondSubmit';
    final turnColor = pub.turnUid == uid
        ? ElevenV2Colors.turnCream
        : ElevenV2Colors.turnInk;
    final turnBackground = Color.lerp(
      pub.turnUid == uid ? ElevenV2Colors.turnInk : ElevenV2Colors.turnCream,
      turnColor,
      MediaQuery.disableAnimationsOf(context) ? 1 : turnProgress,
    )!;
    return LayoutBuilder(
      builder: (context, constraints) => ColoredBox(
        color: isTurnStage && !isEnd
            ? turnBackground
            : MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.darkSurface, ElevenNoirColors.table),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 844,
              height: 390,
              child: ElevenNoirStage(
                child: Stack(
                  children: [
                    if (isTurnStage && !isEnd)
                      Positioned.fill(child: ColoredBox(color: turnBackground)),
                    // 게임 종료 화면(P08·P09·P10)은 시안대로 상단 줄(점수 칩·?·나가기)이
                    // 없습니다. 휴대폰은 결과 화면에서 스스로 나가지 않는 것이 다른
                    // 게임과 같은 정책입니다(#365).
                    if (!isEnd)
                      _topBar(
                        mySeat: mySeat,
                        opponentUid: opponentUid,
                        myScore: myScore,
                        theirScore: theirScore,
                        status: status,
                        reducedMotion: MediaQuery.disableAnimationsOf(context),
                      ),
                    if (screen == ElevenPhoneScreen.p10Draw) ...[
                      ..._drawConfetti(mosiTheme: MosiColorTheme.of(context)),
                      _drawEnd(
                        myScore,
                        theirScore,
                        opponentUid,
                        mosiTheme: MosiColorTheme.of(context),
                      ),
                    ] else if (isEnd)
                      _winner(
                        pub.winnerUid,
                        myScore,
                        theirScore,
                        MediaQuery.disableAnimationsOf(context),
                        mosiTheme: MosiColorTheme.of(context),
                      )
                    else if (_isGuide)
                      _guide(
                        myScore,
                        theirScore,
                        mosiTheme: MosiColorTheme.of(context),
                      )
                    else
                      ..._playArea(
                        MediaQuery.disableAnimationsOf(context),
                        mosiTheme: MosiColorTheme.of(context),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _isGuide => switch (screen) {
    ElevenPhoneScreen.p01DrawWait ||
    ElevenPhoneScreen.g1DrawMyTurn ||
    ElevenPhoneScreen.g2DrawOtherFirst ||
    ElevenPhoneScreen.g3DrawPicked ||
    ElevenPhoneScreen.g4DrawResultFirst ||
    ElevenPhoneScreen.g5DrawResultSecond ||
    ElevenPhoneScreen.g6RoundResultWait ||
    ElevenPhoneScreen.g7EarlyEnd => true,
    _ => false,
  };

  bool get _myTurn => switch (screen) {
    ElevenPhoneScreen.p02FirstChoosing ||
    ElevenPhoneScreen.p03SecondPreselect ||
    ElevenPhoneScreen.p04FirstSubmitted ||
    ElevenPhoneScreen.p05SecondChoosing ||
    ElevenPhoneScreen.p07LastTile => game.public.turnUid == uid,
    ElevenPhoneScreen.p01DrawWait ||
    ElevenPhoneScreen.g1DrawMyTurn ||
    ElevenPhoneScreen.g4DrawResultFirst => true,
    ElevenPhoneScreen.g7EarlyEnd => true,
    _ => false,
  };

  (String, String) _status() {
    final round = game.public.round;
    return switch (screen) {
      ElevenPhoneScreen.p01DrawWait || ElevenPhoneScreen.g1DrawMyTurn => (
        ElevenScreenCopy.tagFirstDraw,
        ElevenScreenCopy.drawStatusPick,
      ),
      ElevenPhoneScreen.g2DrawOtherFirst => (
        ElevenScreenCopy.tagFirstDraw,
        ElevenScreenCopy.drawOtherFirst,
      ),
      ElevenPhoneScreen.g3DrawPicked => (
        ElevenScreenCopy.tagFirstDraw,
        ElevenScreenCopy.drawPickedWaiting,
      ),
      ElevenPhoneScreen.g4DrawResultFirst => (
        ElevenScreenCopy.tagFirstDraw,
        ElevenScreenCopy.drawIAmFirst,
      ),
      ElevenPhoneScreen.g5DrawResultSecond => (
        ElevenScreenCopy.tagFirstDraw,
        ElevenScreenCopy.drawOtherIsFirst,
      ),
      ElevenPhoneScreen.p02FirstChoosing => (
        ElevenScreenCopy.tagFirst(round),
        ElevenScreenCopy.firstChoose,
      ),
      ElevenPhoneScreen.p03SecondPreselect => (
        ElevenScreenCopy.tagSecond(round),
        ElevenScreenCopy.otherTurnWait,
      ),
      ElevenPhoneScreen.p04FirstSubmitted => (
        ElevenScreenCopy.tagSecondTurn(round),
        ElevenScreenCopy.opponentChoosing,
      ),
      ElevenPhoneScreen.p05SecondChoosing => (
        ElevenScreenCopy.tagSecond(round),
        ElevenScreenCopy.secondChoose,
      ),
      ElevenPhoneScreen.p06AutoSubmitted => (
        ElevenScreenCopy.tagTimeout(round),
        ElevenScreenCopy.autoSubmittedStatus,
      ),
      ElevenPhoneScreen.p07LastTile => (
        game.public.firstUid == uid
            ? ElevenScreenCopy.tagFirst(round)
            : ElevenScreenCopy.tagSecond(round),
        ElevenScreenCopy.lastTileStatus,
      ),
      ElevenPhoneScreen.g6RoundResultWait => (
        ElevenScreenCopy.tagRoundResult(round),
        ElevenScreenCopy.resultChecking,
      ),
      ElevenPhoneScreen.g7EarlyEnd => (
        ElevenScreenCopy.tagEarlyEnd,
        ElevenScreenCopy.gameOver,
      ),
      _ => ('', ''),
    };
  }

  Widget _card({
    required double radius,
    required Widget child,
    Color? color,
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Container(
    decoration: BoxDecoration(
      color:
          color ??
          mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream),
      border: Border.all(
        color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
        width: ElevenNoirBorder.regular,
      ),
      borderRadius: BorderRadius.circular(radius),
      boxShadow: ElevenNoirShadow.regular,
    ),
    child: child,
  );

  /// 원형 표식 안에 방에서 고른 캐릭터 얼굴을 그린다(2026-11-29 하준 요청).
  /// 캐릭터 값이 없을 때만 좌석 글자(A/B)를 표시한다.
  Widget _avatarFace(
    String characterId,
    String seatLetter,
    double size,
    TextStyle letterStyle,
  ) => characterId.isEmpty
      ? Text(seatLetter, style: letterStyle)
      : ClipOval(
          child: MosiFace(
            key: ValueKey('eleven-avatar-$characterId'),
            characterId: characterId,
            size: size,
          ),
        );

  /// 상단 줄(시안 P05-W): [점수 칩] [상태 칩 flex:1] [?] [나가기], 간격 14.
  /// 결과 화면(P08–P10)에는 상단 줄이 없다.
  Widget _topBar({
    required int mySeat,
    required String opponentUid,
    required int myScore,
    required int theirScore,
    required (String, String) status,
    required bool reducedMotion,
  }) {
    final players = game.public.players;
    final opponentSeat = players[opponentUid]?.seatIndex ?? 1 - mySeat;
    return Positioned(
      left: ElevenNoirSpacing.topBarInset.left,
      right: ElevenNoirSpacing.topBarInset.right,
      top: ElevenNoirSpacing.topBarInset.top,
      height: ElevenNoirSpacing.topBarHeight,
      child: Row(
        children: [
          _scoreChip(
            mine: myScore,
            theirs: theirScore,
            myCharacterId: players[uid]?.characterId ?? '',
            mySeat: mySeat,
            opponentCharacterId: players[opponentUid]?.characterId ?? '',
            opponentSeat: opponentSeat,
          ),
          const SizedBox(width: ElevenNoirSpacing.topBarGap),
          Expanded(
            child: Transform.translate(
              offset: Offset(reducedMotion ? 0 : _shakeX, 0),
              child: ElevenPhoneStatusChip(
                tag: status.$1,
                message: status.$2,
                color: _turnColor,
                textColor: _turnTextColor,
                timer: _timerChip(),
              ),
            ),
          ),
          const SizedBox(width: ElevenNoirSpacing.topBarGap),
          _menuButton(true, ElevenScreenCopy.rules, onRules),
          const SizedBox(width: ElevenNoirSpacing.topBarGap),
          _menuButton(false, ElevenCopy.toLobby, onExit),
        ],
      ),
    );
  }

  /// 점수 칩: [내 아바타] [내점수 : 상대점수] [상대 아바타]. “나” 글자는 쓰지 않는다.
  Widget _scoreChip({
    required int mine,
    required int theirs,
    required String myCharacterId,
    required int mySeat,
    required String opponentCharacterId,
    required int opponentSeat,
  }) => Semantics(
    key: const ValueKey('eleven-phone-score-chip'),
    container: true,
    label: ElevenScreenCopy.scoreLabel(mine, theirs),
    child: ExcludeSemantics(
      child: SizedBox(
        height: ElevenNoirSpacing.chipHeight,
        child: _card(
          radius: ElevenNoirRadius.chip,
          child: Padding(
            padding: ElevenNoirSpacing.playerChipPadding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _scoreAvatar(
                  key: const ValueKey('eleven-phone-avatar-me'),
                  characterId: myCharacterId,
                  seat: mySeat,
                  background: ElevenNoirColors.avatarCream,
                  letterColor: ElevenNoirColors.ink,
                ),
                const SizedBox(width: ElevenNoirSpacing.playerChipGap),
                Text('$mine : $theirs', style: ElevenNoirText.topBarScore()),
                const SizedBox(width: ElevenNoirSpacing.playerChipGap),
                _scoreAvatar(
                  key: const ValueKey('eleven-phone-avatar-opponent'),
                  characterId: opponentCharacterId,
                  seat: opponentSeat,
                  background: ElevenNoirColors.opponentAvatar,
                  letterColor: ElevenNoirColors.cream,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _scoreAvatar({
    required Key key,
    required String characterId,
    required int seat,
    required Color background,
    required Color letterColor,
  }) => Container(
    key: key,
    width: ElevenNoirSpacing.avatarSize,
    height: ElevenNoirSpacing.avatarSize,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background,
      shape: BoxShape.circle,
      border: Border.all(
        color: ElevenNoirColors.ink,
        width: ElevenNoirBorder.thin,
      ),
    ),
    child: _avatarFace(
      characterId,
      seat == 0 ? 'A' : 'B',
      ElevenNoirSpacing.avatarFaceSize,
      ElevenNoirText.avatar().copyWith(color: letterColor),
    ),
  );

  /// 상태 칩 오른쪽 타이머 칩(#291). 내가 낼 차례(canSubmit)이고 마감 시각이 있을 때만
  /// 그린다. 남은 10초부터 칩 맥박과 P05-W 화면 번쩍임이 태블릿 링과 같은 초에 켜진다.
  Widget? _timerChip() {
    if (!(stage.canSubmit && game.public.turnDeadlineAt != null)) return null;
    return ElevenPhoneTurnTimerChip(
      turnDeadlineAt: game.public.turnDeadlineAt,
      visible: true,
    );
  }

  double get _turnColorFraction {
    if (!_myTurn) return 0;
    return turnProgress.clamp(0.0, 1.0);
  }

  Color get _turnColor => Color.lerp(
    ElevenNoirColors.cream,
    ElevenNoirColors.red,
    _turnColorFraction,
  )!;

  Color get _turnTextColor => Color.lerp(
    ElevenNoirColors.ink,
    ElevenNoirColors.cream,
    _turnColorFraction,
  )!;

  double get _shakeX {
    if (turnProgress >= 1 || turnProgress <= 0) return 0;
    final t = turnProgress;
    if (t < .2) return -ElevenV2TurnMotion.phoneShakeOffset * t / .2;
    if (t < .4) return ElevenV2TurnMotion.phoneShakeOffset * (t - .3) / .1;
    if (t < .6) return -ElevenV2TurnMotion.phoneShakeOffset * (t - .5) / .1;
    return 0;
  }

  Widget _menuButton(bool rules, String label, VoidCallback callback) =>
      SizedBox(
        key: ValueKey(rules ? 'eleven-phone-rules' : 'eleven-phone-exit'),
        width: ElevenNoirSpacing.menuButtonSize,
        height: ElevenNoirSpacing.menuButtonSize,
        child: Semantics(
          label: label,
          button: true,
          child: GestureDetector(
            onTap: callback,
            child: _card(
              radius: ElevenNoirRadius.phoneButton,
              child: Center(
                child: rules
                    ? Text(
                        '?',
                        style: ElevenNoirText.body(22, weight: FontWeight.w900),
                      )
                    : const ElevenNoirIcon(ElevenNoirIconKind.exit),
              ),
            ),
          ),
        ),
      );

  List<Widget> _playArea(
    bool reducedMotion, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final pub = game.public;
    final submission = game.private.submissionFor(pub.round);
    final locked = !stage.canSelect || submitting;
    final chosen =
        submission?.value ??
        selected ??
        (screen == ElevenPhoneScreen.p07LastTile &&
                game.private.tiles.length == 1
            ? game.private.tiles.single
            : null);
    return [
      Positioned(
        left: 24,
        top: 136,
        child: ElevenTileRack(
          remaining: game.private.tiles,
          selected: chosen,
          enabled: !locked,
          onSelect: onSelect,
          playOrderOf: game.private.playOrderOf,
        ),
      ),
      Positioned(
        left: 556,
        top: 88,
        width: ElevenNoirSpacing.phonePanelWidth,
        height: 286,
        child: _card(
          radius: ElevenNoirRadius.phonePanel,
          child: _panel(chosen, reducedMotion, mosiTheme: mosiTheme),
          mosiTheme: mosiTheme,
        ),
      ),
    ];
  }

  Widget _panel(
    int? chosen,
    bool reducedMotion, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final isPreselect = screen == ElevenPhoneScreen.p03SecondPreselect;
    final isChoosing =
        screen == ElevenPhoneScreen.p02FirstChoosing ||
        screen == ElevenPhoneScreen.p05SecondChoosing ||
        screen == ElevenPhoneScreen.p07LastTile;
    final isSubmitted =
        screen == ElevenPhoneScreen.p04FirstSubmitted ||
        screen == ElevenPhoneScreen.p06AutoSubmitted;
    final value = chosen;
    final colorName = value == null
        ? ''
        : ElevenTileColor.of(value) == ElevenTileColor.black
        ? ElevenScreenCopy.black
        : ElevenScreenCopy.white;
    final canSubmit =
        stage.canSubmit &&
        !submitting &&
        (selected != null || screen == ElevenPhoneScreen.p07LastTile);
    return Padding(
      padding: const EdgeInsets.all(ElevenNoirSpacing.phonePanelPadding),
      child: Stack(
        children: [
          if (isChoosing || isPreselect || isSubmitted)
            Positioned(
              left: isSubmitted ? 61 : 0,
              top: isSubmitted ? 0 : 21,
              child: value == null
                  ? const ElevenNoirTile(
                      face: ElevenTileFace.placeholder,
                      spec: ElevenTileSpec.phonePanel,
                    )
                  : Stack(
                      clipBehavior: Clip.none,
                      children: [
                        ElevenNoirTile(
                          face: ElevenTileFace.ofValue(value),
                          value: value,
                          spec: isSubmitted
                              ? _submittedTileSpec
                              : screen == ElevenPhoneScreen.p07LastTile
                              ? ElevenTileSpec.phoneLastTile
                              : screen == ElevenPhoneScreen.p05SecondChoosing
                              ? ElevenTileSpec.phoneSummary
                              : ElevenTileSpec.phonePanel,
                        ),
                        if (isSubmitted)
                          ElevenNoirTiltedBadge(
                            left: screen == ElevenPhoneScreen.p04FirstSubmitted
                                ? ElevenNoirBadgeLayout.tiltedLeftP04
                                : ElevenNoirBadgeLayout.tiltedLeft,
                            label: screen == ElevenPhoneScreen.p06AutoSubmitted
                                ? ElevenScreenCopy.autoSubmittedBadge
                                : ElevenScreenCopy.submittedBadge,
                          ),
                      ],
                    ),
            ),
          if ((isChoosing || isPreselect) && value != null)
            Positioned(
              left: 94,
              right: 0,
              top: isSubmitted ? 42 : 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    screen == ElevenPhoneScreen.p07LastTile
                        ? ElevenScreenCopy.lastTileLabel
                        : screen == ElevenPhoneScreen.p06AutoSubmitted
                        ? ElevenScreenCopy.autoSubmittedLabel
                        : isSubmitted
                        ? ElevenScreenCopy.submittedTileLabel
                        : isPreselect
                        ? ElevenScreenCopy.selectedTile
                        : ElevenScreenCopy.confirmTile,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ElevenNoirText.panelLabel(),
                  ),
                  Text(
                    ElevenScreenCopy.tileName(colorName, value),
                    style: ElevenNoirText.panelValue(),
                  ),
                  if (isPreselect || isSubmitted)
                    Text(
                      isPreselect
                          ? ElevenScreenCopy.preselectChangeLater
                          : screen == ElevenPhoneScreen.p06AutoSubmitted
                          ? ElevenScreenCopy.autoSubmittedNote
                          : ElevenScreenCopy.tabletShowsColorOnly(colorName),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ElevenNoirText.small(mosiTheme: mosiTheme),
                    ),
                ],
              ),
            ),
          // 후공 미리 선택 전(P03)에는 빈 칸만 두고 안내 문구·“—”를 쓰지 않는다
          // (2026-11-29 하준 요청). 선공 고르는 중(P02)만 “타일을 골라 주세요 —”.
          if (isChoosing && value == null)
            Positioned(
              left: 94,
              right: 0,
              top: 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ElevenScreenCopy.pickTilePrompt,
                    style: ElevenNoirText.panelLabel(),
                  ),
                  Text(
                    ElevenScreenCopy.emptyValue,
                    style: ElevenNoirText.panelValue(),
                  ),
                ],
              ),
            ),
          if (isChoosing || isPreselect)
            Positioned(
              left: 0,
              right: 0,
              top: 159,
              height: 56,
              child: Transform.scale(
                scale: reducedMotion || !canSubmit ? 1 : _buttonScale,
                child: Opacity(
                  opacity: isPreselect
                      ? 1
                      : canSubmit
                      ? _buttonOpacity
                      : 0.5,
                  child: _submitButton(
                    canSubmit,
                    isPreselect,
                    mosiTheme: mosiTheme,
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 62,
              child: _dashed(ElevenScreenCopy.resultOnTabletShort),
            ),
          if (isChoosing || isPreselect)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Text(
                isPreselect
                    ? ElevenScreenCopy.myTurnAfter
                    : ElevenScreenCopy.submitIsFinal,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ElevenNoirText.small(mosiTheme: mosiTheme),
              ),
            ),
        ],
      ),
    );
  }

  Widget _submitButton(
    bool enabled,
    bool preselect, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Semantics(
    button: true,
    enabled: enabled,
    child: GestureDetector(
      key: const ValueKey('eleven-phone-submit'),
      onTap: enabled ? onSubmit : null,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: preselect ? ElevenV2Colors.buttonOff : ElevenNoirColors.red,
          border: Border.all(
            color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
            width: ElevenNoirBorder.regular,
          ),
          borderRadius: BorderRadius.circular(ElevenNoirRadius.phoneButton),
          boxShadow: ElevenNoirShadow.regular,
        ),
        child: Text(
          preselect ? ElevenScreenCopy.submitLocked : ElevenScreenCopy.submit,
          style: ElevenNoirText.submitButton(
            locked: preselect,
            mosiTheme: mosiTheme,
          ).copyWith(color: preselect ? ElevenV2Colors.mutedOnDim : null),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ),
  );

  double get _buttonScale {
    final turnPulse = (1 - (turnProgress * 2 - 1).abs()).clamp(0.0, 1.0);
    final selectionPulse = (1 - (selectionProgress * 2 - 1).abs()).clamp(
      0.0,
      1.0,
    );
    return 1 +
        (ElevenV2TurnMotion.phoneSubmitPop - 1) *
            math.max(turnPulse, selectionPulse);
  }

  double get _buttonOpacity => turnProgress < 1
      ? turnProgress.clamp(0.5, 1.0)
      : selectionProgress.clamp(0.5, 1.0);

  Widget _dashed(String label) => ElevenNoirDashedBox(label: label);

  Widget _guide(
    int mine,
    int theirs, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final draw = game.public.draw;
    final myDraw = draw?.revealed[uid];
    final otherUid = game.public.players.keys.firstWhere(
      (id) => id != uid,
      orElse: () => '',
    );
    final otherDraw = draw?.revealed[otherUid];
    final resultFirst = screen == ElevenPhoneScreen.g4DrawResultFirst;
    final resultSecond = screen == ElevenPhoneScreen.g5DrawResultSecond;
    final result = resultFirst || resultSecond;
    final title = switch (screen) {
      ElevenPhoneScreen.g2DrawOtherFirst => ElevenScreenCopy.drawOtherFirst,
      ElevenPhoneScreen.g3DrawPicked => ElevenScreenCopy.drawPicked,
      ElevenPhoneScreen.g4DrawResultFirst => ElevenScreenCopy.drawIAmFirst,
      ElevenPhoneScreen.g5DrawResultSecond => ElevenScreenCopy.drawOtherIsFirst,
      ElevenPhoneScreen.g6RoundResultWait =>
        ElevenScreenCopy.checkResultOnTablet,
      ElevenPhoneScreen.g7EarlyEnd => ElevenScreenCopy.earlyEndTitle,
      _ => ElevenScreenCopy.drawOnTablet,
    };
    final body = switch (screen) {
      ElevenPhoneScreen.g2DrawOtherFirst => ElevenScreenCopy.drawAfterOther,
      ElevenPhoneScreen.g3DrawPicked => ElevenScreenCopy.drawRevealTogether,
      ElevenPhoneScreen.g4DrawResultFirst
          when myDraw != null && otherDraw != null =>
        ElevenScreenCopy.drawIWon(myDraw, otherDraw),
      ElevenPhoneScreen.g5DrawResultSecond
          when myDraw != null && otherDraw != null =>
        ElevenScreenCopy.drawOtherWon(myDraw, otherDraw),
      ElevenPhoneScreen.g6RoundResultWait =>
        ElevenScreenCopy.resultShownOnTablet,
      ElevenPhoneScreen.g7EarlyEnd => ElevenScreenCopy.earlyEndReason,
      _ => ElevenScreenCopy.drawPickEleven,
    };
    final sub = switch (screen) {
      ElevenPhoneScreen.g3DrawPicked => ElevenScreenCopy.resultOnTablet,
      ElevenPhoneScreen.g4DrawResultFirst => ElevenScreenCopy.drawIPlayFirst,
      ElevenPhoneScreen.g5DrawResultSecond => ElevenScreenCopy.drawIPlayAfter,
      ElevenPhoneScreen.g6RoundResultWait => ElevenScreenCopy.winnerGoesFirst,
      ElevenPhoneScreen.g7EarlyEnd => ElevenScreenCopy.earlyEndSoon,
      _ => ElevenScreenCopy.drawRuleFirst,
    };
    return Positioned(
      left: 82,
      top: 111,
      width: ElevenNoirSpacing.guideCardSize.width,
      height: ElevenNoirSpacing.guideCardSize.height,
      child: _card(
        radius: ElevenNoirRadius.guideCard,
        child: Padding(
          padding: ElevenNoirSpacing.guideCardPadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ElevenNoirText.guideTitle(),
              ),
              const SizedBox(height: ElevenNoirSpacing.guideImageTop),
              SizedBox(
                height: 66,
                child: screen == ElevenPhoneScreen.g7EarlyEnd
                    ? Center(
                        child: Text(
                          '$mine : $theirs',
                          style: ElevenNoirText.earlyEndScore(),
                        ),
                      )
                    : screen == ElevenPhoneScreen.g6RoundResultWait
                    ? _roundColorPair(mosiTheme: mosiTheme)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (result && myDraw != null)
                            _guideTile(
                              myDraw,
                              win: resultFirst,
                              lose: resultSecond,
                            )
                          else
                            _guideBack(),
                          if (result) ...[
                            const SizedBox(
                              width: ElevenNoirSpacing.guideImageGap,
                            ),
                            Text(
                              ElevenScreenCopy.versus,
                              style: ElevenNoirText.versus(
                                mosiTheme: mosiTheme,
                              ),
                            ),
                            const SizedBox(
                              width: ElevenNoirSpacing.guideImageGap,
                            ),
                            if (otherDraw != null)
                              _guideTile(
                                otherDraw,
                                win: resultSecond,
                                lose: resultFirst,
                              )
                            else
                              _guideBack(),
                          ] else if (screen !=
                              ElevenPhoneScreen.g3DrawPicked) ...[
                            const SizedBox(
                              width: ElevenNoirSpacing.guideImageGap,
                            ),
                            _guideBack(),
                            const SizedBox(
                              width: ElevenNoirSpacing.guideImageGap,
                            ),
                            _guideBack(),
                          ],
                        ],
                      ),
              ),
              const SizedBox(
                height:
                    ElevenNoirSpacing.guideImageBottom +
                    ElevenNoirSpacing.guideBodyTop,
              ),
              Text(
                body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ElevenNoirText.guideBody(mosiTheme: mosiTheme),
              ),
              const SizedBox(height: ElevenNoirSpacing.guideSubTop),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ElevenNoirText.guideSub(mosiTheme: mosiTheme),
              ),
            ],
          ),
        ),
        mosiTheme: mosiTheme,
      ),
    );
  }

  /// G6: 이번 라운드에 낸 두 타일의 색만(숫자 없음) 보여 준다. 왼쪽이 나, 오른쪽이 상대.
  /// 결과가 공개돼 있으면 이긴 쪽은 빨간 외곽선, 진 쪽은 흐리게(.4). 동점이면 둘 다 그대로.
  Widget _roundColorPair({MosiColorTheme mosiTheme = MosiColorTheme.base}) {
    final pub = game.public;
    final round = pub.currentRound;
    final mineColor = pub.firstUid == uid
        ? round.firstColor
        : round.secondColor;
    final theirColor = pub.firstUid == uid
        ? round.secondColor
        : round.firstColor;
    final outcome = game.roundOutcomeFor(uid);
    Widget tile(ElevenTileColor? color, ElevenRoundOutcome? side) {
      final face = color == null
          ? ElevenTileFace.back
          : ElevenTileFace.of(color);
      final card = ElevenNoirTile(
        face: face,
        spec: ElevenTileSpec.phoneGuideColor,
        state: side == ElevenRoundOutcome.win
            ? ElevenTileState.guideWin
            : ElevenTileState.normal,
      );
      return side == ElevenRoundOutcome.lose
          ? Opacity(
              opacity: ElevenNoirOpacity.guideLoserRoundResult,
              child: card,
            )
          : card;
    }

    final theirOutcome = switch (outcome) {
      ElevenRoundOutcome.win => ElevenRoundOutcome.lose,
      ElevenRoundOutcome.lose => ElevenRoundOutcome.win,
      final other => other,
    };
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tile(mineColor, outcome),
        const SizedBox(width: ElevenNoirSpacing.guideImageGap),
        Text(
          ElevenScreenCopy.versus,
          style: ElevenNoirText.versus(size: 22, mosiTheme: mosiTheme),
        ),
        const SizedBox(width: ElevenNoirSpacing.guideImageGap),
        tile(theirColor, theirOutcome),
      ],
    );
  }

  Widget _guideBack() => const ElevenNoirTile(
    face: ElevenTileFace.back,
    spec: ElevenTileSpec.phoneGuide,
  );

  Widget _guideTile(int? value, {bool win = false, bool lose = false}) =>
      ElevenNoirTile(
        face: value == null
            ? ElevenTileFace.black
            : ElevenTileFace.ofValue(value),
        value: value,
        spec: ElevenTileSpec.phoneGuide,
        state: win
            ? ElevenTileState.guideWin
            : lose
            ? ElevenTileState.guideLose
            : ElevenTileState.normal,
      );

  Widget _winner(
    String? winnerUid,
    int mine,
    int theirs,
    bool reducedMotion, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final winner = game.public.players[winnerUid];
    return Positioned(
      left: 20,
      right: 20,
      top: 104,
      bottom: 14,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ElevenNoirCrown(size: Size(76, 44)),
            _endAvatar(
              winner?.seatIndex == 1 ? 'B' : 'A',
              winner?.characterId ?? '',
              116,
              mosiTheme: mosiTheme,
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 400,
              child: Text(
                // 휴대폰은 상대 닉네임을 표시하지 않아요.
                winner == null
                    ? ''
                    : winnerUid == uid
                    ? winner.nickname
                    : ElevenScreenCopy.opponentLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: ElevenNoirText.winnerName(mosiTheme: mosiTheme),
              ),
            ),
            Text(
              ElevenScreenCopy.winnerLabel,
              style: ElevenNoirText.winnerLabel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _endAvatar(
    String seat,
    String characterId,
    double size, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ElevenNoirColors.red,
      shape: BoxShape.circle,
      border: Border.all(
        color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
        width: ElevenNoirBorder.heavy,
      ),
      boxShadow: ElevenNoirShadow.regular,
    ),
    child: Container(
      width: size - 30,
      height: size - 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: mosiTheme.pick(MosiColorRole.surface, ElevenNoirColors.cream),
        shape: BoxShape.circle,
        border: Border.all(
          color: mosiTheme.pick(MosiColorRole.text, ElevenNoirColors.ink),
          width: ElevenNoirBorder.regular,
        ),
      ),
      child: _avatarFace(
        characterId,
        seat,
        size - 36,
        ElevenNoirText.winnerAvatar(),
      ),
    ),
  );

  /// P10 무승부 색종이(고정 위치 10조각, 빨강 `#e23a3a`·크림).
  static const _confetti = [
    (150.0, 110.0, 10.0, 4.0, true, 30.0),
    (250.0, 330.0, 8.0, 8.0, false, 45.0),
    (300.0, 96.0, 6.0, 12.0, false, -20.0),
    (540.0, 92.0, 10.0, 4.0, true, -35.0),
    (580.0, 340.0, 8.0, 8.0, true, 20.0),
    (690.0, 120.0, 6.0, 12.0, false, 15.0),
    (120.0, 250.0, 6.0, 6.0, true, 0.0),
    (720.0, 220.0, 10.0, 4.0, false, 60.0),
    (400.0, 330.0, 8.0, 4.0, true, -10.0),
    (470.0, 84.0, 6.0, 6.0, true, 45.0),
  ];

  List<Widget> _drawConfetti({
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) => [
    for (final (left, top, w, h, red, deg) in _confetti)
      Positioned(
        left: left,
        top: top,
        width: w,
        height: h,
        child: IgnorePointer(
          child: Transform.rotate(
            angle: deg * math.pi / 180,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: red
                    ? ElevenNoirColors.accentRed
                    : mosiTheme.pick(
                        MosiColorRole.surface,
                        ElevenNoirColors.cream,
                      ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
  ];

  Widget _drawEnd(
    int mine,
    int theirs,
    String opponentUid, {
    MosiColorTheme mosiTheme = MosiColorTheme.base,
  }) {
    final me = game.public.players[uid];
    final other = game.public.players[opponentUid];
    Widget side(
      String seat,
      String characterId,
      String name, {
      MosiColorTheme mosiTheme = MosiColorTheme.base,
    }) => SizedBox(
      width: 130,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ElevenNoirCrown(size: Size(68, 40)),
          _endAvatar(seat, characterId, 96, mosiTheme: mosiTheme),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ElevenNoirText.winnerName(mosiTheme: mosiTheme),
          ),
        ],
      ),
    );
    return Positioned(
      left: 20,
      right: 20,
      top: 114,
      bottom: 20,
      child: Semantics(
        label: ElevenScreenCopy.drawSemantics(mine, theirs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            side(
              me?.seatIndex == 1 ? 'B' : 'A',
              me?.characterId ?? '',
              me?.nickname ?? '',
              mosiTheme: mosiTheme,
            ),
            const SizedBox(width: 44),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 200,
                  height: 60,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 12,
                        top: -40,
                        child: Transform.rotate(
                          angle: -14 * math.pi / 180,
                          child: const Opacity(
                            opacity: 0.9,
                            child: ElevenNoirTile(
                              face: ElevenTileFace.black,
                              spec: _drawDecorTileSpec,
                              creamEdge: true,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        top: -40,
                        child: Transform.rotate(
                          angle: 12 * math.pi / 180,
                          child: const Opacity(
                            opacity: 0.9,
                            child: ElevenNoirTile(
                              face: ElevenTileFace.white,
                              spec: _drawDecorTileSpec,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Transform.rotate(
                          angle: -2 * math.pi / 180,
                          child: _card(
                            radius: ElevenNoirRadius.chip,
                            color: ElevenNoirColors.red,
                            child: Container(
                              height: 54,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 30,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                ElevenScreenCopy.gameDraw,
                                style: ElevenNoirText.body(
                                  28,
                                  weight: FontWeight.w900,
                                  color: mosiTheme.pick(
                                    MosiColorRole.surface,
                                    ElevenNoirColors.cream,
                                  ),
                                  letterSpacing: 4,
                                ),
                              ),
                            ),
                            mosiTheme: mosiTheme,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // P10 `.sc`: 숫자 60 크림, 쌍점 44 `#8f8576`, 간격 14, 밑줄 맞춤.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$mine',
                      style: ElevenNoirText.number(
                        60,
                        color: mosiTheme.pick(
                          MosiColorRole.surface,
                          ElevenNoirColors.cream,
                        ),
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      ':',
                      style: ElevenNoirText.number(
                        44,
                        color: ElevenV2Colors.mutedOnDim,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      '$theirs',
                      style: ElevenNoirText.number(
                        60,
                        color: mosiTheme.pick(
                          MosiColorRole.surface,
                          ElevenNoirColors.cream,
                        ),
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 44),
            side(
              other?.seatIndex == 1 ? 'B' : 'A',
              other?.characterId ?? '',
              ElevenScreenCopy.opponentLabel,
              mosiTheme: mosiTheme,
            ),
          ],
        ),
      ),
    );
  }
}

/// 휴대폰 상단 상태 칩: [태그] [상태 문구] [타이머]. 문구는 말줄임 없이
/// [ElevenPhoneStatusText]로 크기를 줄이거나 2줄로 맞춘다. 칩 높이 52는 고정이다.
class ElevenPhoneStatusChip extends StatelessWidget {
  const ElevenPhoneStatusChip({
    super.key,
    required this.tag,
    required this.message,
    this.color = ElevenNoirColors.cream,
    this.textColor = ElevenNoirColors.ink,
    this.timer,
  });

  final String tag;
  final String message;
  final Color color;
  final Color textColor;

  /// 오른쪽 타이머 칩. 없으면 문구가 그 자리까지 쓴다.
  final Widget? timer;

  @override
  Widget build(BuildContext context) => Container(
    height: ElevenNoirSpacing.chipHeight,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(
        color: ElevenNoirColors.ink,
        width: ElevenNoirBorder.regular,
      ),
      borderRadius: BorderRadius.circular(ElevenNoirRadius.chip),
      boxShadow: ElevenNoirShadow.regular,
    ),
    child: Padding(
      padding: ElevenNoirSpacing.statusChipPadding,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: ElevenNoirColors.ink,
              borderRadius: BorderRadius.circular(ElevenNoirRadius.tag),
            ),
            child: Text(tag, style: ElevenNoirText.tag()),
          ),
          const SizedBox(width: ElevenNoirSpacing.statusChipGap),
          Expanded(
            child: ElevenPhoneStatusText(message: message, color: textColor),
          ),
          if (timer case final timer?) ...[
            const SizedBox(width: ElevenNoirSpacing.statusChipGap),
            timer,
          ],
        ],
      ),
    ),
  );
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
    this.color = ElevenNoirColors.ink,
  });

  static const textKey = ValueKey('eleven-phone-status-message');

  final String message;
  final Color color;

  /// 크기·줄 수에 맞춘 문구 글자 모양(2줄은 줄 간격을 조금 좁힌다).
  static TextStyle style(
    double size,
    int lines, {
    Color color = ElevenNoirColors.ink,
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
