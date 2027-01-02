import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/tablet/widgets/game_menu.dart';
import 'package:game_kit/tablet/widgets/show_menu.dart';

void main() {
  Widget button(String name, List<String> log, {bool enabled = true}) =>
      MosiPressable(
        semanticLabel: name,
        onPressed: enabled ? () => log.add(name) : null,
        builder: (_, _) => SizedBox(width: 100, height: 50, child: Text(name)),
      );

  final ring = find.descendant(
    of: find.byType(MosiPressable),
    matching: find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.foregroundPainter != null,
    ),
  );

  testWidgets('첫 키는 고르기만 하고, 확인은 고른 버튼을 누른다', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => MosiRemoteControl(child: child!),
        home: Row(
          children: [
            button('a', log),
            button('off', log, enabled: false),
            button('b', log),
          ],
        ),
      ),
    );
    expect(ring, findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(log, isEmpty);
    expect(ring, findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, ['a']);

    // 못 누르는 버튼은 건너뜁니다.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(log, ['a', 'b']);
  });

  testWidgets('손으로 누르면 테두리가 보이지 않는다', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(MaterialApp(home: Center(child: button('a', log))));
    await tester.tap(find.text('a'));
    await tester.pump();
    expect(log, ['a']);
    expect(ring, findsNothing);
  });

  testWidgets('게임 메뉴를 확인으로 열면 첫 항목이 골라진다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => MosiRemoteControl(child: child!),
        home: TabletGameMenu(
          rules: (_) => const Text('규칙 창'),
          settings: (_) => const Text('설정 창'),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.text('규칙 창'), findsOneWidget);
  });

  testWidgets('다 나타나기 전의 버튼은 확인으로도 눌리지 않는다', (tester) async {
    final log = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ShowLate(
          delay: const Duration(seconds: 1),
          child: MosiPressable(
            autofocus: true,
            onPressed: () => log.add('a'),
            builder: (_, _) => const Text('a'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, isEmpty);
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, ['a']);
  });

  test('TV 인자가 있을 때만 TV다', () {
    addTearDown(() => DeviceLayout.readArguments(const []));
    DeviceLayout.readArguments(const []);
    expect(DeviceLayout.isTv, isFalse);
    DeviceLayout.readArguments(const ['--tv']);
    expect(DeviceLayout.isTv, isTrue);
  });
}
