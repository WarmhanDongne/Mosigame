import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';

void main() {
  testWidgets('press cancellation and disabling never activate the button', (
    tester,
  ) async {
    var enabled = true;
    var taps = 0;
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, update) {
            set = update;
            return Center(
              child: MosiSurfaceButton(
                width: 180,
                height: 50,
                background: Colors.green,
                borderColor: Colors.black,
                shadowColor: Colors.black,
                onPressed: enabled ? () => taps++ : null,
                child: const Text('action'),
              ),
            );
          },
        ),
      ),
    );
    final initialSize = tester.getSize(find.byType(MosiSurfaceButton));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('action')),
    );
    await tester.pump(MosiPressable.pressDuration);
    await gesture.cancel();
    await tester.pump(MosiPressable.releaseDuration);
    expect(taps, 0);
    expect(tester.getSize(find.byType(MosiSurfaceButton)), initialSize);
    await tester.tap(find.text('action'));
    expect(taps, 1);
    final held = await tester.startGesture(
      tester.getCenter(find.text('action')),
    );
    set(() => enabled = false);
    await tester.pump();
    await held.up();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
