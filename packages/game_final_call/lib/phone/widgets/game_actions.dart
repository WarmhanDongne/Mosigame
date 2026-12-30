// [game_actions.dart] 는 파이널콜에서 사용하는 휴대폰 게임 화면에서 재사용하는 UI를 구성하는 파일이다.
//
// - [Package] : 파이널콜
// - [PhoneWidget] : 휴대폰 게임 화면에서 재사용하는 UI를 구성함
//
// 즉, 플레이어 입력과 상태 표시를 작은 책임으로 나눠 관리하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:game_final_call/game_copy.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_kit/phone/widgets/show_header.dart';
import 'package:game_final_call/shared/widgets/card_view.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

/// 휴대폰 오른쪽 조작 패널의 폭입니다(시안 222).
const double finalCallPhonePanelWidth = 222;

/// 오른쪽 흰 패널 틀입니다.
class FinalCallPhonePanel extends StatelessWidget {
  const FinalCallPhonePanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => FinalCallPopBox(
    width: finalCallPhonePanelWidth,
    padding: const EdgeInsets.all(14),
    child: child,
  );
}

/// 내 차례 조작부입니다. 새 카드를 받기 전에는 가져올 곳과 CALL을,
/// 받은 뒤에는 교체·버리기를 보여 줍니다.
class FinalCallPhoneActions extends StatelessWidget {
  const FinalCallPhoneActions({
    super.key,
    required this.controller,
    required this.selectedCardId,
    required this.onDraw,
    required this.onCall,
    required this.onCompleteTurn,
    required this.replacementInProgress,
  });

  final FinalCallController controller;
  final String? selectedCardId;
  final ValueChanged<String> onDraw;
  final VoidCallback onCall;
  final Future<void> Function(String? replaceCardId) onCompleteTurn;
  final bool replacementInProgress;

  @override
  Widget build(BuildContext context) {
    if (controller.pendingDraw != null) {
      return _PendingCardAction(
        controller: controller,
        selectedCardId: selectedCardId,
        onCompleteTurn: onCompleteTurn,
        replacementInProgress: replacementInProgress,
      );
    }
    return _TurnStartAction(
      controller: controller,
      onDraw: onDraw,
      onCall: onCall,
    );
  }
}

// ---------------------------------------------------------------------------
// ① 턴 시작: 덱 / 공개 카드 / CALL
// ---------------------------------------------------------------------------
class _TurnStartAction extends StatelessWidget {
  const _TurnStartAction({
    required this.controller,
    required this.onDraw,
    required this.onCall,
  });

  final FinalCallController controller;
  final ValueChanged<String> onDraw;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final discard = controller.discardCard;
    final canDraw = controller.canDraw;
    final lastSwap = controller.phase == 'finalTurns';
    // 포카드면 카드를 가져오지 말고 바로 CALL하도록 CALL 버튼을 키웁니다.
    if (controller.holdsFourCard && !lastSwap) {
      return _FourCardTurnStart(
        controller: controller,
        onDraw: onDraw,
        onCall: onCall,
      );
    }
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MosiText(
            FinalCallCopy.whereToDraw,
            textAlign: TextAlign.center,
            style: finalCallPopText(
              15,
              color: MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.textMuted, FinalCallColors.muted),
              mosiTheme: MosiColorTheme.of(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SourceButton(
                  label: FinalCallCopy.deck,
                  semanticLabel: GameLocale.select(
                    ko: '덱에서 새 카드 가져오기',
                    en: 'Draw a new card from the deck',
                    zhHans: '从牌堆抽一张新牌',
                    zhHant: '從牌堆抽一張新牌',
                  ),
                  onPressed: canDraw && controller.deckRemainingCount > 0
                      ? () => onDraw('deck')
                      : null,
                  card: const FinalCallCardBack(width: 44),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SourceButton(
                  label: FinalCallCopy.publicCard,
                  semanticLabel: GameLocale.select(
                    ko: '공개 카드 가져오기',
                    en: 'Take the face-up card',
                    zhHans: '拿取明牌',
                    zhHant: '拿取明牌',
                  ),
                  onPressed: canDraw && discard != null
                      ? () => onDraw('discard')
                      : null,
                  card: discard == null
                      ? const SizedBox(width: 44, height: 62)
                      : FinalCallCardFace(card: discard, width: 44),
                ),
              ),
            ],
          ),
          const Spacer(),
          if (lastSwap)
            FinalCallPopBox(
              color: MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.surface, FinalCallColors.lilac),
              radius: 16,
              borderWidth: 3,
              shadowDepth: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: MosiText(
                FinalCallCopy.lastSwap,
                textAlign: TextAlign.center,
                style: finalCallPopText(
                  15,
                  mosiTheme: MosiColorTheme.of(context),
                ),
              ),
            )
          else
            FinalCallHoldToCallButton(
              enabled: controller.canCall,
              onCall: onCall,
              compact: box.maxHeight < FinalCallHoldToCallButton.roomyPanel,
            ),
        ],
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    required this.card,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final Widget card;

  @override
  Widget build(BuildContext context) => FinalCallPopButton(
    semanticLabel: semanticLabel,
    onPressed: onPressed,
    color: MosiColorTheme.of(
      context,
    ).pick(MosiColorRole.surface, FinalCallColors.lilac),
    height: 108,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        card,
        const SizedBox(height: 6),
        MosiText(
          label,
          style: finalCallPopText(16, mosiTheme: MosiColorTheme.of(context)),
        ),
      ],
    ),
  );
}

