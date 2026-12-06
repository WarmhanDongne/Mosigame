import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';

ElevenGameState tabletFixture(ElevenTabletScreen screen, {int elapsedMs = 0}) {
  final drawScreen = const {
    ElevenTabletScreen.t01DrawStart,
    ElevenTabletScreen.t02DrawSecondPick,
    ElevenTabletScreen.t02DrawBothPicked,
    ElevenTabletScreen.t03DrawReveal,
    ElevenTabletScreen.t03DrawFirst,
  }.contains(screen);
  final finished = const {
    ElevenTabletScreen.t10EarlyEnd,
    ElevenTabletScreen.t11AllRounds,
    ElevenTabletScreen.t13Final,
    ElevenTabletScreen.t13Draw,
  }.contains(screen);
  final result = const {
    ElevenTabletScreen.t07RoundWin,
    ElevenTabletScreen.t08RoundTie,
  }.contains(screen);
  final round = switch (screen) {
    ElevenTabletScreen.t04LastRound ||
    ElevenTabletScreen.t11AllRounds ||
    ElevenTabletScreen.t13Draw => 11,
    ElevenTabletScreen.t10EarlyEnd => 9,
    ElevenTabletScreen.t04FirstChoosing => 1,
    _ => 5,
  };
  final phase = switch (screen) {
    ElevenTabletScreen.t01DrawStart ||
    ElevenTabletScreen.t02DrawSecondPick ||
    ElevenTabletScreen.t02DrawBothPicked => 'drawPick',
    ElevenTabletScreen.t03DrawReveal ||
    ElevenTabletScreen.t03DrawFirst => 'drawReveal',
    ElevenTabletScreen.t05SecondChoosing ||
    ElevenTabletScreen.t06FirstAutoSubmitted => 'secondSubmit',
    ElevenTabletScreen.t06AutoSubmitted ||
    ElevenTabletScreen.t07RoundWin ||
    ElevenTabletScreen.t08RoundTie => 'roundResult',
    _ => 'firstSubmit',
  };
  final draw = <String, Object?>{
    'purpose': 'firstPlayer',
    'order': ['a', 'b'],
    'picks': switch (screen) {
      ElevenTabletScreen.t01DrawStart => <String, int>{},
      ElevenTabletScreen.t02DrawSecondPick => {'a': 4},
      _ => {'a': 4, 'b': 10},
    },
    'nextPickerUid': screen == ElevenTabletScreen.t01DrawStart
        ? 'a'
        : screen == ElevenTabletScreen.t02DrawSecondPick
        ? 'b'
        : null,
    if (screen == ElevenTabletScreen.t03DrawReveal ||
        screen == ElevenTabletScreen.t03DrawFirst)
      'revealed': {'a': 7, 'b': 11},
    if (screen == ElevenTabletScreen.t03DrawReveal ||
        screen == ElevenTabletScreen.t03DrawFirst)
      'winnerUid': 'b',
  };
  final submittedA =
      phase == 'secondSubmit' || phase == 'roundResult' || finished;
  final submittedB = phase == 'roundResult' || finished;
  final historyCount = drawScreen
      ? 0
      : result || finished
      ? round
      : round - 1;
  return ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': finished ? 'finished' : 'playing',
      'phase': finished ? 'finished' : phase,
      'startedAt': 1000,
      'revision': 5,
      'round': round,
      'players': {
        'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
        'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
      },
      'scores': screen == ElevenTabletScreen.t13Draw
          ? {'a': 5, 'b': 5}
          : {'a': 6, 'b': 4},
      'firstUid': 'a',
      'secondUid': 'b',
      'turnUid': phase == 'firstSubmit'
          ? 'a'
          : phase == 'secondSubmit'
          ? 'b'
          : null,
      'turnDeadlineAt':
          DateTime.now().millisecondsSinceEpoch +
          (elapsedMs > 0
              ? 60000
              : screen == ElevenTabletScreen.t04LastRound
              ? 9000
              : 48000) -
          elapsedMs,
      'currentRound': {
        'round': round,
        if (submittedA) 'firstColor': 'black',
        if (submittedB) 'secondColor': 'white',
        if (screen == ElevenTabletScreen.t08RoundTie) 'secondColor': 'black',
        if (screen == ElevenTabletScreen.t06FirstAutoSubmitted)
          'autoSubmitted': {'a': true},
        if (screen == ElevenTabletScreen.t06AutoSubmitted)
          'autoSubmitted': {'b': true},
      },
      if (drawScreen) 'draw': draw,
      if (result)
        'lastRoundResult': {
          'round': round,
          if (screen == ElevenTabletScreen.t07RoundWin) 'winnerUid': 'a',
        },
      if (finished && screen != ElevenTabletScreen.t13Draw) 'winnerUid': 'a',
      if (finished)
        'finishReason': screen == ElevenTabletScreen.t13Draw
            ? 'draw'
            : 'winner',
      if (finished)
        'finishDetail': screen == ElevenTabletScreen.t10EarlyEnd
            ? 'earlyEnd'
            : 'allRounds',
    }),
    history: parseElevenHistory(_history(historyCount, round, screen)),
  );
}

/// 전적 픽스처. 이긴 사람이 다음 라운드 선공이고 동점이면 선공이 그대로다(1라운드 선공 a).
/// 홀수 라운드는 선공, 짝수 라운드는 후공이 이기고 3의 배수 라운드는 동점(같은 숫자라 같은 색)이다.
/// 이 규칙으로 1·5·11라운드 선공이 공개 상태 `firstUid: 'a'`와 맞는다.
List<Map<String, Object?>> _history(
  int count,
  int round,
  ElevenTabletScreen screen,
) {
  final entries = <Map<String, Object?>>[];
  var first = 'a';
  for (var r = 1; r <= count; r++) {
    final second = first == 'a' ? 'b' : 'a';
    final tie =
        r % 3 == 0 || (r == round && screen == ElevenTabletScreen.t08RoundTie);
    final winner = tie ? null : (r.isOdd ? first : second);
    entries.add({
      'round': r,
      'firstUid': first,
      'colors': {'a': 'black', 'b': tie ? 'black' : 'white'},
      'winnerUid': ?winner,
    });
    if (winner != null) first = winner;
  }
  return entries;
}
