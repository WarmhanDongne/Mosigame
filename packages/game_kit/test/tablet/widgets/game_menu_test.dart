import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';

void main() {
  Future<void> pump(WidgetTester tester, {bool fromBottom = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1194, 834);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabletGameMenu(
            fromBottom: fromBottom,
            rules: (_) =>
                const SizedBox(key: ValueKey('rules'), width: 600, height: 400),
            settings: (_) => const SizedBox(),
          ),
        ),
      ),
    );
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.text('메뉴'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('규칙 창은 화면 가운데에 열리고 메뉴는 접힌다', (tester) async {
    await pump(tester);
    await openMenu(tester);
    await tester.tap(find.text('규칙'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byKey(const ValueKey('rules'))),
      const Offset(597, 417),
    );
    expect(find.text('메뉴'), findsOneWidget);
  });

  testWidgets('바깥을 누르거나 4초가 지나면 스스로 접힌다', (tester) async {
    await pump(tester);
    await openMenu(tester);
    await tester.tapAt(const Offset(100, 600));
    await tester.pumpAndSettle();
    expect(find.text('규칙'), findsNothing);

    await openMenu(tester);
    await tester.pump(TabletGameMenu.openFor);
    await tester.pumpAndSettle();
    expect(find.text('규칙'), findsNothing);
  });

  testWidgets('아래 가장자리에도 붙는다', (tester) async {
    await pump(tester, fromBottom: true);
    final tab = tester.getRect(find.byKey(const ValueKey('game-menu-tab')));
    expect(tab.bottom, 834);
    await openMenu(tester);
    expect(tester.getRect(find.text('규칙')).bottom, lessThan(834));
  });
}