/// 꾹 누르고 있어야 선언되는 CALL 버튼입니다.
///
/// 실수로 스치기만 해도 판이 뒤집히지 않도록 [holdDuration] 동안 누르고
/// 있어야 합니다. 누르는 동안 버튼 안이 왼쪽부터 차오릅니다.
/// 화면 읽기 사용자는 접근성 탭 한 번으로 선언합니다.
class FinalCallHoldToCallButton extends StatefulWidget {
  const FinalCallHoldToCallButton({
    super.key,
    required this.enabled,
    required this.onCall,
    this.compact = false,
    this.fourCard = false,
  });

  /// 조작 패널이 이보다 낮으면(작은 휴대폰) 버튼을 줄입니다.
  static const double roomyPanel = 250;

  final bool compact;
  final bool enabled;
  final VoidCallback onCall;

  /// 포카드일 때 버튼을 크게 키우고 금빛 고리와 보상 꼬리표를 붙입니다.
  final bool fourCard;

  static const holdDuration = Duration(milliseconds: 650);

  @override
  State<FinalCallHoldToCallButton> createState() =>
      _FinalCallHoldToCallButtonState();
}

class _FinalCallHoldToCallButtonState extends State<FinalCallHoldToCallButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: FinalCallHoldToCallButton.holdDuration,
  )..addStatusListener(_handleStatus);

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (widget.enabled) widget.onCall();
    _hold.value = 0;
  }

  @override
  void didUpdateWidget(covariant FinalCallHoldToCallButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _hold.value > 0) _hold.value = 0;
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: GameLocale.select(
        ko: 'CALL 선언',
        en: 'Declare CALL',
        zhHans: '宣布 CALL',
        zhHant: '宣布 CALL',
      ),
      excludeSemantics: true,
      onTap: enabled ? widget.onCall : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _hold.forward() : null,
        onTapUp: enabled ? (_) => _hold.reverse() : null,
        onTapCancel: enabled ? () => _hold.reverse() : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.45,
          duration: const Duration(milliseconds: 150),
          child: AnimatedBuilder(
            animation: _hold,
            builder: (context, _) {
              // 누르는 버튼 규칙: 오른쪽 아래 먹색 그림자 5, 누르는 동안 줄어듭니다.
              final depth = enabled ? 5 - 4 * _hold.value : 0.0;
              final fourCard = widget.fourCard;
              final button = SizedBox(
                height: fourCard
                    ? 132
                    : widget.compact
                    ? 67
                    : 104,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    5 - depth,
                    5 - depth,
                    depth,
                    depth,
                  ),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: FinalCallColors.red,
                      borderRadius: BorderRadius.circular(52),
                      border: Border.all(
                        color: MosiColorTheme.of(
                          context,
                        ).pick(MosiColorRole.text, FinalCallColors.ink),
                        width: 4,
                      ),
                      boxShadow: [
                        if (depth > 0)
                          BoxShadow(
                            color: MosiPressShadow.color,
                            offset: Offset(depth, depth),
                          ),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _hold.value,
                          child: ColoredBox(
                            color: MosiColorTheme.of(
                              context,
                            ).resolve(const Color(0x2E1B1530)),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (fourCard) ...[
                              FinalCallPopTag(
                                label: FinalCallCopy.fourCardReward,
                                fontSize: 11,
                                borderWidth: 2.5,
                              ),
                              const SizedBox(height: 6),
                            ],
                            MosiText(
                              'CALL!',
                              style: finalCallPopText(
                                fourCard
                                    ? 36
                                    : widget.compact
                                    ? 26
                                    : 38,
                                color: Colors.white,
                                height: 1.1,
                                shadows: finalCallPopOutline(
                                  2,
                                  MosiColorTheme.of(context),
                                ),
                                mosiTheme: MosiColorTheme.of(context),
                              ),
                            ),
                            MosiText(
                              FinalCallCopy.holdToCall,
                              style: finalCallPopText(
                                12,
                                color: Colors.white,
                                mosiTheme: MosiColorTheme.of(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
              if (!fourCard || !enabled) return button;
              return _GoldPulseRing(radius: 52, child: button);
            },
          ),
        ),
      ),
    );
  }
}

