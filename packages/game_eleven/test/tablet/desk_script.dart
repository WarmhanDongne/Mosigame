import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';

/// 상판 장면 시험용 서버 상태입니다. a는 아래(좌석 0), b는 위(좌석 1)에 앉습니다.
ElevenGameState deskGame({
  required String phase,
  int round = 1,
  Map<String, int> picks = const {},
  String? picker,
  Map<String, int> revealed = const {},
  String? drawWinner,
  String first = 'a',
  String? colorA,
  String? colorB,
  Set<String> auto = const {},
  int history = 0,
  String? resultWinner,
  bool tie = false,
  Map<String, int> scores = const {'a': 0, 'b': 0},
  String? winner,
  bool early = false,
  int startedAt = 1000,
  int? deadline,
}) {
  final second = first == 'a' ? 'b' : 'a';
  final finished = phase == 'finished';
  final colors = {'a': ?colorA, 'b': ?colorB};
  return ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': finished ? 'finished' : 'playing',
      'phase': phase,
      'startedAt': startedAt,
      'revision': 1,
      'round': round,
      'players': {
        'a': {
          'uid': 'a',
          'nickname': 'Ann',
          'seatIndex': 0,
          'characterId': 'cat',
        },
        'b': {
          'uid': 'b',
          'nickname': 'Bo',
          'seatIndex': 1,
          'characterId': 'kindbear',
        },
      },
      'scores': scores,
      'firstUid': first,
      'secondUid': second,
      'turnUid': switch (phase) {
        'firstSubmit' => first,
        'secondSubmit' => second,
        _ => null,
      },
      'turnDeadlineAt': phase.endsWith('Submit')
          ? deadline ?? DateTime.now().millisecondsSinceEpoch + 48000
          : null,
      'currentRound': {
        'round': round,
        'firstColor': ?colors[first],
        'secondColor': ?colors[second],
        'autoSubmitted': {for (final uid in auto) uid: true},
      },
      if (phase.startsWith('draw'))
        'draw': {
          'purpose': 'firstPlayer',
          'order': ['a', 'b'],
          'picks': picks,
          'nextPickerUid': picker,
          if (revealed.isNotEmpty) 'revealed': revealed,
          'winnerUid': ?drawWinner,
        },
      if (resultWinner != null || tie)
        'lastRoundResult': {'round': round, 'winnerUid': ?resultWinner},
      'winnerUid': ?winner,
      if (finished) 'finishReason': winner == null ? 'draw' : 'winner',
      if (finished) 'finishDetail': early ? 'earlyEnd' : 'allRounds',
    }),
    history: parseElevenHistory([
      for (var r = 1; r <= history; r++)
        {
          'round': r,
          'firstUid': 'a',
          'colors': {
            'a': r.isOdd ? 'black' : 'white',
            'b': r % 4 == 0 ? 'white' : (r.isOdd ? 'white' : 'black'),
          },
          if (r % 4 != 0) 'winnerUid': r.isOdd ? 'a' : 'b',
        },
    ]),
  );
}
