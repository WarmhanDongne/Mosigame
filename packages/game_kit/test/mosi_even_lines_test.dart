import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

/// 여러 줄로 나뉜 글이 마지막 줄에 몇 글자만 남기지 않는지 확인합니다.
void main() {
  const note = '태블릿 게임 목록에서 바로 플레이할 수 있어요';
  const style = TextStyle(fontSize: 14, height: 1.4);

  Future<List<double>> widths(
    WidgetTester tester,
    double width, {
    String text = note,
    TextAlign align = TextAlign.end,
    int? maxLines,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: width,
            child: MosiText(
              text,
              textAlign: align,
              style: style,
              maxLines: maxLines,
            ),
          ),
        ),
      ),
    );
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    final painter = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: paragraph.constraints.maxWidth);
    final lines = [for (final m in painter.computeLineMetrics()) m.width];
    painter.dispose();
    return lines;
  }

  testWidgets('어느 폭에서도 줄 수와 자리는 그대로이고 줄 길이만 고르다', (tester) async {
    for (final width in [200.0, 240.0, 280.0, 320.0, 340.0]) {
      final lines = await widths(tester, width);
      final box = tester.getSize(find.text(note));
      expect(box.width, width);
      // 원래대로 나눴을 때와 줄 수가 같습니다.
      final plain = TextPainter(
        text: TextSpan(text: mosiWrapWords(note), style: style),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: width);
      expect(lines.length, plain.computeLineMetrics().length);
      expect(box.height, closeTo(plain.height, .01));
      plain.dispose();
      expect(lines.last, greaterThan(width * .35), reason: '$width: $lines');
    }
  });

  testWidgets('오른쪽·가운데 맞춤은 원래 칸을 기준으로 지킨다', (tester) async {
    for (final align in [TextAlign.end, TextAlign.center, TextAlign.start]) {
      await widths(tester, 300, align: align);
      final box = tester.getRect(find.text(note));
      final text = tester.getRect(find.byType(RichText));
      switch (align) {
        case TextAlign.end:
          expect(text.right, closeTo(box.right, .01));
        case TextAlign.center:
          expect(text.center.dx, closeTo(box.center.dx, .01));
        default:
          expect(text.left, closeTo(box.left, .01));
      }
    }
  });

  testWidgets('한 줄이거나 넘쳐서 줄인 글은 건드리지 않는다', (tester) async {
    await widths(tester, 700);
    expect(tester.getSize(find.byType(RichText)).width, 700);
    await widths(tester, 150, maxLines: 2);
    expect(tester.getSize(find.byType(RichText)).width, 150);
  });
}
