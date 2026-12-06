import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

ElevenGameState _game(String phase, int round) =>
    ElevenGameState.initial().copyWith(
      loading: false,
      public: ElevenPublicSnapshot.fromValue({
        'status': 'playing',
        'phase': phase,
        'round': round,
      }),
      history: parseElevenHistory([
        {
          'round': 1,
          'firstUid': 'a',
          'colors': {'a': 'black', 'b': 'white'},
          'winnerUid': 'a',
        },
        {
          'round': 2,
          'firstUid': 'a',
          'colors': {'a': 'white', 'b': 'black'},
          'winnerUid': 'b',
        },
      ]),
    );

void main() {
  test('round result keeps just-judged history hidden until next round', () {
    expect(
      visibleElevenTabletHistory(
        _game('roundResult', 2),
      ).map((entry) => entry.round).toList(),
      [1],
    );
    expect(
      visibleElevenTabletHistory(
        _game('firstSubmit', 3),
      ).map((entry) => entry.round).toList(),
      [1, 2],
    );
  });
}
