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

  testWidgets('shadowStraightDown drops the shadow only below the full width', (
    tester,
  ) async {
    Future<BoxDecoration> face({required bool straight}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: MosiSurfaceButton(
              width: 180,
              height: 50,
              shadowDepth: 5,
              shadowStraightDown: straight,
              background: Colors.green,
              borderColor: Colors.black,
              shadowColor: Colors.black,
              onPressed: () {},
              child: const Text('action'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
              .widget<DecoratedBox>(
                find.descendant(
                  of: find.byType(MosiSurfaceButton),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .decoration
          as BoxDecoration;
    }

    Size faceSize() => tester.getSize(
      find.descendant(
        of: find.byType(MosiSurfaceButton),
        matching: find.byType(DecoratedBox),
      ),
    );

    final diagonal = await face(straight: false);
    expect(diagonal.boxShadow!.single.offset, const Offset(5, 5));
    expect(faceSize(), const Size(175, 50));
    final down = await face(straight: true);
    expect(down.boxShadow!.single.offset, const Offset(0, 5));
    expect(faceSize(), const Size(180, 50));
  });

  testWidgets('held keeps the pressed-in shape and still takes taps', (
    tester,
  ) async {
    var taps = 0;
    Future<BoxDecoration> face({required bool held}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: MosiSurfaceButton(
              width: 180,
              height: 50,
              shadowDepth: 5,
              shadowStraightDown: true,
              held: held,
              background: Colors.green,
              borderColor: Colors.black,
              shadowColor: Colors.black,
              onPressed: () => taps++,
              child: const Text('action'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
              .widget<DecoratedBox>(
                find.descendant(
                  of: find.byType(MosiSurfaceButton),
                  matching: find.byType(DecoratedBox),
                ),
              )
              .decoration
          as BoxDecoration;
    }

    final up = await face(held: false);
    final size = tester.getSize(find.byType(MosiSurfaceButton));
    expect(up.boxShadow!.single.offset, const Offset(0, 5));
    final down = await face(held: true);
    expect(down.boxShadow!.single.offset, const Offset(0, 1));
    expect(tester.getSize(find.byType(MosiSurfaceButton)), size);
    await tester.tap(find.text('action'));
    expect(taps, 1);
  });
}
