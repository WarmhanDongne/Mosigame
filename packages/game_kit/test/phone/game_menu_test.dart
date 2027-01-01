import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/phone/widgets/game_menu.dart';

void main() {
  testWidgets('메뉴를 누르면 규칙과 나가기가 나오고, 고른 것만 열린다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Offset? left;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: PhoneGameMenu(
              rules: (_) => const Text('규칙 화면'),
              onExit: (origin) => left = origin,
            ),
          ),
        ),
      ),
    );
    final button = find.byType(PhoneGameMenu);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('규칙'), findsOneWidget);
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(left, tester.getCenter(button));
    expect(find.text('규칙'), findsNothing);

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('규칙'));
    await tester.pumpAndSettle();
    expect(find.text('규칙 화면'), findsOneWidget);
  });
}
