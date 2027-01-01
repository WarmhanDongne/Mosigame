import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:game_heavy_thirteen/shared/widgets/piece_view.dart';
import 'package:game_heavy_thirteen/shared/widgets/pieces.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';

/// 무거운 13 규칙 요약판의 색입니다.
final GameRulePalette heavyRulePalette = GameRulePalette(
  ground: HeavyColors.phone,
  panel: HeavyColors.sea,
  line: HeavyColors.ink,
  fg: HeavyColors.cream,
  dim: HeavyColors.cream.withValues(alpha: .94),
  accent: HeavyColors.gold,
  button: HeavyColors.gold,
  buttonFg: HeavyColors.ink,
  tutorialBg: HeavyColors.cream,
  tutorialFg: HeavyColors.ink,
  badgeBg: HeavyColors.gold,
  badgeFg: HeavyColors.ink,
  hairline: HeavyColors.cream.withValues(alpha: .22),
  shadow: HeavyColors.ink,
);

class HeavyTabletRules extends StatelessWidget {
  const HeavyTabletRules({super.key});

  @override
  Widget build(BuildContext context) => UsageTelemetryView.rulebook(
    gameId: HeavyCommands.id,
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: heavyRulePalette,
      content: heavyRuleContent,
    ),
  );
}

class HeavyPhoneRules extends StatelessWidget {
  const HeavyPhoneRules({super.key});

  @override
  Widget build(BuildContext context) => UsageTelemetryView.rulebook(
    gameId: HeavyCommands.id,
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: heavyRulePalette,
      content: heavyRuleContent,
    ),
  );
}

GameRuleSummaryContent heavyRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final stone = tablet ? 78.0 : 44.0, chip = tablet ? 62.0 : 36.0;
  Widget porter(HeavyPiece piece, double width) => HeavyPieceView(
    piece,
    size: Size(width, width * piece.size.height / piece.size.width),
    scale: width / piece.size.width,
  );
  return GameRuleSummaryContent(
    start: GameRuleStep(
      label: tablet ? GameRuleCopy.start : null,
      // 칸이 좁은 언어에서는 그림을 줄입니다.
      art: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HeavyStoneView(0, size: stone * .8),
            HeavyStoneView(3, size: stone * .8),
            HeavyStoneView(6, size: stone * .8),
          ],
        ),
      ),
      title: GameLocale.select(
        ko: '돌 일곱, 칩 일곱',
        en: 'Seven stones, seven chips',
        zhHans: '七块石头，七个筹码',
        zhHant: '七塊石頭，七個籌碼',
      ),
      body: GameLocale.select(
        ko: '돌은 0부터 6까지예요. 8라운드에 모두 새로 받아요',
        en: 'Stones run 0 to 6. You get a fresh set in round 8',
        zhHans: '石头从0到6，第8轮全部重新领取',
        zhHant: '石頭從0到6，第8輪全部重新領取',
      ),
    ),
    turn: GameRuleChoice(
      label: tablet
          ? GameLocale.select(
              ko: '돌과 칩을 몰래 내고, 내 차례에 하나를 골라요',
              en: 'Play in secret, then choose on your turn',
              zhHans: '先暗选石头和筹码，轮到自己时二选一',
              zhHant: '先暗選石頭和籌碼，輪到自己時二選一',
            )
          : '',
      options: [
        GameRuleStep(
          art: HeavyChipView(
            HeavyChip.green,
            size: chip * 1.35,
            child: HeavyStoneView(4, size: chip),
          ),
          title: GameLocale.select(
            ko: '놓기',
            en: 'Place',
            zhHans: '放下',
            zhHant: '放下',
          ),
          body: GameLocale.select(
            ko: '칩 색과 같은 짐꾼에게 놓아요',
            en: 'On the porter that matches your chip',
            zhHans: '放到与筹码同色的搬运工身上',
            zhHant: '放到與籌碼同色的搬運工身上',
          ),
        ),
        GameRuleStep(
          art: Icon(
            Icons.redo_rounded,
            size: chip * 1.3,
            color: HeavyColors.cream,
          ),
          title: GameLocale.select(
            ko: '패스',
            en: 'Pass',
            zhHans: '跳过',
            zhHant: '跳過',
          ),
          body: GameLocale.select(
            ko: '모두 놓은 뒤 거꾸로 놓아요',
            en: 'Place last, in reverse order',
            zhHans: '等大家放完，再倒序放',
            zhHant: '等大家放完，再倒序放',
          ),
        ),
      ],
    ),
    result: GameRuleStep(
      label: tablet
          ? GameLocale.select(
              ko: '합이 13이 되면',
              en: 'At 13 or more',
              zhHans: '总和达到13',
              zhHant: '總和達到13',
            )
          : null,
      art: porter(HeavyPieces.turtleBody, tablet ? 104 : 58),
      title: GameLocale.select(
        ko: '가라앉아요!',
        en: 'It sinks!',
        zhHans: '沉没！',
        zhHant: '沉沒！',
      ),
      body: GameLocale.select(
        ko: '있던 돌의 수만큼 벌점을 받아요',
        en: 'Take one penalty per stone it carried',
        zhHans: '原有几块石头就罚几分',
        zhHant: '原有幾塊石頭就罰幾分',
      ),
    ),
    notes: [
      GameRuleNote(
        art: HeavyChipView(HeavyChip.rainbow, size: chip),
        title: GameLocale.select(
          ko: '무지개 칩은 가장 먼저',
          en: 'Rainbow goes first',
          zhHans: '彩虹筹码最先放',
          zhHant: '彩虹籌碼最先放',
        ),
        body: GameLocale.select(
          ko: '아무 짐꾼에게나 놓아요. 그다음은 무거운 돌부터예요',
          en: 'On any porter. Then heavier stones first',
          zhHans: '放哪都行，之后从重石头开始',
          zhHant: '放哪都行，之後從重石頭開始',
        ),
      ),
      GameRuleNote(
        art: HeavyStoneView(6, size: chip),
        title: GameLocale.select(
          ko: '14라운드 뒤 벌점이 가장 적으면 승리',
          en: 'Fewest penalties after 14 rounds wins',
          zhHans: '14轮后罚分最少者获胜',
          zhHant: '14輪後罰分最少者獲勝',
        ),
        body: GameLocale.select(
          ko: '벌점이 같으면 먼저 받은 사람이 앞서요',
          en: 'Ties go to whoever took theirs earlier',
          zhHans: '罚分相同，先被罚的人名次靠前',
          zhHant: '罰分相同，先被罰的人名次靠前',
        ),
      ),
    ],
  );
}
