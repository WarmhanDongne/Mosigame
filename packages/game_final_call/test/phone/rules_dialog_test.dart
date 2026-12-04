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
  for (final (:screen, :textScale) in [
    (screen: const Size(320, 568), textScale: 1.0),
    (screen: const Size(360, 640), textScale: 1.0),
    (screen: const Size(375, 812), textScale: 1.0),
    (screen: const Size(390, 844), textScale: 1.0),
    (screen: const Size(430, 932), textScale: 1.0),
    (screen: const Size(568, 320), textScale: 1.0),
    (screen: const Size(640, 360), textScale: 1.0),
    (screen: const Size(812, 375), textScale: 1.0),
    (screen: const Size(844, 390), textScale: 1.0),
    (screen: const Size(932, 430), textScale: 1.0),
    (screen: const Size(320, 568), textScale: 1.15),
    (screen: const Size(568, 320), textScale: 1.15),
  ]) {
    testWidgets('파이널콜 긴 설명 3개는 $screen $textScale배 글자에서도 두 줄로 표시한다', (
      tester,
    ) async {
      final cardCopy = screen.width > screen.height
          ? '덱이나 공개 카드에서 1장을\n가져와 내 카드와 바꾸거나 버리기'
          : '덱이나 공개 카드에서 1장을 가져와\n내 카드와 바꾸거나 버리기';
      final phoneCopies = [
        '하트 3개로 시작하고\n마주 앉은 사람이 내 팀입니다',
        cardCopy,
        '내 패에 자신 있으면\nCALL 선언',
        '나머지는 한 번 더 바꾼 뒤\n점수가 가장 낮으면 하트를 잃어요',
      ];
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const FinalCallPhoneRuleSummary(),
        ),
      );
      await tester.pump();

      for (final phoneCopy in phoneCopies) {
        final visibleCopy = phoneCopy.replaceAll('\n', ' ');
        final body = find.byWidgetPredicate(
          (widget) => widget is Text && widget.semanticsLabel == visibleCopy,
        );
        expect(body, findsOneWidget);
        final rendered = tester.widget<Text>(body);
        expect(rendered.data!.replaceAll('\u2060', ''), phoneCopy);
        expect(rendered.data, contains('\u2060'));
        if (phoneCopy.contains('가져와')) {
          expect(rendered.data, contains('가\u2060져\u2060와'));
        }
        final availableWidth = tester.getSize(body).width;
        final painter = TextPainter(
          text: TextSpan(text: rendered.data, style: rendered.style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(tester.element(body)),
          locale: Localizations.maybeLocaleOf(tester.element(body)),
          maxLines: rendered.maxLines,
        )..layout(maxWidth: availableWidth);
        final lineWidths = phoneCopy.split('\n').map((line) {
          final linePainter = TextPainter(
            text: TextSpan(text: line, style: rendered.style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(tester.element(body)),
            locale: Localizations.maybeLocaleOf(tester.element(body)),
          )..layout();
          return linePainter.width;
        }).toList();
        expect(rendered.maxLines, 2);
        expect(
          painter.didExceedMaxLines,
          isFalse,
          reason: '$phoneCopy: available=$availableWidth, lines=$lineWidths',
        );
        expect(painter.computeLineMetrics().length, 2);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('태블릿에서도 파이널콜 긴 설명 3개를 지정된 두 줄로 모두 표시한다', (tester) async {
    const copies = [
      '하트 3개로 시작하고\n마주 앉은 사람이 내 팀입니다',
      '덱이나 공개 카드에서 1장을 가져와\n내 카드와 바꾸거나 버리기',
      '내 패에 자신 있으면\nCALL 선언',
      '나머지는 한 번 더 바꾼 뒤\n점수가 가장 낮으면 하트를 잃어요',
    ];
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: TabletGameRuleSummary(
          palette: finalCallRulePalette,
          content: finalCallRuleContent,
        ),
      ),
    );
    await tester.pump();

    for (final copy in copies) {
      final body = find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.semanticsLabel == copy.replaceAll('\n', ' '),
      );
      expect(body, findsOneWidget);
      final rendered = tester.widget<Text>(body);
      final painter = TextPainter(
        text: TextSpan(text: rendered.data, style: rendered.style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(tester.element(body)),
        locale: Localizations.maybeLocaleOf(tester.element(body)),
        maxLines: rendered.maxLines,
      )..layout(maxWidth: tester.getSize(body).width);
      expect(rendered.data!.replaceAll('\u2060', ''), copy);
      expect(painter.didExceedMaxLines, isFalse);
      expect(painter.computeLineMetrics().length, 2);
    }
    expect(tester.takeException(), isNull);
  });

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
