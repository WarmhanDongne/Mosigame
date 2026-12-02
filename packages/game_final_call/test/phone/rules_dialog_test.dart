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
      '한 장 가져오기',
      'CALL!',
      'CALL하면 공개',
      '마지막 팀까지 살아남으세요',
    ]) {
      expect(find.text(text), findsWidgets);
    }
    expect(find.text('게임 설명 다시 보기'), findsNothing);
    expect(find.text('알겠어요'), findsOneWidget);
    // 파이널콜은 세 단계의 보조 머리글을 표시하지 않습니다.
    expect(find.text('게임 시작'), findsNothing);
    expect(find.text('내 차례에는 둘 중 하나'), findsNothing);
    expect(find.text('라운드 끝'), findsNothing);
    expect(find.byType(GameRuleBadge), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('휴대폰 규칙 요약판은 위쪽 X 없이 알겠어요로 닫힌다', (tester) async {
    await _open(tester);
    // 위쪽 X 닫기 버튼과 팀 팁은 두지 않습니다.
    expect(find.byTooltip('닫기'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.text('팀 팁'), findsNothing);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.byType(FinalCallPhoneRuleSummary), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    // 룰북 판이 전체 화면이므로 가장자리도 판 안입니다.
    expect(find.byType(FinalCallPhoneRuleSummary), findsOneWidget);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.byType(FinalCallPhoneRuleSummary), findsNothing);
  });
}
