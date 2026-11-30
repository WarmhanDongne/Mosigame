import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/phone/widgets/top_bar.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(844, 390);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showFinalCallRules(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('휴대폰 규칙 요약판은 한 화면에 세 단계와 아래 칸을 모두 보여 준다', (tester) async {
    await _open(tester);
    expect(find.byType(FinalCallPhoneRuleSummary), findsOneWidget);
    for (final text in [
      '4장씩 받기',
      '내 차례에는 둘 중 하나',
      '한 장 가져오기',
      'CALL!',
      'CALL하면 공개',
      '마지막 팀까지 살아남으세요',
    ]) {
      expect(find.text(text), findsWidgets);
    }
    expect(find.text('게임 설명 다시 보기'), findsNothing);
    expect(find.text('알겠어요'), findsOneWidget);
    // ①·③도 ②처럼 머리글이 있고, 휴대폰에는 번호 동그라미가 없습니다.
    expect(find.text('게임 시작'), findsOneWidget);
    expect(find.text('라운드 끝'), findsOneWidget);
    expect(find.byType(GameRuleBadge), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 규칙 요약판은 닫기·알겠어요·판 바깥을 누르면 닫힌다', (tester) async {
    await _open(tester);
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(FinalCallPhoneRuleSummary), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.byType(FinalCallPhoneRuleSummary), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byType(FinalCallPhoneRuleSummary), findsNothing);
  });
}
