import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';

void main() {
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
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('나가기'), findsOneWidget);
    await tester.tap(find.text('나가기'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}
