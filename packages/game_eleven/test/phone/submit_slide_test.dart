// 밀어서 제출: 85%를 넘겨야 내고, 덜 밀거나 그냥 누르면 내지 않는다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/widgets/submit_slide.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';

import '../support/eleven_test_support.dart';

void main() {
  setUpAll(loadElevenTestFonts);

  final knob = find.byKey(const ValueKey('eleven-phone-submit'));
  late int submitted;

  Future<void> pump(WidgetTester tester) async {
    submitted = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ElevenSubmitSlide(
              tileLabel: '백 7',
              onSubmit: () => submitted++,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('끝까지 밀면 한 번 제출한다', (tester) async {
    await pump(tester);
    expect(find.text('밀어서 백 7 제출'), findsOneWidget);
    await tester.drag(knob, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(submitted, 1);
  });

  testWidgets('덜 밀면 제자리로 돌아온다', (tester) async {
    await pump(tester);
    final home = tester.getTopLeft(knob);
    const under =
        ElevenRoomMotion.slideTravel * ElevenRoomMotion.slideCommit - 2;
    await tester.drag(knob, const Offset(under, 0));
    await tester.pumpAndSettle();
    expect(submitted, 0);
    expect(tester.getTopLeft(knob), home);
  });

  testWidgets('그냥 누르면 제출하지 않고 손잡이가 살짝 움직인다', (tester) async {
    await pump(tester);
    final home = tester.getTopLeft(knob);
    await tester.tap(knob);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getTopLeft(knob).dx, greaterThan(home.dx + 4));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(knob), home);
    expect(submitted, 0);
  });

  testWidgets('화면 읽기에서는 두 번 탭으로 제출한다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    tester.semantics.tap(find.semantics.byLabel('오른쪽으로 밀어서 백 7 제출'));
    await tester.pump();
    expect(submitted, 1);
    semantics.dispose();
  });
}
