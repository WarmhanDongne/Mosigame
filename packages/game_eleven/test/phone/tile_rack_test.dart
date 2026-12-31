// 손패 11장: 고르기·다시 눌러 취소·들어 보기·끌어서 순서 바꾸기.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

import '../support/eleven_test_support.dart';

void main() {
  setUpAll(loadElevenTestFonts);

  Finder tile(int value) => find.byKey(ValueKey('eleven-tile-$value'));

  late List<int?> picks;
  late ElevenHandOrder order;

  Future<void> pump(
    WidgetTester tester, {
    List<int> remaining = ElevenHandOrder.byColor,
    int? selected,
    bool enabled = true,
    bool sortable = true,
  }) async {
    tester.view
      ..physicalSize = ElevenRoomLayout.size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    picks = [];
    order = const ElevenHandOrder();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Stack(
              children: [
                Positioned.fromRect(
                  rect: ElevenRoomLayout.hand,
                  child: ElevenTileRack(
                    remaining: remaining,
                    selected: selected,
                    enabled: enabled,
                    onSelect: picks.add,
                    order: order,
                    onReorder: sortable
                        ? (next) => setState(() => order = next)
                        : null,
                    playOrderOf: (value) => value == 5 ? 2 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double x(WidgetTester tester, int value) => tester.getCenter(tile(value)).dx;

  testWidgets('tile rack selects only remaining tiles', (tester) async {
    await pump(tester, remaining: const [0, 3, 11]);
    expect(tester.takeException(), isNull);
    await tester.tap(tile(5));
    expect(picks, isEmpty);
    await tester.tap(tile(11));
    expect(picks, [11]);
  });

  testWidgets('고른 타일을 다시 누르면 취소된다', (tester) async {
    await pump(tester, selected: 7);
    await tester.tap(tile(7));
    expect(picks, [null]);
  });

  testWidgets('색깔순은 흑 6장과 백 5장 사이가 벌어지고 화면 안에 다 들어온다', (tester) async {
    await pump(tester);
    expect(x(tester, 0), 85);
    expect(x(tester, 2) - x(tester, 0), ElevenRoomLayout.tilePitch);
    expect(
      x(tester, 1) - x(tester, 11),
      ElevenRoomLayout.tilePitch + ElevenRoomLayout.tileGroupGap,
    );
    for (final value in ElevenHandOrder.byColor) {
      final rect = tester.getRect(tile(value));
      expect(
        ElevenRoomLayout.tray.expandToInclude(ElevenRoomLayout.hand),
        predicate<Rect>((area) => area.contains(rect.center)),
      );
    }
  });

  testWidgets('disabled rack ignores taps', (tester) async {
    await pump(tester, selected: 3, enabled: false, sortable: false);
    await tester.tap(tile(0));
    expect(picks, isEmpty);
  });

  testWidgets('끌어서 놓으면 내 순서가 되고 고르기는 바뀌지 않는다', (tester) async {
    await pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(tile(0)));
    await gesture.moveBy(const Offset(20, 0));
    await gesture.moveBy(const Offset(125, -10));
    await tester.pump();
    // 끄는 동안 타일은 손가락을 따라오고 나머지는 비켜난다.
    expect(x(tester, 0), closeTo(85 + 145, .1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(order.sort, ElevenHandSort.mine);
    expect(order.tiles.take(4), [2, 4, 0, 6]);
    expect(x(tester, 0), 92 + 2 * ElevenRoomLayout.tilePitch);
    expect(picks, isEmpty);
  });

  testWidgets('이미 낸 타일도 옮길 수 있지만 고를 수는 없다', (tester) async {
    await pump(tester, remaining: const [0, 2], enabled: false);
    await tester.drag(tile(5), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(order.sort, ElevenHandSort.mine);
    expect(picks, isEmpty);
  });

  testWidgets('제자리에 놓으면 정렬이 그대로다', (tester) async {
    await pump(tester);
    await tester.drag(tile(4), const Offset(12, 0));
    await tester.pumpAndSettle();
    expect(order.sort, ElevenHandSort.color);
  });

  testWidgets('길게 누르면 들어 올리고 양옆이 비켜난다', (tester) async {
    await pump(tester);
    final before = x(tester, 4);
    final gesture = await tester.startGesture(tester.getCenter(tile(2)));
    await tester.pump(ElevenRoomMotion.peekDelay);
    await tester.pumpAndSettle();
    expect(x(tester, 4), before + 3);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(x(tester, 4), before);
    expect(picks, [2]);
  });

  testWidgets('낸 타일은 낸 라운드까지 읽어 준다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, remaining: const [0, 3, 11]);
    expect(find.bySemanticsLabel('백 5, 2라운드에 냄'), findsOneWidget);
    expect(find.bySemanticsLabel('백 3'), findsOneWidget);
    semantics.dispose();
  });

  test('정렬에서 고른 순서가 되고, 끌어 둔 내 순서는 다른 정렬을 보고 와도 남는다', () {
    var now = const ElevenHandOrder().by(ElevenHandSort.number);
    expect(now.tiles, ElevenHandOrder.byNumber);
    // 끌어 둔 것이 없으면 지금 보이는 순서에서 시작한다.
    expect(now.by(ElevenHandSort.mine).sort, ElevenHandSort.mine);
    expect(now.by(ElevenHandSort.mine).tiles, ElevenHandOrder.byNumber);

    const mine = [2, 0, 4, 6, 8, 11, 1, 3, 5, 7, 9];
    now = now.by(ElevenHandSort.color).dropped(mine);
    expect(now.sort, ElevenHandSort.mine);
    now = now.by(ElevenHandSort.number).by(ElevenHandSort.color);
    expect(now.tiles, ElevenHandOrder.byColor);
    expect(now.by(ElevenHandSort.mine).tiles, mine);
  });

  testWidgets('늘어놓은 타일에도 낼 때와 같은 빨간 점과 안쪽 선이 있다', (tester) async {
    await pump(tester, remaining: [0, 7]);
    for (final (value, faded) in [(0, false), (7, false), (5, true)]) {
      final painter = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: tile(value),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<ElevenHandTilePainter>()
          .single;
      const dot = ElevenDeskColors.tileDot;
      final color = faded ? dot.withValues(alpha: dot.a * .45) : dot;
      // 그림자(낼 수 있는 타일만) → 옆면 → 앞면 → 안쪽 선 → 점 네 개.
      final pattern = paints;
      if (!faded) pattern.rrect();
      pattern
        ..rrect()
        ..rrect()
        ..rrect(style: PaintingStyle.stroke);
      for (var i = 0; i < 4; i++) {
        pattern.circle(color: color);
      }
      expect(
        (Canvas canvas) => painter.paint(canvas, ElevenRoomLayout.tileTouch),
        pattern,
        reason: '$value',
      );
    }
  });
}
