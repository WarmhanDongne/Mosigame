import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_balanced_text.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';
import 'package:game_russian_roulette/src/rule_summary.dart';

List<String> _mainCopy(GameRuleSummaryContent content) => [
  content.start.body,
  ...content.turn.options.map((option) => option.body),
  content.result.body,
];

void _expectTabletOnlyStepHeadings(
  GameRuleSummaryContent tablet,
  GameRuleSummaryContent portrait,
  GameRuleSummaryContent landscape,
) {
  expect(tablet.start.label, isNotEmpty);
  expect(tablet.turn.label, isNotEmpty);
  expect(tablet.result.label, isNotEmpty);
  for (final phone in [portrait, landscape]) {
    expect(phone.start.label, isNull);
    expect(phone.turn.label, isEmpty);
    expect(phone.result.label, isNull);
  }
}

void main() {
  setUp(() => GameLocale.current = const Locale('ko'));

  test('파이널콜 긴 설명 4개는 모든 기기에서 지정된 두 줄을 사용한다', () {
    final tablet = finalCallRuleContent(GameRuleSize.tablet);
    final portrait = finalCallRuleContent(GameRuleSize.phonePortrait);
    final landscape = finalCallRuleContent(GameRuleSize.phoneLandscape);

    expect(portrait.start.body, '하트 3개로 시작하고\n마주 앉은 사람이 내 팀입니다');
    expect(
      portrait.turn.options.first.body,
      '덱이나 공개 카드에서 1장을 가져와\n내 카드와 바꾸거나 버리기',
    );
    expect(portrait.result.body, '나머지는 한 번 더 바꾼 뒤\n점수가 가장 낮으면 하트를 잃어요');
    expect(_mainCopy(tablet), _mainCopy(portrait));
    expect(
      landscape.turn.options.first.body,
      '덱이나 공개 카드에서 1장을\n가져와 내 카드와 바꾸거나 버리기',
    );
    expect(
      _mainCopy(landscape).map((text) => text.replaceAll('\n', ' ')).toList(),
      _mainCopy(portrait).map((text) => text.replaceAll('\n', ' ')).toList(),
    );
    expect(_mainCopy(tablet).where((text) => text.contains('\n')).length, 4);

    final tabletSurvival = tablet.notes.last as GameRuleNote;
    final phoneSurvival = portrait.notes.last as GameRuleNote;
    expect(phoneSurvival.body, tabletSurvival.body);
    // 팀 팁은 룰북에서 뺐습니다.
    expect(phoneSurvival.below, isNull);
    expect(tabletSurvival.below, isNull);
  });

  test('파이널콜은 휴대폰에서만 세 단계 보조 머리글을 숨긴다', () {
    final tablet = finalCallRuleContent(GameRuleSize.tablet);
    final portrait = finalCallRuleContent(GameRuleSize.phonePortrait);
    final landscape = finalCallRuleContent(GameRuleSize.phoneLandscape);
    _expectTabletOnlyStepHeadings(tablet, portrait, landscape);
  });

  test('라이어스 룰북 문장은 강제 줄바꿈 없이 기기별로 동일하다', () {
    final tablet = liarsPokerRuleContent(GameRuleSize.tablet);
    final portrait = liarsPokerRuleContent(GameRuleSize.phonePortrait);
    final landscape = liarsPokerRuleContent(GameRuleSize.phoneLandscape);

    expect(_mainCopy(portrait), _mainCopy(tablet));
    expect(_mainCopy(landscape), _mainCopy(tablet));
    expect(_mainCopy(tablet).every((text) => !text.contains('\n')), isTrue);
    _expectTabletOnlyStepHeadings(tablet, portrait, landscape);
  });

  test('러시안 룰렛 핵심 문장은 강제 줄바꿈 없이 기기별로 동일하다', () {
    final tablet = russianRouletteRuleContent(GameRuleSize.tablet);
    final portrait = russianRouletteRuleContent(GameRuleSize.phonePortrait);
    final landscape = russianRouletteRuleContent(GameRuleSize.phoneLandscape);

    expect(_mainCopy(portrait), _mainCopy(tablet));
    expect(_mainCopy(landscape), _mainCopy(tablet));
    expect(_mainCopy(tablet).every((text) => !text.contains('\n')), isTrue);
    _expectTabletOnlyStepHeadings(tablet, portrait, landscape);
  });

  testWidgets('러시안 룰렛 승리 설명도 휴대폰과 태블릿에 모두 표시한다', (tester) async {
    const copy = '총에 맞으면 탈락하고 끝까지 남은 한 명이 이깁니다';
    final tablet = russianRouletteRuleContent(GameRuleSize.tablet);
    final phone = russianRouletteRuleContent(GameRuleSize.phonePortrait);

    Future<void> pumpNote(Widget note, GameRuleSize size) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: GameRuleScope(
              palette: russianRouletteRulePalette,
              size: size,
              child: SizedBox(width: 500, child: note),
            ),
          ),
        ),
      );
    }

    await pumpNote(tablet.notes.last, GameRuleSize.tablet);
    expect(
      tester
          .widgetList<MosiText>(find.byType(MosiText))
          .any((text) => text.data?.replaceAll('\u2060', '') == copy),
      isTrue,
    );

    await pumpNote(phone.notes.single, GameRuleSize.phonePortrait);
    expect(
      tester
          .widgetList<MosiText>(find.byType(MosiText))
          .any((text) => text.data?.replaceAll('\u2060', '') == copy),
      isTrue,
    );
  });

  testWidgets('튜토리얼 핵심 문구와 보조 문구는 모두 최대 두 줄이다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 220,
          child: TutorialPhaseCaption(
            phases: [('시간 안에 못 고르면 아무것도 안 하기가 자동 선택돼요', Duration.zero)],
            sub: '태블릿과 함께 봐요',
            style: TextStyle(fontSize: 20),
          ),
        ),
      ),
    );

    final captions = tester.widgetList<MosiBalancedText>(
      find.byType(MosiBalancedText),
    );
    expect(captions, hasLength(2));
    expect(captions.every((caption) => caption.maxLines == 2), isTrue);
  });
}
