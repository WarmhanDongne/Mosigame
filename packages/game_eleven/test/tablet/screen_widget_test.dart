import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_eleven/shared/models/game_state.dart';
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
    final currentBadge = find.byKey(const ValueKey('eleven-first-5-0'));
    expect(oldBadge, findsOneWidget);
    expect(currentBadge, findsOneWidget);
    expect(find.byKey(const ValueKey('eleven-first-1-1')), findsNothing);
    expect(find.byKey(const ValueKey('eleven-first-2-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('eleven-first-2-0')), findsNothing);
    expect(tester.widget<Positioned>(oldBadge).top, -8);
    expect(tester.widget<Positioned>(oldBadge).left, -8);
    expect(tester.widget<Positioned>(currentBadge).top, -10);
    expect(tester.widget<Positioned>(currentBadge).left, -10);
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
}
