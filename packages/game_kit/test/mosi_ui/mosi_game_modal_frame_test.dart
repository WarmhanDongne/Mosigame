import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_game_modal.dart';

void main() {
  Widget frame() => MosiGameModalFrame(
    theme: MosiGameModalTheme.fromName(null),
    child: const SizedBox.expand(key: Key('content')),
  );

  Future<void> pumpWide(WidgetTester tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('showDialog에 바로 넘겨도 판이 화면 가운데에 놓인다', (tester) async {
    await pumpWide(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showDialog<void>(context: context, builder: (_) => frame()),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final rect = tester.getRect(find.byKey(const Key('content')));
    const screen = Size(2400, 1080);
    expect(rect.center.dx, moreOrLessEquals(screen.width / 2, epsilon: 12));
    expect(rect.center.dy, moreOrLessEquals(screen.height / 2, epsilon: 12));
  });

  testWidgets('Align 안에서는 판 크기만 차지해 호출한 쪽 정렬을 따른다', (tester) async {
    await pumpWide(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Align(alignment: Alignment.centerLeft, child: frame()),
      ),
    );
    final rect = tester.getRect(find.byKey(const Key('content')));
    expect(rect.left, lessThan(100));
  });
}
