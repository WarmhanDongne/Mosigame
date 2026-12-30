import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'screen_fixtures.dart';

/// 화면 비율이 1194:834와 달라 시안 둘레에 여백이 생겨도 메뉴 버튼은
/// 실제 화면 위쪽 가장자리에 붙어야 한다.
void main() {
  const sizes = {
    'iPad Pro 11 (구형)': Size(1194, 834),
    'iPad Pro 11 (M4 이후)': Size(1210, 834),
    'iPad mini': Size(1133, 744),
    'iPad 10세대·Air 11': Size(1180, 820),
    'iPad 9세대 (4:3)': Size(1080, 810),
    'iPad Pro 13 (4:3)': Size(1376, 1032),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('$name 화면에서 메뉴가 위쪽 가장자리에 붙고 규칙과 설정을 연다', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ElevenTabletBoardView(
              game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
              screen: ElevenTabletScreen.t04FirstChoosing,
              animate: false,
              onPick: (_) {},
              rules: (_) => const Text('규칙 창'),
              settings: (_) => const Text('설정 창'),
              onRestart: () {},
              onHome: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final tab = tester.getRect(find.byKey(const ValueKey('game-menu-tab')));
      expect(tab.top, 0);
      expect(tab.center.dx, closeTo(size.width * .752, 1));

      for (final (item, dialog) in [('규칙', '규칙 창'), ('설정', '설정 창')]) {
        await tester.tap(find.text('메뉴'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
        expect(find.text(dialog), findsOneWidget);
        await tester.tapAt(const Offset(20, 400));
        await tester.pumpAndSettle();
        expect(find.text(dialog), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
