// ELEVEN Preview들이 함께 쓰는 예시 게임 상태입니다. Firebase 없이 서버 공개 값 모양만 만듭니다.
//
// a는 태블릿 아래(좌석 0), b는 위(좌석 1)에 앉습니다.
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';

ElevenGameState elevenSample({
  required String phase,
  int round = 5,
  String first = 'a',
  Map<String, int> picks = const {},
  Map<String, int> revealed = const {},
  String? drawWinner,
  String? colorA,
  String? colorB,
  Set<String> auto = const {},
  String? winner,
  bool tie = false,
  Map<String, int> scores = const {'a': 2, 'b': 1},
  bool early = false,
  int? deadline,
  int startedAt = 1000,
  String characterA = 'cat',
  String characterB = 'kindbear',
}) {
  final second = first == 'a' ? 'b' : 'a';
  final colors = {'a': colorA, 'b': colorB};
  final finished = phase == 'finished';
  final judged = finished || phase == 'roundResult';
  final draw = phase.startsWith('draw');
  final past = draw
      ? 0
      : judged
      ? round
      : round - 1;
  return ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': finished ? 'finished' : 'playing',
      'phase': phase,
      'startedAt': startedAt,
      'revision': 1,
      'round': draw ? 1 : round,
      'players': {
        'a': {
          'uid': 'a',
          'nickname': '하준',
          'seatIndex': 0,
          'characterId': characterA,
        },
        'b': {
          'uid': 'b',
          'nickname': '진성',
          'seatIndex': 1,
          'characterId': characterB,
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
          ? deadline ?? DateTime.now().millisecondsSinceEpoch + 60000
          : null,
      'currentRound': {
        'round': round,
        'firstColor': ?colors[first],
        'secondColor': ?colors[second],
        'autoSubmitted': {for (final uid in auto) uid: true},
      },
      if (draw)
        'draw': {
          'purpose': 'firstPlayer',
          'order': ['a', 'b'],
          'picks': picks,
          'nextPickerUid': phase == 'drawReveal'
              ? null
              : ['a', 'b'].where((uid) => !picks.containsKey(uid)).firstOrNull,
          if (revealed.isNotEmpty) 'revealed': revealed,
          'winnerUid': ?drawWinner,
        },
      if (phase == 'roundResult')
        'lastRoundResult': {'round': round, if (!tie) 'winnerUid': ?winner},
      if (finished) 'winnerUid': ?winner,
      if (finished) 'finishReason': winner == null ? 'draw' : 'winner',
      if (finished) 'finishDetail': early ? 'earlyEnd' : 'allRounds',
    }),
    history: parseElevenHistory([
      for (var r = 1; r <= past; r++)
        {
          'round': r,
          'firstUid': 'a',
          'colors': r == round && judged
              ? {'a': colorA ?? 'black', 'b': colorB ?? 'white'}
              : {
                  'a': r.isOdd ? 'black' : 'white',
                  'b': r % 4 == 0 || r.isOdd ? 'white' : 'black',
                },
          if (r == round && judged) ...{
            if (!tie) 'winnerUid': ?winner,
          } else if (r % 4 != 0)
            'winnerUid': r.isOdd ? 'a' : 'b',
        },
    ]),
  );
}
