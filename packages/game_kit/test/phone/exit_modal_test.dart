import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';

void main() {
  testWidgets('trigger button opens the full-screen exit view', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => SharedPhoneExitModal.show(
                context,
                doorImage: const Icon(Icons.logout),
                characterId: 'frog',
                surfaceColor: Colors.black,
                primaryColor: Colors.black,
                titleColor: Colors.white,
                descriptionColor: Colors.white,
                showSurface: false,
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('게임과 그룹에서 나갈까요?'), findsOneWidget);
    expect(find.text('더 놀래요'), findsOneWidget);
    expect(find.byType(MosiFace), findsOneWidget);
  });

  testWidgets('landscape exit confirmation is visible and returns leave', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    late BuildContext gameContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            gameContext = context;
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );

    final result = SharedPhoneExitModal.show(
      gameContext,
      doorImage: const Icon(Icons.logout),
      surfaceColor: Colors.black,
      primaryColor: Colors.black,
      titleColor: Colors.white,
      descriptionColor: Colors.white,
      showSurface: false,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('나가기'), findsOneWidget);
    final exitButton = find.text('나가기');
    final exitButtonSurface = find.ancestor(
      of: exitButton,
      matching: find.byType(GestureDetector),
    );
    expect(
      tester.getSize(exitButtonSurface.first).width,
      greaterThanOrEqualTo(96),
    );
    final shortPress = await tester.startGesture(tester.getCenter(exitButton));
    await tester.pump(const Duration(milliseconds: 300));
    await shortPress.up();
    await tester.pump();
    expect(find.text('나가기'), findsOneWidget);

    final longPress = await tester.startGesture(tester.getCenter(exitButton));
    await tester.pump(const Duration(milliseconds: 1700));
    await longPress.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(await result, isTrue);
  });
}