/// 포카드로 내 차례가 시작됐을 때의 조작부입니다.
///
/// 덱·공개 카드는 누를 수 있지만 작고 흐리게 두고, 가져오면 포카드가 깨질
/// 수 있다고 알립니다. CALL 버튼은 크게 키워 바로 누르게 합니다.
class _FourCardTurnStart extends StatelessWidget {
  const _FourCardTurnStart({
    required this.controller,
    required this.onDraw,
    required this.onCall,
  });

  final FinalCallController controller;
  final ValueChanged<String> onDraw;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final canDraw = controller.canDraw;
    final discard = controller.discardCard;
    Widget source(String label, VoidCallback? onPressed) => Expanded(
      child: FinalCallPopButton(
        semanticLabel: label,
        onPressed: onPressed,
        color: MosiColorTheme.of(
          context,
        ).pick(MosiColorRole.surface, FinalCallColors.lilac),
        height: 40,
        radius: 12,
        shadowDepth: 3,
        child: MosiText(
          label,
          style: finalCallPopText(14, mosiTheme: MosiColorTheme.of(context)),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MosiText(
          FinalCallCopy.fourCardDrawWarning,
          textAlign: TextAlign.center,
          style: finalCallPopText(
            13,
            color: MosiColorTheme.of(
              context,
            ).pick(MosiColorRole.textMuted, FinalCallColors.muted),
            height: 1.35,
            mosiTheme: MosiColorTheme.of(context),
          ),
        ),
        const SizedBox(height: 8),
        Opacity(
          opacity: .55,
          child: Row(
            children: [
              source(
                FinalCallCopy.deck,
                canDraw && controller.deckRemainingCount > 0
                    ? () => onDraw('deck')
                    : null,
              ),
              const SizedBox(width: 8),
              source(
                FinalCallCopy.publicCard,
                canDraw && discard != null ? () => onDraw('discard') : null,
              ),
            ],
          ),
        ),
        const Spacer(),
        FinalCallHoldToCallButton(
          enabled: controller.canCall,
          onCall: onCall,
          fourCard: true,
        ),
      ],
    );
  }
}

/// 포카드 CALL 버튼 둘레에서 맥박처럼 퍼지는 금빛 고리입니다.
class _GoldPulseRing extends StatefulWidget {
  const _GoldPulseRing({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  State<_GoldPulseRing> createState() => _GoldPulseRingState();
}

class _GoldPulseRingState extends State<_GoldPulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _pulse,
    child: widget.child,
    builder: (context, child) {
      final t = _pulse.value;
      final spread = 4 + 10 * Curves.easeOut.transform(t);
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius + 4),
          boxShadow: [
            BoxShadow(
              color: FinalCallColors.yellow.withValues(alpha: .8),
              blurRadius: 18,
              spreadRadius: 3,
            ),
            BoxShadow(
              color: FinalCallColors.yellow.withValues(alpha: .45 * (1 - t)),
              blurRadius: 4,
              spreadRadius: spread,
            ),
          ],
        ),
        child: child,
      );
    },
  );
}

