import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/tablet/widgets/draw_grid.dart';

Widget _host(ElevenDrawView draw, ValueChanged<int> onPick) => MaterialApp(
  home: Scaffold(
    body: FittedBox(
      child: ElevenDrawGrid(draw: draw, enabled: true, onPick: onPick),
    ),
  ),
);

void main() {
  testWidgets('v2 deck has 11 slots; 0 and 10 pick, taken slot stays empty', (
    tester,
  ) async {
    const draw = ElevenDrawView(
      purpose: ElevenDrawPurpose.firstPlayer,
      order: ['a', 'b'],
      picks: {'a': 4},
      nextPickerUid: 'b',
    );
    final picks = <int>[];
    await tester.pumpWidget(_host(draw, picks.add));
    for (var slot = 0; slot < 11; slot++) {
      expect(find.byKey(ValueKey('eleven-draw-slot-$slot')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-0')));
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-4')));
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-10')));
    expect(picks, [0, 10]);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-draw-slot-4')),
        matching: find.byType(ElevenNoirTile),
      ),
      findsNothing,
    );
    expect(find.byType(ElevenNoirTile), findsNWidgets(10));
  });

  testWidgets('public revealed numbers never appear on the leftover deck', (
    tester,
  ) async {
    const draw = ElevenDrawView(
      purpose: ElevenDrawPurpose.firstPlayer,
      order: ['a', 'b'],
      picks: {'a': 0, 'b': 10},
      nextPickerUid: null,
      revealed: {'a': 7, 'b': 11},
      winnerUid: 'b',
    );
    await tester.pumpWidget(_host(draw, (_) {}));
    expect(find.text('7'), findsNothing);
    expect(find.text('11'), findsNothing);
    expect(find.byType(ElevenNoirTile), findsNWidgets(9));
  });
}
