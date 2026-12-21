import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/howtoplay/screens/how_to_play_screen.dart';
import 'package:project00/preview/seasonal_how_to_play_preview.dart';

void main() {
  testWidgets('휴대폰 플랫폼 안내는 시즌 전환 후에도 넘길 수 있다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SeasonalHowToPlayPreview());
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('할로윈').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('다음').first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}
