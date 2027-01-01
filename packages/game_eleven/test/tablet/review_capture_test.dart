import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'package:game_kit/core/constants/room_character.dart';

import '../support/eleven_test_support.dart';
import 'desk_script.dart';

/// 시안 대조용 캡처입니다. `ELEVEN_REVIEW=1 flutter test --update-goldens`로만 만듭니다.
void main() {
  setUpAll(loadElevenTestFonts);

  Future<void> pumpDesk(
    WidgetTester tester,
    ElevenGameState game, {
    ElevenDeskShow? show,
    Size size = ElevenDeskLayout.size,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: ElevenTabletBoardView(
            game: game,
            show: show,
            onPick: (_) {},
            rules: (_) => const SizedBox(),
            settings: (_) => const SizedBox(),
            onRestart: () {},
            onHome: () {},
          ),
        ),
      ),
    );
    final context = tester.element(find.byType(ElevenTabletBoardView));
    await tester.runAsync(() async {
      for (final asset in [
        ElevenImages.deskCream,
        ElevenImages.deskBrown,
        roomCharacterById('cat').topAssetPath!,
        roomCharacterById('kindbear').topAssetPath!,
        roomCharacterById('cat').turnAssetPath!,
        roomCharacterById('kindbear').turnAssetPath!,
      ]) {
        await precacheImage(AssetImage(asset), context);
      }
    });
    await tester.pump();
  }

  Future<void> shoot(WidgetTester tester, String name) => captureElevenReview(
    tester,
    find.byType(ElevenTabletBoardView),
    lane: 'tablet',
    name: name,
  );

  final stills = <String, ElevenGameState>{
    'T11_draw': deskGame(phase: 'drawPick', picker: 'a'),
    'T12_draw_second': deskGame(
      phase: 'drawPick',
      picks: {'a': 4},
      picker: 'b',
    ),
    'T14_reveal': deskGame(
      phase: 'drawReveal',
      picks: {'a': 4, 'b': 8},
      revealed: {'a': 7, 'b': 4},
      drawWinner: 'a',
    ),
    'T21_first': deskGame(phase: 'firstSubmit', round: 5, history: 4),
    'T22_second': deskGame(
      phase: 'secondSubmit',
      round: 5,
      history: 4,
      colorA: 'black',
    ),
    'T2W_warning': deskGame(
      phase: 'firstSubmit',
      round: 5,
      history: 4,
      deadline: DateTime.now().millisecondsSinceEpoch + 8000,
    ),
    'T21_last': deskGame(phase: 'firstSubmit', round: 11, history: 10),
    'T31_early': deskGame(
      phase: 'finished',
      round: 9,
      history: 9,
      scores: {'a': 6, 'b': 2},
      winner: 'a',
      early: true,
    ),
    'T33_final': deskGame(
      phase: 'finished',
      round: 11,
      history: 11,
      scores: {'a': 6, 'b': 4},
      winner: 'a',
    ),
    'T34_draw': deskGame(
      phase: 'finished',
      round: 11,
      history: 11,
      scores: {'a': 5, 'b': 5},
    ),
  };
  for (final MapEntry(key: name, value: game) in stills.entries) {
    testWidgets('정지 $name', (tester) async {
      await pumpDesk(tester, game);
      await shoot(tester, name);
    }, skip: !elevenReviewEnabled);
  }

  // 시작 인트로(시안 A0)와 이어지는 카드 펼치기입니다.
  testWidgets('연출 intro', (tester) async {
    final game = deskGame(phase: 'drawPick', picker: 'a');
    final show = ElevenDeskShow()..sync(game, animate: true);
    addTearDown(show.dispose);
    await pumpDesk(tester, game, show: show);
    var now = 0.0;
    for (final at in const [
      .1, .2, .6, 1.2, 1.5, 2.15, 2.75, 3.3, 3.6, 4.2, 4.6, 4.9, 5.39, //
    ]) {
      show.advance(at - now);
      now = at;
      await tester.pump();
      await shoot(
        tester,
        'm_intro_${(at * 100).round().toString().padLeft(4, '0')}',
      );
    }
  }, skip: !elevenReviewEnabled);

  final motions = <String, (ElevenGameState, ElevenGameState, List<double>)>{
    'pick': (
      deskGame(phase: 'drawPick', picker: 'a'),
      deskGame(phase: 'drawPick', picks: {'a': 7}, picker: 'b'),
      [.5, 1.1, 1.6, 2.2, 2.8],
    ),
    'reveal': (
      deskGame(phase: 'drawPick', picks: {'a': 7}, picker: 'b'),
      deskGame(
        phase: 'drawReveal',
        picks: {'a': 7, 'b': 2},
        revealed: {'a': 7, 'b': 4},
        drawWinner: 'a',
      ),
      [3.2, 3.9, 4.6, 5.2, 6.3],
    ),
    'to_board': (
      deskGame(
        phase: 'drawReveal',
        picks: {'a': 7, 'b': 2},
        revealed: {'a': 7, 'b': 4},
        drawWinner: 'a',
      ),
      deskGame(phase: 'firstSubmit'),
      [.3, 1.3, 1.8],
    ),
    'push': (
      deskGame(phase: 'firstSubmit', round: 5, history: 4),
      deskGame(phase: 'secondSubmit', round: 5, history: 4, colorA: 'black'),
      [1.6, 2.3, 3.1, 3.6, 3.75, 4.1, 4.6, 4.8, 5.0],
    ),
    'bump': (
      deskGame(phase: 'secondSubmit', round: 5, history: 4, colorA: 'black'),
      deskGame(
        phase: 'roundResult',
        round: 5,
        history: 5,
        colorA: 'black',
        colorB: 'white',
        resultWinner: 'b',
      ),
      [2.0, 3.5, 4.2, 4.6, 4.9, 5.1, 5.6, 5.95, 6.3, 6.6, 7.25, 8.1],
    ),
    'next_round': (
      deskGame(
        phase: 'roundResult',
        round: 5,
        history: 5,
        colorA: 'black',
        colorB: 'white',
        resultWinner: 'a',
      ),
      deskGame(phase: 'firstSubmit', round: 6, history: 5),
      [.15, .4, .8],
    ),
    'end': (
      deskGame(
        phase: 'roundResult',
        round: 11,
        history: 11,
        colorA: 'black',
        colorB: 'white',
        resultWinner: 'a',
        scores: {'a': 6, 'b': 4},
      ),
      deskGame(
        phase: 'finished',
        round: 11,
        history: 11,
        colorA: 'black',
        colorB: 'white',
        scores: {'a': 6, 'b': 4},
        winner: 'a',
      ),
      [1.0, 1.7, 2.6, 3.55, 3.9, 4.69],
    ),
  };
  for (final MapEntry(key: name, value: (from, to, times)) in motions.entries) {
    testWidgets('연출 $name', (tester) async {
      final show = ElevenDeskShow()..sync(from, animate: false);
      addTearDown(show.dispose);
      await pumpDesk(tester, from, show: show);
      show.sync(to, animate: true);
      await pumpDesk(tester, to, show: show);
      var now = 0.0;
      for (final at in times) {
        show.advance(at - now);
        now = at;
        await tester.pump();
        await shoot(
          tester,
          'm_${name}_${(at * 100).round().toString().padLeft(4, '0')}',
        );
      }
    }, skip: !elevenReviewEnabled);
  }
}
