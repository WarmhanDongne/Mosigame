import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

void main() {
  Future<Rect> paint(WidgetTester tester, String text) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 80,
            height: 30,
            child: MosiFitText(text, style: const TextStyle(fontSize: 20)),
          ),
        ),
      ),
    );
    return tester.getRect(find.byType(RichText));
  }

  testWidgets('긴 닉네임은 자르지 않고 칸 안에 들어가게 줄인다', (tester) async {
    final rect = await paint(tester, 'WWWWWWWW');
    final box = tester.getRect(find.byType(MosiFitText));
    expect(rect.width, lessThanOrEqualTo(box.width + .01));
    expect(rect.height, lessThan(20));
  });

  testWidgets('짧은 글은 줄이지 않는다', (tester) async {
    expect((await paint(tester, 'W')).height, closeTo(20, 10));
    expect(tester.takeException(), isNull);
  });
}