// ---------------------------------------------------------------------------
// ② 새 카드 받음: 교체 / 버리기
// ---------------------------------------------------------------------------
class _PendingCardAction extends StatelessWidget {
  const _PendingCardAction({
    required this.controller,
    required this.selectedCardId,
    required this.onCompleteTurn,
    required this.replacementInProgress,
  });

  final FinalCallController controller;
  final String? selectedCardId;
  final Future<void> Function(String? replaceCardId) onCompleteTurn;
  final bool replacementInProgress;

  @override
  Widget build(BuildContext context) {
    final card = controller.pendingDraw!;
    final hand = controller.hand;
    final selected = hand
        .where((handCard) => handCard.id == selectedCardId)
        .firstOrNull;
    final current = finalCallBestCombination(hand);
    final after = selected == null
        ? null
        : finalCallBestCombination([
            for (final handCard in hand)
              handCard.id == selected.id ? card : handCard,
          ]);
    // 가장 낮은 가로 휴대폰(SE)에서는 버튼 높이를 줄여 패널을 넘지 않게 합니다.
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 250;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _PendingCardEntry(
                  key: ValueKey(
                    'pending-${card.id}-${controller.pendingDrawSource}',
                  ),
                  card: card,
                  revealFromBack: controller.pendingDrawSource == 'deck',
                  leavingForReplacement: replacementInProgress,
                  cardWidth: compact ? 62 : 72,
                ),
                const SizedBox(width: 12),
                Expanded(
                  // 긴 안내가 칸 폭에 따라 엉뚱한 곳에서 줄바뀌지 않도록 정해 둔
                  // 줄바꿈만 쓰고, 좁으면 글자를 줄입니다.
                  child: after == null
                      ? FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: MosiText(
                            FinalCallCopy.pickToPreview,
                            softWrap: false,
                            style: finalCallPopText(
                              13,
                              color: MosiColorTheme.of(context).pick(
                                MosiColorRole.textMuted,
                                FinalCallColors.muted,
                              ),
                              mosiTheme: MosiColorTheme.of(context),
                            ),
                          ),
                        )
                      : _ScorePreview(before: current.score, after: after),
                ),
              ],
            ),
            const Spacer(),
            // 마지막 교체를 최종 제출로 오해하지 않도록 두 동작을 분리합니다.
            // 이 버튼이 끝난 뒤 별도 최종 제출 화면이 열립니다.
            FinalCallPopButton(
              semanticLabel: selected == null
                  ? FinalCallCopy.pickCardToReplace
                  : FinalCallCopy.replaceWith(
                      finalCallCardColorLabel(selected.color),
                      selected.value,
                    ),
              onPressed: selected == null || replacementInProgress
                  ? null
                  : () => onCompleteTurn(selected.id),
              color: MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.primary, FinalCallColors.violet),
              height: compact ? 46 : 54,
              radius: 18,
              borderWidth: 4,
              shadowDepth: 5,
              // 버튼 문구는 한 줄로 두고, 좁으면 줄여서 맞춥니다.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: MosiText(
                  selected == null
                      ? FinalCallCopy.pickCardToReplace
                      : FinalCallCopy.replaceWith(
                          finalCallCardColorLabel(selected.color),
                          selected.value,
                        ),
                  maxLines: 1,
                  softWrap: false,
                  style: finalCallPopText(
                    18,
                    color: Colors.white,
                    shadows: finalCallPopOutline(2, MosiColorTheme.of(context)),
                    mosiTheme: MosiColorTheme.of(context),
                  ),
                ),
              ),
            ),
            SizedBox(height: compact ? 6 : 8),
            FinalCallPopButton(
              semanticLabel: FinalCallCopy.discardNewCard,
              onPressed: replacementInProgress
                  ? null
                  : () => onCompleteTurn(null),
              height: compact ? 38 : 44,
              child: MosiText(
                FinalCallCopy.discardNewCard,
                style: finalCallPopText(
                  16,
                  mosiTheme: MosiColorTheme.of(context),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScorePreview extends StatelessWidget {
  const _ScorePreview({required this.before, required this.after});

  final int before;
  final FinalCallCombination after;

  @override
  Widget build(BuildContext context) {
    final makesFourCard = isFinalCallFourOfAKind(after.cards);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MosiText(
          FinalCallCopy.ifReplaced,
          style: finalCallPopText(
            13,
            color: MosiColorTheme.of(
              context,
            ).pick(MosiColorRole.textMuted, FinalCallColors.muted),
            mosiTheme: MosiColorTheme.of(context),
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              MosiText(
                '$before',
                style: finalCallPopText(
                  22,
                  color: MosiColorTheme.of(
                    context,
                  ).resolve(const Color(0xFF9C95B8)),
                  mosiTheme: MosiColorTheme.of(context),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: MosiColorTheme.of(
                    context,
                  ).pick(MosiColorRole.text, FinalCallColors.ink),
                ),
              ),
              MosiText(
                makesFourCard ? FinalCallCopy.fourCardBadge : '${after.score}',
                style: finalCallPopText(
                  makesFourCard ? 25 : 40,
                  color: makesFourCard || after.score >= before
                      ? MosiColorTheme.of(
                          context,
                        ).pick(MosiColorRole.primary, FinalCallColors.violet)
                      : FinalCallColors.red,
                  height: 1,
                  shadows: finalCallPopOutline(2, MosiColorTheme.of(context)),
                  mosiTheme: MosiColorTheme.of(context),
                ),
              ),
            ],
          ),
        ),
        MosiText(
          FinalCallCopy.combinationName(after, finalCallCardColorLabel),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: finalCallPopText(13, mosiTheme: MosiColorTheme.of(context)),
        ),
      ],
    );
  }
}

