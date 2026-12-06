import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/preview/liars_two_player_layout_preview.dart'
    as preview;
import '../packages/game_kit/test/support/overflow_sweep.dart';

void main() {
  testWidgets('라이어스 2인 자리배치 버튼은 가로·세로배치로 표시된다', (tester) async {
    await loadSweepFonts(tester);
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    preview.main();
    await tester.pumpAndSettle();

    expect(find.text('가로배치'), findsOneWidget);
    await OverflowSweep().shot(tester, 'liars_two_player_layout_horizontal');
    await tester.tap(find.text('가로배치'));
    await tester.pumpAndSettle();
    expect(find.text('세로배치'), findsOneWidget);
    await OverflowSweep().shot(tester, 'liars_two_player_layout_vertical');
    expect(tester.takeException(), isNull);
  });
}
