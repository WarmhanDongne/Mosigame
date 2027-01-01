import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

String _plain(String value) =>
    value.replaceAll('\u2060', '').replaceAll('\u00a0', ' ');

void main() {
  Future<void> pump(WidgetTester tester, double width, Widget child) =>
      tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      );

  /// 화면에 그려진 줄입니다.
  List<String> lines(WidgetTester tester) {
    final paragraph = tester.renderObject<RenderBox>(find.byType(RichText));
    final rich = tester.widget<RichText>(find.byType(RichText));
    final painter = TextPainter(
      text: rich.text,
      textDirection: TextDirection.ltr,
      textScaler: rich.textScaler,
    )..layout(maxWidth: paragraph.constraints.maxWidth);
    final text = rich.text.toPlainText(includeSemanticsLabels: false);
    final starts = <int>[
      for (final line in painter.computeLineMetrics())
        painter
            .getPositionForOffset(
              Offset(0, line.baseline - line.ascent + line.height / 2),
            )
            .offset,
      text.length,
    ];
    final result = <String>[
      for (var i = 0; i + 1 < starts.length; i++)
        _plain(text.substring(starts[i], starts[i + 1])).trim(),
    ];
    painter.dispose();
    return result;
  }

  const sentence = '태블릿 게임 목록에서 바로 플레이할 수 있어요';

  for (final spacing in <double>[0, -.5, 2]) {
    testWidgets('어느 폭에서도 단어 중간에서 줄이 바뀌지 않는다 (자간 $spacing)', (tester) async {
      for (var width = 120.0; width < 420; width += 7) {
        await pump(
          tester,
          width,
          MosiText(
            sentence,
            style: TextStyle(fontSize: 16, letterSpacing: spacing),
          ),
        );
        final shown = lines(tester);
        expect(shown.join(' '), sentence, reason: '$width: $shown');
        if (shown.length > 1) {
          expect(shown.last, isNot('있어요'), reason: '$width: $shown');
        }
      }
    });

    testWidgets('이음표를 넣어도 글의 폭은 그대로다 (자간 $spacing)', (tester) async {
      final style = TextStyle(fontSize: 16, letterSpacing: spacing);
      await pump(
        tester,
        2000,
        UnconstrainedBox(child: Text(sentence, style: style)),
      );
      final before = tester.getSize(find.byType(RichText));
      await pump(
        tester,
        2000,
        UnconstrainedBox(child: MosiText(sentence, style: style)),
      );
      expect(
        tester.getSize(find.byType(RichText)).width,
        moreOrLessEquals(before.width, epsilon: .5),
      );
    });
  }

  testWidgets('찾기와 읽어 주기는 원래 글을 쓴다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, 150, const MosiText(sentence));
    expect(find.text(sentence), findsOneWidget);
    expect(find.bySemanticsLabel(sentence), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('여러 모양을 섞은 글도 단어를 지킨다', (tester) async {
    for (final spacing in <double>[0, 1]) {
      await pump(
        tester,
        170,
        MosiText.rich(
          const TextSpan(
            text: '카드를 한 장 ',
            children: <InlineSpan>[
              TextSpan(
                text: '뒤집어서 보여 주세요',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          style: TextStyle(fontSize: 16, letterSpacing: spacing),
        ),
      );
      expect(lines(tester).join(' '), '카드를 한 장 뒤집어서 보여 주세요');
    }
  });

  test('바꿀 것이 없는 글은 그대로 돌려준다', () {
    for (final value in <String>['있어요', 'Play now', '请扫描二维码 加入', '3 / 4', '']) {
      expect(identical(mosiWrapWords(value), value), isTrue, reason: value);
    }
  });

  test('짧은 마지막 단어는 앞 단어와 묶고, 구분 기호 뒤에서는 나눌 수 있다', () {
    expect(
      mosiWrapWords('숫자를 몰래 정해요.'),
      endsWith('래\u00a0정\u2060해\u2060요\u2060.'),
    );
    expect(mosiWrapWords('다시 시작'), isNot(contains('\u00a0')));
    expect(mosiKeepWords('수집·이용 동의'), startsWith('수\u2060집\u2060·이\u2060용'));
    expect(mosiKeepWords('좋아 ❤️ 요'), contains('❤️'));
    expect(mosiKeepWords(mosiKeepWords(sentence)), mosiKeepWords(sentence));
  });
}
