// [score_bar.dart] 는 파이널콜 휴대폰 손패 아래의 점수 칸을 그리는 파일이다.
//
// - [Package] : 파이널콜
// - [PhoneWidget] : 내 점수와 '같은 색'·'같은 숫자' 두 가지 셈
import 'package:flutter/material.dart';
import 'package:game_final_call/game_copy.dart';
import 'package:game_final_call/game_theme.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/shared/providers/game_controller.dart';
import 'package:game_final_call/shared/widgets/party_pop.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 두 가지 셈입니다. 같은 색은 한 장도 되고, 같은 숫자는 두 장부터입니다.
({List<FinalCallCard> color, List<FinalCallCard> number}) finalCallSums(
  List<FinalCallCard> hand,
) {
  int sum(List<FinalCallCard> cards) => cards.fold(0, (s, c) => s + c.value);
  var color = <FinalCallCard>[], number = <FinalCallCard>[];
  for (final card in hand) {
    final same = [
      for (final c in hand)
        if (c.color == card.color) c,
    ];
    if (sum(same) > sum(color)) color = same;
    final equal = [
      for (final c in hand)
        if (c.value == card.value) c,
    ];
    if (equal.length > 1 && sum(equal) > sum(number)) number = equal;
  }
  return (color: color, number: number);
}

class FinalCallScoreBar extends StatelessWidget {
  const FinalCallScoreBar({
    super.key,
    required this.controller,
    required this.selectedCardId,
    required this.selectedFinalCardIds,
  });

  final FinalCallController controller;
  final String? selectedCardId;
  final Set<String> selectedFinalCardIds;

  @override
  Widget build(BuildContext context) {
    final game = controller;
    final pending = game.pendingDraw;
    final preview = pending != null && selectedCardId != null;
    // 바꿀 카드를 고르면 바꾼 뒤의 손패로 미리 셉니다.
    final hand = [
      for (final c in game.hand)
        if (preview && c.id == selectedCardId) pending else c,
    ];
    final counted = game.isFinalSubmitPhase
        ? [
            for (final c in hand)
              if (selectedFinalCardIds.contains(c.id)) c,
          ]
        : hand;
    final best = finalCallBestCombination(counted);
    final sums = finalCallSums(counted);
    final four = isFinalCallFourOfAKind(counted);
    return Row(
      children: [
        FinalCallPopBox(
          width: 126,
          height: double.infinity,
          radius: 20,
          borderWidth: 3,
          shadowDepth: 0,
          color: FinalCallColors.yellow,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MosiText(
                  preview
                      ? FinalCallCopy.ifReplaced
                      : four
                      ? FinalCallCopy.fourCardBadge
                      : FinalCallCopy.myScore,
                  style: finalCallPopText(15, height: 1.3),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: Tween<double>(begin: 1.3, end: 1).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: MosiText(
                    GameLocale.select(
                      ko: '${best.score}점',
                      en: '${best.score}',
                      zhHans: '${best.score}分',
                      zhHant: '${best.score}分',
                    ),
                    key: ValueKey(('score-bar', best.score)),
                    style: finalCallPopText(44, height: 1.15),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: _SumRow(
                  label: GameLocale.select(
                    ko: '같은 색',
                    en: 'Same color',
                    zhHans: '同色',
                    zhHant: '同色',
                  ),
                  cards: sums.color,
                  active: !best.isSameNumber && best.score > 0,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _SumRow(
                  label: GameLocale.select(
                    ko: '같은 숫자',
                    en: 'Same number',
                    zhHans: '同数字',
                    zhHant: '同數字',
                  ),
                  cards: sums.number,
                  active: best.isSameNumber && best.score > 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SumRow extends StatelessWidget {
  const _SumRow({
    required this.label,
    required this.cards,
    required this.active,
  });

  final String label;
  final List<FinalCallCard> cards;

  /// 지금 점수를 만든 셈입니다.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final sum = cards.fold(0, (s, c) => s + c.value);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: active ? 1 : .66,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0x6B140C3C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            width: 3,
            color: active ? FinalCallColors.yellow : const Color(0x00FFC93C),
          ),
        ),
        child: Row(
          children: [
            MosiText(label, style: finalCallPopText(15, color: Colors.white)),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    for (final card in cards)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Container(
                          width: 24,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: finalCallCardColor(card.color),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: FinalCallColors.ink,
                              width: 2,
                            ),
                          ),
                          child: MosiText(
                            '${card.value}',
                            style: finalCallPopText(
                              15,
                              color: Colors.white,
                              height: 1,
                              shadows: finalCallPopOutline(1),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            MosiText(
              sum == 0 ? '-' : '$sum',
              style: finalCallPopText(24, color: Colors.white, height: 1),
            ),
          ],
        ),
      ),
    );
  }
}