/// 첨부 시안의 새 카드 수신 상태입니다. 바깥 흰 패널은
/// [FinalCallPhonePanel]이 유지하고, 카드 뒷면만 떠오르며 세 점이 순서대로
/// 움직여 서버 응답을 기다리는 중임을 보여 줍니다.
class FinalCallNewCardLoadingPanel extends StatefulWidget {
  const FinalCallNewCardLoadingPanel({super.key});

  @override
  State<FinalCallNewCardLoadingPanel> createState() =>
      _FinalCallNewCardLoadingPanelState();
}

class _FinalCallNewCardLoadingPanelState
    extends State<FinalCallNewCardLoadingPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: FinalCallCopy.receivingNewCard.replaceAll('\n', ' '),
    excludeSemantics: true,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final wave = math.sin(_controller.value * math.pi * 2);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.translate(
              offset: Offset(0, -5 * wave),
              child: Transform.rotate(
                angle: .035 * wave,
                child: const FinalCallCardBack(width: 74),
              ),
            ),
            const SizedBox(height: 14),
            MosiText(
              FinalCallCopy.receivingNewCard,
              textAlign: TextAlign.center,
              style: finalCallPopText(
                17,
                color: MosiColorTheme.of(
                  context,
                ).pick(MosiColorRole.text, FinalCallColors.ink),
                height: 1.15,
                mosiTheme: MosiColorTheme.of(context),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < 3; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        -3 *
                            math.max(
                              0,
                              math.sin(
                                (_controller.value - index * .14) * math.pi * 2,
                              ),
                            ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: MosiColorTheme.of(
                            context,
                          ).pick(MosiColorRole.primary, FinalCallColors.violet),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(dimension: 8),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

/// 덱에서 가져온 카드는 뒷면으로 들어온 뒤 회전해 공개하고, 공개 카드에서
/// 가져온 경우에는 앞면 그대로 조작부에 들어옵니다.
///
/// 상위가 카드마다 다른 key를 주므로 새 카드가 올 때마다 처음부터 재생됩니다.
class _PendingCardEntry extends StatelessWidget {
  const _PendingCardEntry({
    super.key,
    required this.card,
    required this.revealFromBack,
    required this.leavingForReplacement,
    this.cardWidth = 72,
  });

  /// 새 카드 너비입니다. 낮은 휴대폰에서는 조금 작게 그립니다.
  final double cardWidth;
  final FinalCallCard card;
  final bool revealFromBack;
  final bool leavingForReplacement;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: leavingForReplacement ? const Offset(-2.4, 0) : Offset.zero,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeInOutCubic,
      child: AnimatedOpacity(
        opacity: leavingForReplacement ? 0 : 1,
        duration: const Duration(milliseconds: 460),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) {
            final showFront = !revealFromBack || progress >= 0.5;
            final rotationY = revealFromBack
                ? showFront
                      ? (progress - 1) * math.pi
                      : progress * math.pi
                : 0.0;
            return Transform.translate(
              offset: Offset(40 * (1 - progress), 0),
              child: Opacity(
                opacity: progress,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0016)
                    ..rotateY(rotationY),
                  // NEW 꼬리표가 카드 밖으로 튀어나와 잘리지 않도록 카드
                  // 둘레에 꼬리표 자리만큼 여백을 두고 그 안에 겹쳐 붙입니다.
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8, right: 10),
                        child: FinalCallCardView(
                          card: card,
                          faceDown: !showFront,
                          width: cardWidth,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Transform.rotate(
                          angle: 0.17,
                          child: const FinalCallPopTag(
                            label: 'NEW',
                            color: FinalCallColors.red,
                            textColor: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 내 차례가 아닐 때의 패널입니다. 지금 누구 차례인지 얼굴로 보여 줍니다.
class FinalCallWaitingPanel extends StatelessWidget {
  const FinalCallWaitingPanel({super.key, required this.controller});

  final FinalCallController controller;

  @override
  Widget build(BuildContext context) {
    final game = controller;
    final revealing = game.phase == 'roundResult';
    if (revealing) return _RevealRows(controller: game);
    final caller = game.phase == 'callerSubmit'
        ? game.players[game.callerUid]
        : null;
    final player = caller ?? game.turnPlayer;
    if (player == null) {
      return Center(
        child: MosiText(
          GameLocale.select(
            ko: '태블릿을 봐 주세요',
            en: 'Watch the tablet',
            zhHans: '请看平板',
            zhHant: '請看平板',
          ),
          style: finalCallPopText(18),
        ),
      );
    }
    final note = caller != null
        ? GameLocale.select(
            ko: '모두 한 번씩만 더 바꿔요',
            en: 'Everyone swaps once more',
            zhHans: '每人再换一次',
            zhHant: '每人再換一次',
          )
        : player.team == game.myTeam && player.uid != game.uid
        ? GameLocale.select(
            ko: '내 짝꿍이에요',
            en: 'Your partner',
            zhHans: '是你的队友',
            zhHant: '是你的隊友',
          )
        : game.holdsFourCard
        ? FinalCallCopy.fourCardCallNext
        : '';
    return LayoutBuilder(
      builder: (context, box) {
        final face = (box.maxHeight * .42).clamp(56.0, 108.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutBack,
                ),
                child: child,
              ),
              child: ShowPhoneFace(
                key: ValueKey(player.uid),
                characterId: player.characterId,
                size: face,
                ringWidth: 6,
                ring: finalCallTeamColor(player.team),
              ),
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: MosiText(
                caller != null
                    ? FinalCallCopy.callBy(caller.nickname)
                    : FinalCallCopy.turnOf(player.nickname),
                maxLines: 1,
                style: finalCallPopText(24, height: 1.2),
              ),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 6),
              MosiText(
                note,
                textAlign: TextAlign.center,
                style: finalCallPopText(
                  14,
                  height: 1.35,
                  color: FinalCallColors.muted,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 태블릿이 카드를 공개하는 동안 모두의 점수 자리를 보여 줍니다.
///
/// 점수는 태블릿 공개가 끝나기 전에 알 수 없게 '?'로 둡니다.
class _RevealRows extends StatelessWidget {
  const _RevealRows({required this.controller});
  final FinalCallController controller;

  @override
  Widget build(BuildContext context) {
    final players =
        controller.players.values
            .map((p) => controller.displayedPlayer(p.uid) ?? p)
            .where((p) => p.status == 'alive')
            .toList()
          ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
    return Column(
      children: [
        for (final p in players)
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 3),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: FinalCallColors.lilac,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  ShowPhoneFace(
                    characterId: p.characterId,
                    size: 36,
                    ringWidth: 3,
                    ring: finalCallTeamColor(p.team),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: MosiText(
                        p.nickname,
                        maxLines: 1,
                        style: finalCallPopText(14),
                      ),
                    ),
                  ),
                  MosiText('?', style: finalCallPopText(22)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
