import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'screen_fixtures.dart';

/// 화면 비율이 1194:834와 달라 시안 둘레에 여백이 생겨도 룰북·설정 버튼은
/// 실제 화면 오른쪽 위에 붙어야 한다.
void main() {
  const sizes = {
    'iPad Pro 11 (구형)': Size(1194, 834),
    'iPad Pro 11 (M4 이후)': Size(1210, 834),
    'iPad mini': Size(1133, 744),
    'iPad 10세대·Air 11': Size(1180, 820),
    'iPad 9세대 (4:3)': Size(1080, 810),
    'iPad Pro 13 (4:3)': Size(1376, 1032),
  };
  const padding = EdgeInsets.only(top: 20, right: 12);

  for (final entry in sizes.entries) {
    testWidgets('${entry.key} 화면에서 메뉴가 오른쪽 위 모서리에 붙는다', (tester) async {
      final size = entry.value;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding(
        top: padding.top,
        right: padding.right,
      );
      addTearDown(tester.view.reset);
      var rules = 0;
      var settings = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ElevenTabletBoardView(
              game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
              screen: ElevenTabletScreen.t04FirstChoosing,
              animate: false,
              onPick: (_) {},
              onRules: () => rules++,
              onSettings: () => settings++,
              onRestart: () {},
              onHome: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final scale = [
        size.width / 1194,
        size.height / 834,
      ].reduce((a, b) => a < b ? a : b);
      final menu = tester.getRect(
        find.byKey(const ValueKey('eleven-tablet-menu')),
      );
      expect(menu.right, closeTo(size.width - padding.right - 24 * scale, 0.5));
      expect(menu.top, closeTo(padding.top + 24 * scale, 0.5));
      expect(menu.width, closeTo(130 * scale, 0.5));

      await tester.tap(find.byTooltip(ElevenScreenCopy.menuRules));
      await tester.tap(find.byTooltip(ElevenScreenCopy.menuSettings));
      expect(rules, 1);
      expect(settings, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
