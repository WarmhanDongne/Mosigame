import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';

final _palette = GameRulePalette(
  ground: MosiColors.cream,
  panel: MosiColors.white,
  line: MosiColors.ink,
  fg: MosiColors.navy,
  dim: MosiColors.navy.withValues(alpha: .94),
  accent: MosiColors.violet,
  button: MosiColors.lime,
  buttonFg: MosiColors.navy,
  tutorialBg: MosiColors.sun,
  tutorialFg: MosiColors.navy,
  badgeBg: MosiColors.violet,
  badgeFg: MosiColors.white,
  hairline: MosiColors.navy.withValues(alpha: .22),
  shadow: MosiColors.ink,
);

GameRuleSummaryContent _content(GameRuleSize size) =>
    const GameRuleSummaryContent(
      start: GameRuleStep(
        art: Icon(Icons.style_rounded),
        label: '게임 시작',
        title: '카드 받기',
        body: '카드를 나눠 받아요',
      ),
      turn: GameRuleChoice(
        label: '내 차례에는 둘 중 하나',
        options: [
          GameRuleStep(
            art: Icon(Icons.add_card_rounded),
            title: '카드 가져오기',
            body: '한 장을 가져와요',
          ),
          GameRuleStep(
            art: Icon(Icons.campaign_rounded),
            title: '선언하기',
            body: '자신 있으면 선언해요',
          ),
        ],
      ),
      result: GameRuleStep(
        art: Icon(Icons.emoji_events_rounded),
        label: '라운드 끝',
        title: '결과 확인',
        body: '결과를 확인해요',
      ),
      notes: [
        GameRuleNote(
          art: Icon(Icons.info_outline_rounded),
          title: '꼭 알아두세요',
          body: '마지막까지 살아남으세요',
        ),
      ],
    );

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Size screen,
    required Widget child,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    await tester.pump();
  }

  testWidgets('태블릿 룰북 판은 화면 전체를 사용한다', (tester) async {
    const screen = Size(1194, 834);
    await pump(
      tester,
      screen: screen,
      child: TabletGameRuleSummary(palette: _palette, content: _content),
    );

    final frame = find.byKey(const Key('tablet-rule-summary-fullscreen'));
    expect(tester.getTopLeft(frame), Offset.zero);
    expect(tester.getSize(frame), screen);
    expect(tester.takeException(), isNull);
  });

  for (final screen in [const Size(390, 844), const Size(844, 390)]) {
    testWidgets('휴대폰 룰북은 $screen 전체를 쓰고 확인 버튼을 오른쪽 아래에 둔다', (tester) async {
      await pump(
        tester,
        screen: screen,
        child: PhoneGameRuleSummary(palette: _palette, content: _content),
      );

      final frame = find.byKey(const Key('phone-rule-summary-fullscreen'));
      expect(tester.getTopLeft(frame), Offset.zero);
      expect(tester.getSize(frame), screen);

      final ok = find.bySemanticsLabel('알겠어요');
      expect(tester.getSize(ok).width, 136);
      // 화면 테두리 3px 안쪽에서 오른쪽 14px·아래 12px 여백을 둡니다.
      expect(tester.getBottomRight(ok).dx, screen.width - 17);
      expect(tester.getBottomRight(ok).dy, screen.height - 15);
      expect(tester.takeException(), isNull);
    });
  }
}
