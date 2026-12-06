import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/tablet/widgets/game_side_bar.dart';

void main() {
  testWidgets('태블릿 게임 모달은 화면 정중앙에 열린다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1194, 834);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topRight,
            child: TabletGameSideBar(
              animateEntry: false,
              roleIcon: const Icon(Icons.menu_book),
              settingIcon: const Icon(Icons.settings),
              roleDialogBuilder: (_) => const SizedBox(
                key: ValueKey('game-rule-dialog-content'),
                width: 600,
                height: 400,
              ),
              settingDialogBuilder: (_) =>
                  const SizedBox(width: 600, height: 400),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(IconButton).first);
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(find.byKey(const ValueKey('game-rule-dialog-content'))),
      const Offset(597, 417),
    );
  });
}
