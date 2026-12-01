import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_kit/shared/widgets/time_up_warning.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import 'screen_fixtures.dart';

Widget _host(
  ElevenTabletScreen screen, {
  ValueChanged<int>? onPick,
  VoidCallback? onRestart,
  VoidCallback? onHome,
  ElevenGameState? game,
  int? resultMs,
  ElevenResultTimeline resultTimeline = ElevenResultTimeline.round,
}) => MaterialApp(
  home: Scaffold(
    body: ElevenTabletBoardView(
      game: game ?? tabletFixture(screen),
      screen: screen,
      onPick: onPick ?? (_) {},
      onRules: () {},
      onSettings: () {},
      onRestart: onRestart ?? () {},
      onHome: onHome ?? () {},
      animate: false,
      resultClock: resultMs == null
          ? null
          : AlwaysStoppedAnimation(
              resultMs /
                  ElevenV2ResultTimeline.total(resultTimeline).inMilliseconds,
            ),
      resultTimeline: resultTimeline,
    ),
  ),
);

void main() {
  testWidgets('all v2 tablet IDs render on 1194×834', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final screen in ElevenTabletScreen.values.where((s) => s.id != null)) {
      await tester.pumpWidget(_host(screen));
      expect(tester.takeException(), isNull, reason: screen.id);
    }
  });

  testWidgets('eleven draw positions accept 0 and 10, taken card is disabled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final picked = <int>[];
    await tester.pumpWidget(
      _host(ElevenTabletScreen.t01DrawStart, onPick: picked.add),
    );
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-0')));
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-10')));
    expect(picked, [0, 10]);
    await tester.pumpWidget(
      _host(ElevenTabletScreen.t02DrawSecondPick, onPick: picked.add),
    );
    await tester.tap(find.byKey(const ValueKey('eleven-draw-slot-4')));
    expect(picked, [0, 10]);
  });

  testWidgets(
    'main board hides tile values and score; final alone shows score',
    (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(ElevenTabletScreen.t07RoundWin));
      for (var round = 1; round <= 11; round++) {
        expect(find.byKey(ValueKey('eleven-history-$round')), findsOneWidget);
      }
      expect(find.text('최종 점수'), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is ElevenNoirTile && w.value != null),
        findsNothing,
      );
      await tester.pumpWidget(_host(ElevenTabletScreen.t13Final));
      expect(find.text('최종 점수'), findsNWidgets(2));
      expect(find.text('6'), findsWidgets);
    },
  );

  testWidgets('history shows both seat results and first-player badges', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final game = tabletFixture(ElevenTabletScreen.t09RoundIntro);
    final withSecondSeatFirst = game.copyWith(
      history: [
        for (final entry in game.history)
          entry.round == 2
              ? ElevenHistoryEntry(
                  round: entry.round,
                  firstUid: 'b',
                  colors: entry.colors,
                  winnerUid: entry.winnerUid,
                )
              : entry,
      ],
    );
    await tester.pumpWidget(
      _host(ElevenTabletScreen.t09RoundIntro, game: withSecondSeatFirst),
    );

    final top = find.byKey(const ValueKey('eleven-history-result-1-1'));
    final bottom = find.byKey(const ValueKey('eleven-history-result-1-0'));
    expect(top, findsOneWidget);
    expect(bottom, findsOneWidget);
    expect(tester.widget<Positioned>(top).bottom, 834 - 142.5);
    expect(tester.widget<Positioned>(bottom).top, 691.5);
    expect(
      tester
          .widget<RotatedBox>(
            find.descendant(of: top, matching: find.byType(RotatedBox)),
          )
          .quarterTurns,
      2,
    );
    expect(
      find.descendant(of: top, matching: find.text('LOSE')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bottom, matching: find.text('WIN')),
      findsOneWidget,
    );
    for (final seat in [0, 1]) {
      expect(
        find.byKey(ValueKey('eleven-history-result-3-$seat')),
        findsOneWidget,
      );
    }

    final oldBadge = find.byKey(const ValueKey('eleven-first-1-0'));
    expect(oldBadge, findsOneWidget);
    // 현재 라운드 큰 칸에는 선 표시가 없다(2026-11-29 하준 요청).
    expect(find.byKey(const ValueKey('eleven-first-5-0')), findsNothing);
    expect(find.byKey(const ValueKey('eleven-first-1-1')), findsNothing);
    expect(find.byKey(const ValueKey('eleven-first-2-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('eleven-first-2-0')), findsNothing);
    expect(tester.widget<Positioned>(oldBadge).top, -8);
    expect(tester.widget<Positioned>(oldBadge).left, -8);
  });

  testWidgets('current round big slot never shows the first-player badge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // 선공 타일이 놓인 뒤(T05-N)와 결과 딤(T07-N-D)에도 큰 칸에는 선 표시가 없다.
    for (final screen in [
      ElevenTabletScreen.t05SecondChoosing,
      ElevenTabletScreen.t07RoundWin,
    ]) {
      await tester.pumpWidget(_host(screen));
      expect(
        find.byKey(const ValueKey('eleven-first-5-0')),
        findsNothing,
        reason: screen.id,
      );
      expect(find.text('선'), findsWidgets, reason: '전적 칸 선 표시는 유지');
    }
  });

  group('round result card gather (T07/T08/T10/T11-N-D)', () {
    Future<void> pumpAt(
      WidgetTester tester,
      ElevenTabletScreen screen,
      int? ms, {
      ElevenResultTimeline timeline = ElevenResultTimeline.round,
    }) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _host(screen, resultMs: ms, resultTimeline: timeline),
      );
    }

    Positioned positioned(WidgetTester tester, String key) =>
        tester.widget<Positioned>(find.byKey(ValueKey(key)));

    testWidgets('cards lift in their big slots, then gather to x 330 / 864', (
      tester,
    ) async {
      await pumpAt(tester, ElevenTabletScreen.t07RoundWin, 800);
      final slotLeft = positioned(tester, 'eleven-result-card-0').left!;
      expect(positioned(tester, 'eleven-result-card-1').left, slotLeft);
      expect(positioned(tester, 'eleven-result-card-1').top, 96.5);
      expect(positioned(tester, 'eleven-result-card-0').top, 513.5);

      await pumpAt(tester, ElevenTabletScreen.t07RoundWin, 1200);
      final a = positioned(tester, 'eleven-result-card-0');
      final b = positioned(tester, 'eleven-result-card-1');
      // 중심 x = left + 84: A 330, B 864(보드 k2 −173px·k3 +361px).
      expect(a.left! + a.width! / 2, 330);
      expect(b.left! + b.width! / 2, 864);
      expect(a.width, 168);
      expect(a.height, 224);
      expect(
        tester
            .widget<RotatedBox>(
              find
                  .descendant(
                    of: find.byKey(const ValueKey('eleven-result-card-1')),
                    matching: find.byType(RotatedBox),
                  )
                  .first,
            )
            .quarterTurns,
        2,
      );
      // 띄운 카드에는 이긴 칸 외곽선도 붙이지 않는다(타이머 링처럼 보임, 하준 요청).
      for (final seat in [0, 1]) {
        final card = tester.widget<ElevenNoirTile>(
          find.descendant(
            of: find.byKey(ValueKey('eleven-result-card-$seat')),
            matching: find.byType(ElevenNoirTile),
          ),
        );
        expect(card.state, ElevenTileState.normal);
      }
      // 문구는 1.2초부터 뜬다.
      expect(find.byKey(const ValueKey('eleven-result-word-0')), findsNothing);
    });

    testWidgets('words sit beside the gathered cards and draw above them', (
      tester,
    ) async {
      await pumpAt(tester, ElevenTabletScreen.t07RoundWin, 1400);
      final a = positioned(tester, 'eleven-result-word-0');
      final b = positioned(tester, 'eleven-result-word-1');
      // 640×160 상자 중심: A (790, 625), B (404, 208).
      expect(a.left! + a.width! / 2, 790);
      expect(a.top! + a.height! / 2, 625);
      expect(b.left! + b.width! / 2, 404);
      expect(b.top! + b.height! / 2, 208);
      expect(find.text('승리'), findsWidgets);
      expect(find.text('패배'), findsWidgets);
      final stack = tester.widget<Stack>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('eleven-result-word-0')),
              matching: find.byType(Stack),
            )
            .first,
      );
      final keys = stack.children.map((child) => child.key).toList();
      expect(
        keys.indexOf(const ValueKey('eleven-result-word-0')),
        greaterThan(keys.indexOf(const ValueKey('eleven-result-card-0'))),
      );
    });

    testWidgets('tie shows 동점 on both sides', (tester) async {
      await pumpAt(tester, ElevenTabletScreen.t08RoundTie, 1400);
      expect(find.text('동점'), findsWidgets);
      expect(find.text('승리'), findsNothing);
    });

    testWidgets('cards are back and gone after 2.95s', (tester) async {
      await pumpAt(tester, ElevenTabletScreen.t07RoundWin, 2950);
      expect(find.byKey(const ValueKey('eleven-result-card-0')), findsNothing);
      expect(find.byKey(const ValueKey('eleven-result-word-0')), findsNothing);
    });

    testWidgets('game end banner pops at 3.3–4.6s, 112px, both sides', (
      tester,
    ) async {
      await pumpAt(
        tester,
        ElevenTabletScreen.t10EarlyEnd,
        3500,
        timeline: ElevenResultTimeline.end,
      );
      expect(find.byKey(const ValueKey('eleven-result-card-0')), findsNothing);
      expect(find.byKey(const ValueKey('eleven-result-banner-0')), findsOne);
      expect(find.byKey(const ValueKey('eleven-result-banner-1')), findsOne);
      final banner = positioned(tester, 'eleven-result-banner-0');
      expect(banner.left! + banner.width! / 2, 597);
      expect(banner.top! + banner.height! / 2, 625);
      final text = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('eleven-result-banner-0')),
              matching: find.byType(Text),
            ),
          )
          .first;
      expect(text.style?.fontSize, 112);
      expect(text.style?.letterSpacing, 10);

      await pumpAt(
        tester,
        ElevenTabletScreen.t11AllRounds,
        3500,
        timeline: ElevenResultTimeline.endTail,
      );
      expect(find.byKey(const ValueKey('eleven-result-banner-0')), findsOne);
    });

    testWidgets('without a clock the result screen draws no overlay', (
      tester,
    ) async {
      await pumpAt(tester, ElevenTabletScreen.t07RoundWin, null);
      expect(find.byKey(const ValueKey('eleven-result-overlay')), findsNothing);
    });
  });

  testWidgets('turn cream and deadline ring follow public turn', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final game = tabletFixture(ElevenTabletScreen.t04FirstChoosing);
    await tester.pumpWidget(
      _host(ElevenTabletScreen.t04FirstChoosing, game: game),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == ElevenV2Colors.turnCream,
      ),
      findsWidgets,
    );
    expect(
      tester
          .widget<AnimatedPositioned>(
            find.byKey(const ValueKey('eleven-turn-cream-bottom')),
          )
          .top,
      417,
    );
    expect(
      tester
          .widget<AnimatedPositioned>(
            find.byKey(const ValueKey('eleven-turn-cream-top')),
          )
          .top,
      -417,
    );
    expect(find.byType(GameTurnCountdown), findsOneWidget);
    final countdown = tester.widget<GameTurnCountdown>(
      find.byType(GameTurnCountdown),
    );
    expect(countdown.expiresAt, game.public.turnDeadlineAt);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-rem-0-black')),
        matching: find.text('6'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-rem-0-white')),
        matching: find.text('5'),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(_host(ElevenTabletScreen.t05SecondChoosing));
    expect(
      tester
          .widget<AnimatedPositioned>(
            find.byKey(const ValueKey('eleven-turn-cream-top')),
          )
          .top,
      0,
    );
    expect(
      tester
          .widget<AnimatedPositioned>(
            find.byKey(const ValueKey('eleven-turn-cream-bottom')),
          )
          .top,
      834,
    );
  });

  testWidgets('draw result stays in room and final actions remain connected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var restart = 0;
    var home = 0;
    await tester.pumpWidget(
      _host(
        ElevenTabletScreen.t13Draw,
        onRestart: () => restart++,
        onHome: () => home++,
      ),
    );
    expect(find.text('무승부'), findsNWidgets(2));
    await tester.tap(find.text('다시하기').first);
    await tester.tap(find.text('HOME').first);
    expect((restart, home), (1, 1));
  });

  testWidgets('disableAnimations settles turn backgrounds immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: ElevenTabletBoardView(
              game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
              screen: ElevenTabletScreen.t04FirstChoosing,
              animate: true,
              onPick: (_) {},
              onRules: () {},
              onSettings: () {},
              onRestart: () {},
              onHome: () {},
            ),
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<AnimatedPositioned>(
            find.byKey(const ValueKey('eleven-turn-cream-bottom')),
          )
          .duration,
      Duration.zero,
    );
  });
  testWidgets('deadline ring flashes the shared red warning in the last 5s', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final flash = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox && widget.color == MosiTimeUpWarning.flash,
    );
    const screen = ElevenTabletScreen.t04FirstChoosing;
    // 48초 남음: 경고 없음.
    await tester.pumpWidget(_host(screen));
    await tester.pump();
    expect(
      tester
          .widget<GameTurnCountdown>(find.byType(GameTurnCountdown))
          .warnsTimeUp,
      isTrue,
    );
    expect(flash, findsNothing);
    // 3초 남음: 공용 화면에도 빨간 테두리 경고가 깔립니다.
    await tester.pumpWidget(
      _host(screen, game: tabletFixture(screen, elapsedMs: 57000)),
    );
    await tester.pump();
    expect(flash, findsOneWidget);
  });
}
