import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/tablet/animations/desk_painter.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import 'desk_script.dart';
import 'screen_fixtures.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    ElevenGameState game, {
    ElevenDeskShow? show,
    ValueChanged<int>? onPick,
    VoidCallback? onRestart,
    VoidCallback? onHome,
    bool leaving = false,
    bool closing = false,
  }) async {
    tester.view
      ..physicalSize = ElevenDeskLayout.size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElevenTabletBoardView(
            game: game,
            show: show,
            leaving: leaving,
            closing: closing,
            onPick: onPick ?? (_) {},
            rules: (_) => const SizedBox(),
            settings: (_) => const SizedBox(),
            onRestart: onRestart ?? () {},
            onHome: onHome ?? () {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder slot(int index) => find.byKey(ValueKey('eleven-draw-slot-$index'));
  Finder timer(int seat) => find.byKey(ValueKey('eleven-turn-timer-$seat'));
  final buttons = [
    for (final seat in [0, 1])
      for (final kind in ['restart', 'home'])
        find.byKey(ValueKey('eleven-final-$kind-$seat')),
  ];

  testWidgets('모든 대표 화면이 1194×834에서 오류 없이 그려진다', (tester) async {
    for (final screen in ElevenTabletScreen.values) {
      await pump(tester, tabletFixture(screen));
      expect(tester.takeException(), isNull, reason: screen.name);
    }
  });

  testWidgets('뽑기 칸은 0과 10까지 눌리고, 가져간 칸은 없다', (tester) async {
    final picks = <int>[];
    await pump(
      tester,
      deskGame(phase: 'drawPick', picks: {'a': 4}, picker: 'b'),
      onPick: picks.add,
    );
    await tester.tap(slot(0));
    await tester.tap(slot(10));
    expect(picks, [0, 10]);
    expect(slot(4), findsNothing);
    expect(find.text(ElevenScreenCopy.ticketPick), findsOneWidget);
    // 기다리는 사람 앞에는 종이를 두지 않는다(시안 T1-1·2).
    expect(find.byKey(const ValueKey('eleven-draw-ticket-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('eleven-draw-ticket-0')), findsNothing);
  });

  testWidgets('앞사람 카드가 놓이는 동안 누른 것은 다음 사람 뽑기가 되지 않는다', (tester) async {
    final picks = <int>[];
    final next = deskGame(phase: 'drawPick', picks: {'a': 4}, picker: 'b');
    final show = ElevenDeskShow()
      ..sync(deskGame(phase: 'drawPick', picker: 'a'), animate: false)
      ..sync(next, animate: true)
      ..advance(.5);
    addTearDown(show.dispose);
    await pump(tester, next, show: show, onPick: picks.add);
    await tester.tap(slot(7), warnIfMissed: false);
    expect(picks, isEmpty);
    show.advance(10);
    await tester.pump();
    await tester.tap(slot(7));
    expect(picks, [7]);
  });

  testWidgets('시작 인트로에서는 불이 켜질 때 메뉴가 나오고, 끝나야 카드를 누를 수 있다', (tester) async {
    final picks = <int>[];
    final game = deskGame(phase: 'drawPick', picker: 'a');
    final show = ElevenDeskShow()..sync(game, animate: true);
    addTearDown(show.dispose);
    await pump(tester, game, show: show, onPick: picks.add);
    final menu = find.byKey(const ValueKey('eleven-tablet-menu'));
    expect(menu, findsNothing);
    expect(find.text(ElevenScreenCopy.ticketPick), findsNothing);
    // 들킨 뒤 얼어 있는 때, 글자가 드러난 때도 오류 없이 그려진다.
    for (final step in const [1.3, 1.5]) {
      show.advance(step);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(menu, findsNothing);
    }
    show.advance(1);
    await tester.pump();
    expect(menu, findsOneWidget);
    await tester.tapAt(elevenDeckCenter(5));
    expect(picks, isEmpty);
    show.advance(10);
    await tester.pump();
    await tester.tap(slot(5));
    expect(picks, [5]);
  });

  testWidgets('공개되면 좌석마다 누가 선공인지 종이 표로 알린다', (tester) async {
    await pump(tester, tabletFixture(ElevenTabletScreen.t03DrawReveal));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-draw-ticket-1')),
        matching: find.text(ElevenScreenCopy.ticketIAmFirst),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-draw-ticket-0')),
        matching: find.text(ElevenScreenCopy.ticketOtherIsFirst),
      ),
      findsOneWidget,
    );
  });

  testWidgets('남은 타일 수는 낸 카드가 자리에 놓이는 순간 줄어든다', (tester) async {
    final first = deskGame(phase: 'firstSubmit', round: 5, history: 4);
    final second = deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
    );
    final show = ElevenDeskShow()..sync(first, animate: false);
    addTearDown(show.dispose);
    int left() => int.parse(
      tester
          .widget<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('eleven-rem-1-black')),
              matching: find.bySubtype<Text>(),
            ),
          )
          .data!,
    );
    await pump(tester, first, show: show);
    final before = left();
    show.sync(second, animate: true);
    show.advance(show.beat!.slamAt - .1);
    await tester.pump();
    expect(left(), before);
    show.advance(.2);
    await tester.pump();
    expect(show.playing, isTrue);
    expect(left(), before - 1);
  });

  testWidgets('시간 선은 차례인 사람 큰 칸에만, 차례 연출이 끝난 뒤 나온다', (tester) async {
    final first = deskGame(phase: 'firstSubmit', round: 5, history: 4);
    final second = deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
    );
    final show = ElevenDeskShow()..sync(first, animate: false);
    addTearDown(show.dispose);
    await pump(tester, first, show: show);
    expect(timer(0), findsOneWidget);
    expect(timer(1), findsNothing);

    show.sync(second, animate: true);
    await pump(tester, second, show: show);
    expect(timer(0), findsNothing);
    expect(timer(1), findsNothing);
    show.advance(10);
    await tester.pump();
    expect(timer(1), findsOneWidget);
  });

  testWidgets('상대 남은 타일은 공개된 색만 세어 줄인다', (tester) async {
    // 4라운드까지: a 흑2 백2, b 흑1 백3. 이번 라운드 a가 흑을 냈다.
    await pump(
      tester,
      deskGame(phase: 'secondSubmit', round: 5, history: 4, colorA: 'black'),
    );
    String left(int seat, String color) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(ValueKey('eleven-rem-$seat-$color')),
            matching: find.bySubtype<Text>(),
          ),
        )
        .data!;
    expect([left(1, 'black'), left(1, 'white')], ['3', '3']);
    expect([left(0, 'black'), left(0, 'white')], ['5', '2']);
  });

  testWidgets('지난 라운드는 두 사람 모두에게 승패가 읽힌다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, deskGame(phase: 'firstSubmit', round: 5, history: 4));
    expect(
      find.bySemanticsLabel(ElevenScreenCopy.historySemantics(1, '흑', 'WIN')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(ElevenScreenCopy.historySemantics(1, '백', 'LOSE')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('eleven-history-5-0')), findsNothing);
    semantics.dispose();
  });

  testWidgets('종료 버튼은 점수와 승패가 나온 뒤 양쪽에 나오고 눌린다', (tester) async {
    var restart = 0, home = 0;
    final result = deskGame(
      phase: 'roundResult',
      round: 11,
      history: 11,
      colorA: 'black',
      colorB: 'white',
      resultWinner: 'a',
    );
    final end = deskGame(
      phase: 'finished',
      round: 11,
      history: 11,
      scores: {'a': 6, 'b': 4},
      winner: 'a',
    );
    final show = ElevenDeskShow()
      ..sync(result, animate: false)
      ..sync(end, animate: true)
      ..advance(4);
    addTearDown(show.dispose);
    await pump(
      tester,
      end,
      show: show,
      onRestart: () => restart++,
      onHome: () => home++,
    );
    for (final button in buttons) {
      expect(button, findsNothing);
    }
    show.advance(1);
    await tester.pump();
    for (final button in buttons) {
      await tester.tap(button);
    }
    expect((restart, home), (2, 2));
  });

  testWidgets('한 명이 누르면 네 버튼이 함께 잠긴다', (tester) async {
    var taps = 0;
    await pump(
      tester,
      tabletFixture(ElevenTabletScreen.t13Final),
      leaving: true,
      onRestart: () => taps++,
      onHome: () => taps++,
    );
    for (final button in buttons) {
      await tester.tap(button, warnIfMissed: false);
    }
    expect(taps, 0);
  });

  testWidgets('승부 없이 끝나면 결과 대신 종료 안내만 보인다', (tester) async {
    await pump(
      tester,
      tabletFixture(ElevenTabletScreen.t13Draw),
      closing: true,
    );
    expect(find.text(ElevenScreenCopy.toastGameOver), findsOneWidget);
    expect(buttons.first, findsNothing);
  });

  testWidgets('뽑기 칸은 리모컨으로 옮겨 가며 고르고 확인으로 뽑는다', (tester) async {
    final picks = <int>[];
    await pump(
      tester,
      deskGame(phase: 'drawPick', picks: {'a': 4}, picker: 'b'),
      onPick: picks.add,
    );
    Focus.of(
      tester.element(
        find.descendant(of: slot(3), matching: find.byType(SizedBox)).first,
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    // 가져간 4번 칸은 건너뜁니다.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(picks, [3, 5]);
  });
}
