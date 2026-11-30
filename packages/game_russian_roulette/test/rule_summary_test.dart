import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_russian_roulette/src/rule_summary.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(844, 390)]) {
    testWidgets('휴대폰 규칙 요약판은 $size에서 넘치지 않고 머리글만 둔다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: RussianRoulettePhoneRuleSummary()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('매 턴, 30초 안에 몰래 셋 중 하나'), findsOneWidget);
      expect(find.text('알겠어요'), findsOneWidget);
      expect(find.text('게임 설명 다시 보기'), findsNothing);
      expect(find.byType(GameRuleBadge), findsNothing);
      if (size.width > size.height) {
        expect(find.text('게임 시작'), findsOneWidget);
        expect(find.text('모두 고르면'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('러시안 룰렛 요약판은 크림 바탕에 먹색 글씨를 쓴다', () {
    final palette = russianRouletteRulePalette;
    expect(palette.ground, const Color(0xFFF4EDE0));
    expect(palette.fg, const Color(0xFF121110));
    expect(palette.dim.a, greaterThanOrEqualTo(.9));
  });
}
