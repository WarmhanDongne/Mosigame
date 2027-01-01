import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';
import 'package:game_russian_roulette/src/rule_summary.dart'; // ignore: implementation_imports
import 'package:game_yut/src/hanok/rule_summary.dart'; // ignore: implementation_imports

import 'layout_sweep.dart';

final _rules =
    <String, (GameRulePalette, GameRuleSummaryContent Function(GameRuleSize))>{
      '파이널콜': (finalCallRulePalette, finalCallRuleContent),
      '라이어스': (liarsPokerRulePalette, liarsPokerRuleContent),
      '러시안룰렛': (russianRouletteRulePalette, russianRouletteRuleContent),
      '일레븐': (elevenRulePalette, elevenRuleContent),
      '윷놀이': (hanokRulePalette, (size) => hanokRuleContent('yut', size)),
      '전략윷놀이': (
        hanokRulePalette,
        (size) => hanokRuleContent('strategy_yut', size),
      ),
    };

/// 부채처럼 겹쳐 편 카드의 숫자입니다.
final _fan = RegExp(r'판이 글자를 가림 \| "\d+" ← "\d+"');

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '규칙 휴대폰',
    allow: _fan,
    devices: [...sweepPhones, ...sweepPhonesLandscape],
    scenes: () => {
      for (final MapEntry(key: name, value: (palette, content))
          in _rules.entries)
        name: LayoutScene(
          () => PhoneGameRuleSummary(palette: palette, content: content),
        ),
    },
  );
  sweepLayouts(
    '규칙 태블릿',
    allow: _fan,
    devices: sweepTablets,
    scenes: () => {
      for (final MapEntry(key: name, value: (palette, content))
          in _rules.entries)
        name: LayoutScene(
          () => TabletGameRuleSummary(
            palette: palette,
            content: content,
            onReplayTutorial: () async {},
          ),
        ),
    },
  );
}
