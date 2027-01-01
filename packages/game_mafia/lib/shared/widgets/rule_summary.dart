import 'package:flutter/material.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';
import 'package:game_mafia/shared/widgets/role_art.dart';

/// 마피아 규칙 요약판의 색입니다.
final GameRulePalette mafiaRulePalette = GameRulePalette(
  ground: MafiaColors.note,
  panel: MafiaColors.paper,
  line: MafiaColors.ink,
  fg: MafiaColors.ink,
  dim: MafiaColors.ink.withValues(alpha: .92),
  accent: MafiaColors.red,
  button: MafiaColors.red,
  buttonFg: Colors.white,
  tutorialBg: MafiaColors.ink,
  tutorialFg: MafiaColors.note,
  badgeBg: MafiaColors.red,
  badgeFg: Colors.white,
  hairline: MafiaColors.ink.withValues(alpha: .2),
  shadow: MafiaColors.ink,
);

class MafiaTabletRules extends StatelessWidget {
  const MafiaTabletRules({super.key});

  @override
  Widget build(BuildContext context) => UsageTelemetryView.rulebook(
    gameId: MafiaCommands.id,
    device: 'tablet',
    child: TabletGameRuleSummary(
      palette: mafiaRulePalette,
      content: mafiaRuleContent,
    ),
  );
}

class MafiaPhoneRules extends StatelessWidget {
  const MafiaPhoneRules({super.key});

  @override
  Widget build(BuildContext context) => UsageTelemetryView.rulebook(
    gameId: MafiaCommands.id,
    device: 'phone',
    child: PhoneGameRuleSummary(
      palette: mafiaRulePalette,
      content: mafiaRuleContent,
    ),
  );
}

GameRuleSummaryContent mafiaRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  final face = tablet ? 84.0 : 46.0;
  Widget person(String characterId, MafiaRole role, [double scale = 1]) =>
      Padding(
        padding: EdgeInsets.only(top: face * .22 * scale),
        child: MafiaRoleFace(
          characterId: characterId,
          role: role,
          size: face * scale,
        ),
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
            person('cat', MafiaRole.mafia, .8),
            person('bee', MafiaRole.police, .8),
            person('hedgehog', MafiaRole.doctor, .8),
          ],
        ),
      ),
      title: GameLocale.select(
        ko: '몰래 역할 받기',
        en: 'Get a secret role',
        zhHans: '秘密领取身份',
        zhHant: '秘密領取身分',
      ),
      body: GameLocale.select(
        ko: '6명부터는 마피아가 2명이에요',
        en: 'There are two Mafia from 6 players',
        zhHans: '6人起有2名黑手党',
        zhHant: '6人起有2名黑手黨',
      ),
    ),
    turn: GameRuleChoice(
      link: GameLocale.select(ko: '다음', en: 'then', zhHans: '然后', zhHant: '然後'),
      label: tablet
          ? GameLocale.select(
              ko: '밤과 낮을 되풀이해요',
              en: 'Night and day take turns',
              zhHans: '夜晚与白天交替进行',
              zhHant: '夜晚與白天交替進行',
            )
          : '',
      options: [
        GameRuleStep(
          art: Icon(
            Icons.nightlight_round,
            size: tablet ? 78 : 46,
            color: MafiaColors.nightPanel,
          ),
          title: GameLocale.select(
            ko: '밤',
            en: 'Night',
            zhHans: '夜晚',
            zhHant: '夜晚',
          ),
          body: GameLocale.select(
            ko: '마피아는 노리고, 경찰은 조사하고, 의사는 지켜요',
            en: 'Mafia strikes, Police investigates, Doctor protects',
            zhHans: '黑手党下手，警察查验，医生保护',
            zhHant: '黑手黨下手，警察查驗，醫生保護',
          ),
        ),
        GameRuleStep(
          art: Icon(
            Icons.wb_sunny_rounded,
            size: tablet ? 78 : 46,
            color: const Color(0xFFE08A1E),
          ),
          title: GameLocale.select(
            ko: '낮',
            en: 'Day',
            zhHans: '白天',
            zhHant: '白天',
          ),
          body: GameLocale.select(
            ko: '60초 동안 이야기하고 투표해요',
            en: 'Talk for 60 seconds, then vote',
            zhHans: '讨论60秒后投票',
            zhHant: '討論60秒後投票',
          ),
        ),
      ],
    ),
    result: GameRuleStep(
      label: tablet
          ? GameLocale.select(
              ko: '투표 결과',
              en: 'The vote',
              zhHans: '投票结果',
              zhHant: '投票結果',
            )
          : null,
      art: person('bear', MafiaRole.citizen),
      title: GameLocale.select(
        ko: '가장 많은 표를 받으면 탈락',
        en: 'Most votes leaves',
        zhHans: '得票最多者出局',
        zhHant: '得票最多者出局',
      ),
      body: GameLocale.select(
        ko: '투표로 나간 사람만 역할을 밝혀요. 동점이면 아무도 안 나가요',
        en: 'Only they reveal their role. Nobody leaves on a tie',
        zhHans: '只有被投出的人公开身份，平票则无人出局',
        zhHant: '只有被投出的人公開身分，平票則無人出局',
      ),
    ),
    notes: [
      GameRuleNote(
        art: person('owl', MafiaRole.police, .7),
        title: GameLocale.select(
          ko: '시민은 마피아를 모두 찾으면 승리',
          en: 'Citizens win by finding every Mafia',
          zhHans: '市民找出所有黑手党即获胜',
          zhHant: '市民找出所有黑手黨即獲勝',
        ),
        body: GameLocale.select(
          ko: '탈락해도 우리 편이 이기면 함께 이겨요',
          en: 'You win with your side even if you are out',
          zhHans: '出局后己方获胜也算赢',
          zhHant: '出局後己方獲勝也算贏',
        ),
      ),
      GameRuleNote(
        art: person('kindbear', MafiaRole.mafia, .7),
        title: GameLocale.select(
          ko: '마피아는 시민과 수가 같아지면 승리',
          en: 'Mafia win when they equal the citizens',
          zhHans: '黑手党人数与市民相同即获胜',
          zhHant: '黑手黨人數與市民相同即獲勝',
        ),
        body: GameLocale.select(
          ko: '둘이면 같은 사람을 골라야 노릴 수 있어요',
          en: 'Two Mafia must pick the same target',
          zhHans: '两名黑手党必须选同一个目标',
          zhHant: '兩名黑手黨必須選同一個目標',
        ),
      ),
    ],
  );
}
