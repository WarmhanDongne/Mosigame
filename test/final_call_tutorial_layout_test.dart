import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/tutorial/quick_tutorial.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

import '../packages/game_kit/test/support/overflow_sweep.dart';

Size _tabletStage(Size screen) {
  const base = Size(796, 536);
  final aspect = screen.width / screen.height;
  return aspect >= base.aspectRatio
      ? Size(base.height * aspect, base.height)
      : Size(base.width, base.width / aspect);
}

void main() {
  testWidgets('넓은 태블릿에서도 조명은 무대 밖 양끝까지 덮는다', (tester) async {
    await loadSweepFonts(tester);
    tester.view.physicalSize = const Size(1100, 536);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const tutorial = FinalCallTutorial();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            Positioned.fill(
              child: Builder(builder: tutorial.buildTabletBackground),
            ),
            Positioned.fill(
              child: Builder(
                builder: (context) => tutorial.buildTablet(
                  context,
                  const TutorialTabletView(
                    size: Size(1100, 536),
                    players: [],
                    step: 10,
                    phase: 0,
                    round: 1,
                    entries: {},
                    ended: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester.getSize(
        find.byKey(const ValueKey('final-call-tutorial-full-stage-shade')),
      ),
      const Size(1100, 536),
    );
    await OverflowSweep().shot(tester, 'final_call_wide_spotlight');
    expect(tester.takeException(), isNull);
  });
  testWidgets('파이널콜 11/15는 화면 양끝의 추가 파란 테두리를 그리지 않는다', (tester) async {
    const tutorial = FinalCallTutorial();
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox.fromSize(
          size: tutorial.tabletDesignSize,
          child: Builder(
            builder: (context) => tutorial.buildTablet(
              context,
              const TutorialTabletView(
                size: Size(796, 536),
                players: [],
                step: 10,
                phase: 0,
                round: 1,
                entries: {},
                ended: false,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 3000));
    expect(
      find.byKey(const ValueKey('final-call-tutorial-focus-1')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('final-call-tutorial-focus-3')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('final-call-tutorial-profile-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('final-call-tutorial-profile-3')),
      findsOneWidget,
    );
    expect(find.text('포카드 CALL!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('파이널콜 8/15에서 현재 교체 중인 카드는 직전 카드 위에 그려진다', (tester) async {
    const tutorial = FinalCallTutorial();
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox.fromSize(
          size: tutorial.tabletDesignSize,
          child: Builder(
            builder: (context) => tutorial.buildTablet(
              context,
              const TutorialTabletView(
                size: Size(796, 536),
                players: [],
                step: 7,
                phase: 0,
                round: 1,
                entries: {},
                ended: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1750));

    int indexOf(Key key) => tester.allElements
        .toList(growable: false)
        .indexOf(find.byKey(key).evaluate().single);

    final redOne = indexOf(
      const ValueKey('final-call-tutorial-swap-front-red-1'),
    );
    expect(
      redOne,
      greaterThan(indexOf(const ValueKey('final-call-tutorial-swap-deck'))),
    );
    for (final back in const [
      ValueKey('final-call-tutorial-swap-back-red-1'),
      ValueKey('final-call-tutorial-swap-back-yellow-4'),
      ValueKey('final-call-tutorial-swap-back-blue-2'),
    ]) {
      expect(redOne, greaterThan(indexOf(back)), reason: '$back');
    }

    // 마지막 교체가 시작되는 순간에는 새 뒷면 카드가 직전에 돌아온 노란 4
    // 카드보다 위 레이어로 지나가야 합니다.
    await tester.pump(const Duration(milliseconds: 1200));
    expect(
      indexOf(const ValueKey('final-call-tutorial-swap-back-blue-2')),
      greaterThan(
        indexOf(const ValueKey('final-call-tutorial-swap-front-yellow-4')),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('파이널콜 먼저 CALL 장면의 포카드 배지는 태블릿에서 잘리지 않는다', (tester) async {
    await loadSweepFonts(tester);
    addTearDown(tester.view.reset);
    final sweep = OverflowSweep()..start();
    addTearDown(sweep.stop);
    const tutorial = FinalCallTutorial();

    for (final device in const [
      SweepDevice('작은 분할 화면', Size(900, 600)),
      SweepDevice('iPad 1024', Size(1024, 768)),
      SweepDevice('16:9 태블릿', Size(1280, 720)),
    ]) {
      applySweepDevice(tester, device);
      final stage = _tabletStage(device.size);
      sweep.where = '태블릿 $device 파이널콜 먼저 CALL';
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(device.size),
          home: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox.fromSize(
              size: stage,
              child: Builder(
                builder: (context) => tutorial.buildTablet(
                  context,
                  TutorialTabletView(
                    size: stage,
                    players: const [],
                    step: 11,
                    phase: 0,
                    round: 1,
                    entries: const {},
                    ended: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // 첫 FOUR CARD! 배지가 완전히 나타난 시점을 검사합니다.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('FOUR CARD!'), findsOneWidget, reason: '$device');
      sweep.scanText(tester);
      sweep.scanOverlap(tester);
      final error = tester.takeException();
      if (error != null) sweep.problems.add('${sweep.where} | $error');
    }

    await tester.pumpWidget(const SizedBox.shrink());
    expect(sweep.problems.toList()..sort(), isEmpty);
  });
}
