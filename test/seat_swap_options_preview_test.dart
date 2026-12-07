import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/seat_swap_options_preview.dart' as preview;
import '../packages/game_kit/test/support/overflow_sweep.dart';

void main() {
  testWidgets('두 안내 시안 모두 실제 자리 카드를 교환한다', (tester) async {
    await loadSweepFonts(tester);
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    preview.main();
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    for (final label in ['1안 · 직선 화살표', '2안 · 곡선 화살표']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.byKey(const ValueKey('seat-a')));
      final target = tester.getTopLeft(find.byKey(const ValueKey('seat-b')));
      await tester.tap(find.text('이동 안내 재생'));
      await tester.pump();
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        if (i == 35) await OverflowSweep().shot(tester, label);
      }
      await tester.pumpAndSettle();
      expect(
        (tester.getTopLeft(find.byKey(const ValueKey('seat-a'))) - target)
            .distance,
        lessThan(1),
      );
      expect(
        (tester.getTopLeft(find.byKey(const ValueKey('seat-b'))) - before)
            .distance,
        lessThan(1),
      );
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2명').last);
    await tester.pumpAndSettle();
    expect(find.text('가로배치'), findsOneWidget);
    await tester.tap(find.text('가로배치'));
    await tester.pumpAndSettle();
    expect(find.text('세로배치'), findsOneWidget);
  });
}
