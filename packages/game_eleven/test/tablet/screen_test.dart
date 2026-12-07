import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';

ElevenGameState _game(Map<String, Object?> fields) =>
    ElevenGameState.initial().copyWith(
      loading: false,
      public: ElevenPublicSnapshot.fromValue({
        'status': 'playing',
        'phase': 'firstSubmit',
        'round': 4,
        'firstUid': 'a',
        'secondUid': 'b',
        ...fields,
      }),
    );

ElevenTabletScreen _screen(
  Map<String, Object?> fields, {
  bool roundIntro = false,
  bool resultRevealed = true,
  bool endRevealed = true,
  bool drawRevealed = true,
  bool firstVisible = false,
}) => resolveElevenTabletScreen(
  _game(fields),
  roundIntroActive: roundIntro,
  roundResultRevealed: resultRevealed,
  gameEndRevealed: endRevealed,
  drawRevealed: drawRevealed,
  drawFirstVisible: firstVisible,
);

void main() {
  test('v2 screen IDs are unique', () {
    final ids = [for (final screen in ElevenTabletScreen.values) ?screen.id];
    expect(ids.toSet().length, ids.length);
    expect(
      ids,
      containsAll([
        'T01-F4',
        'T02-F4',
        'T02-F4-2',
        'T03-F4',
        'T03-F4-D',
        'T04-N',
        'T04-N-11',
        'T05-N',
        'T06-N',
        'T06-N-A',
        'T07-N-D',
        'T08-N-D',
        'T09-N-R',
        'T10-N-D',
        'T11-N-D',
        'T13-N',
        'T13-D-N',
      ]),
    );
  });

  test('draw screens follow picks and reveal timing', () {
    Map<String, Object?> draw(Map<String, int> picks) => {
      'phase': 'drawPick',
      'draw': {
        'purpose': 'firstPlayer',
        'order': ['a', 'b'],
        'picks': picks,
        'nextPickerUid': picks.isEmpty ? 'a' : 'b',
      },
    };
    expect(_screen(draw({})), ElevenTabletScreen.t01DrawStart);
    expect(_screen(draw({'a': 0})), ElevenTabletScreen.t02DrawSecondPick);
    expect(
      _screen(draw({'a': 0, 'b': 10})),
      ElevenTabletScreen.t02DrawBothPicked,
    );
    final reveal = {
      ...draw({'a': 0, 'b': 10}),
      'phase': 'drawReveal',
    };
    expect(
      _screen(reveal, drawRevealed: false),
      ElevenTabletScreen.t02DrawBothPicked,
    );
    expect(_screen(reveal), ElevenTabletScreen.t03DrawReveal);
    expect(
      _screen(reveal, firstVisible: true),
      ElevenTabletScreen.t03DrawFirst,
    );
  });

  test('submit screens cover last round and both timeout directions', () {
    expect(_screen({}), ElevenTabletScreen.t04FirstChoosing);
    expect(_screen({'round': 11}), ElevenTabletScreen.t04LastRound);
    expect(_screen({}, roundIntro: true), ElevenTabletScreen.t09RoundIntro);
    expect(
      _screen({'phase': 'secondSubmit'}),
      ElevenTabletScreen.t05SecondChoosing,
    );
    expect(
      _screen({
        'phase': 'secondSubmit',
        'currentRound': {
          'round': 4,
          'autoSubmitted': {'a': true},
        },
      }),
      ElevenTabletScreen.t06FirstAutoSubmitted,
    );
    expect(
      _screen({
        'phase': 'roundResult',
        'currentRound': {
          'round': 4,
          'autoSubmitted': {'b': true},
        },
      }, resultRevealed: false),
      ElevenTabletScreen.t06AutoSubmitted,
    );
  });

  test('round result and final result include natural draw', () {
    expect(
      _screen({
        'phase': 'roundResult',
        'lastRoundResult': {'round': 4, 'winnerUid': 'a'},
      }),
      ElevenTabletScreen.t07RoundWin,
    );
    expect(
      _screen({
        'phase': 'roundResult',
        'lastRoundResult': {'round': 4},
      }),
      ElevenTabletScreen.t08RoundTie,
    );
    Map<String, Object?> ended(String reason, String detail) => {
      'status': 'finished',
      'phase': 'finished',
      'finishReason': reason,
      'finishDetail': detail,
      if (reason == 'winner') 'winnerUid': 'a',
    };
    expect(
      _screen(ended('winner', 'earlyEnd'), endRevealed: false),
      ElevenTabletScreen.t10EarlyEnd,
    );
    expect(
      _screen(ended('winner', 'allRounds'), endRevealed: false),
      ElevenTabletScreen.t11AllRounds,
    );
    expect(_screen(ended('winner', 'allRounds')), ElevenTabletScreen.t13Final);
    expect(_screen(ended('draw', 'allRounds')), ElevenTabletScreen.t13Draw);
    expect(
      resolveElevenTabletStage(_game(ended('draw', 'allRounds'))),
      ElevenTabletStage.result,
    );
    expect(
      _screen(ended('insufficientPlayers', 'allRounds')),
      ElevenTabletScreen.closing,
    );
  });
}
