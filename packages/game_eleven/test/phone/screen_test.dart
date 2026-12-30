// ELEVEN v2 휴대폰 화면 선택은 허용된 public/private snapshot만 사용한다.
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/private_state_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';

ElevenPhoneScreen screen(
  Map<String, Object?> public, {
  String uid = 'a',
  Map<String, Object?> private = const {},
  int? local,
  bool autoHoldElapsed = false,
  bool drawResultRevealed = true,
  bool gameEndRevealed = true,
}) {
  final game = ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': 'playing',
      'round': 5,
      'firstUid': 'a',
      'secondUid': 'b',
      ...public,
    }),
    private: ElevenPrivateSnapshot.fromValue({
      'tiles': [0, 1, 2, 3],
      ...private,
    }),
  );
  return resolveElevenPhoneScreen(
    game,
    uid: uid,
    locallySubmittedRound: local,
    autoHoldElapsed: autoHoldElapsed,
    drawResultRevealed: drawResultRevealed,
    gameEndRevealed: gameEndRevealed,
  );
}

void main() {
  test('v2 IDs are P01–P10 and G1–G7', () {
    final ids = [for (final item in ElevenPhoneScreen.values) ?item.id];
    expect(ids.toSet().length, ids.length);
    expect(ids.toSet(), {
      for (var i = 1; i <= 10; i++) 'P${i.toString().padLeft(2, '0')}',
      for (var i = 1; i <= 7; i++) 'G$i',
    });
  });

  test('draw guide and reveal use only first-player draw', () {
    expect(screen({'phase': 'drawPick'}), ElevenPhoneScreen.p01DrawWait);
    final draw = {
      'purpose': 'firstPlayer',
      'order': ['a', 'b'],
      'picks': <String, int>{},
      'nextPickerUid': 'a',
    };
    expect(
      screen({'phase': 'drawPick', 'draw': draw}),
      ElevenPhoneScreen.g1DrawMyTurn,
    );
    expect(
      screen({'phase': 'drawPick', 'draw': draw}, uid: 'b'),
      ElevenPhoneScreen.g2DrawOtherFirst,
    );
    final picked = {
      ...draw,
      'picks': {'a': 0},
      'nextPickerUid': 'b',
    };
    expect(
      screen({'phase': 'drawPick', 'draw': picked}),
      ElevenPhoneScreen.g3DrawPicked,
    );
    final revealed = {
      ...picked,
      'revealed': {'a': 7, 'b': 3},
      'winnerUid': 'a',
    };
    expect(
      screen({
        'phase': 'drawReveal',
        'draw': revealed,
      }, drawResultRevealed: false),
      ElevenPhoneScreen.g3DrawPicked,
    );
    expect(
      screen({'phase': 'drawReveal', 'draw': revealed}),
      ElevenPhoneScreen.g4DrawResultFirst,
    );
    expect(
      screen({'phase': 'drawReveal', 'draw': revealed}, uid: 'b'),
      ElevenPhoneScreen.g5DrawResultSecond,
    );
  });

  test('submission and turn phases select P02–P07 and G6', () {
    expect(
      screen({'phase': 'firstSubmit'}),
      ElevenPhoneScreen.p02FirstChoosing,
    );
    // 제출 응답이 다음 상태보다 먼저 와도 고르는 화면으로 되돌아가지 않는다.
    expect(
      screen({'phase': 'firstSubmit'}, local: 5),
      ElevenPhoneScreen.p04FirstSubmitted,
    );
    expect(
      screen({'phase': 'firstSubmit'}, uid: 'b'),
      ElevenPhoneScreen.p03SecondPreselect,
    );
    expect(
      screen({'phase': 'secondSubmit'}),
      ElevenPhoneScreen.p04FirstSubmitted,
    );
    expect(
      screen({'phase': 'secondSubmit'}, uid: 'b'),
      ElevenPhoneScreen.p05SecondChoosing,
    );
    expect(
      screen({'phase': 'secondSubmit'}, uid: 'b', local: 5),
      ElevenPhoneScreen.g6RoundResultWait,
    );
    expect(
      screen({
        'phase': 'secondSubmit',
        'currentRound': {
          'round': 5,
          'firstColor': 'black',
          'secondColor': 'white',
        },
      }),
      ElevenPhoneScreen.g6RoundResultWait,
    );
    expect(
      screen({'phase': 'roundResult'}),
      ElevenPhoneScreen.g6RoundResultWait,
    );
    expect(
      screen(
        {'phase': 'firstSubmit', 'round': 11},
        private: {
          'tiles': [11],
        },
      ),
      ElevenPhoneScreen.p07LastTile,
    );
    expect(
      screen(
        {'phase': 'secondSubmit', 'round': 11},
        uid: 'b',
        private: {
          'tiles': [11],
        },
      ),
      ElevenPhoneScreen.p07LastTile,
    );
    expect(
      screen(
        {'phase': 'firstSubmit', 'round': 11},
        uid: 'b',
        private: {
          'tiles': [11],
        },
      ),
      ElevenPhoneScreen.p03SecondPreselect,
    );
  });

  test('automatic submission holds P06 then moves to G6', () {
    final auto = {
      'tiles': [1, 2],
      'submission': {'round': 5, 'value': 0, 'auto': true},
    };
    expect(
      screen({'phase': 'secondSubmit'}, uid: 'b', private: auto),
      ElevenPhoneScreen.p06AutoSubmitted,
    );
    expect(
      screen(
        {'phase': 'secondSubmit'},
        uid: 'b',
        private: auto,
        autoHoldElapsed: true,
      ),
      ElevenPhoneScreen.g6RoundResultWait,
    );
    expect(
      screen({'phase': 'roundResult'}, uid: 'b', private: auto),
      ElevenPhoneScreen.p06AutoSubmitted,
    );
    expect(
      screen(
        {'phase': 'roundResult'},
        uid: 'b',
        private: auto,
        autoHoldElapsed: true,
      ),
      ElevenPhoneScreen.g6RoundResultWait,
    );
  });

  test(
    'first auto submission returns to P04 until the second color arrives',
    () {
      final auto = {
        'tiles': [1, 2],
        'submission': {'round': 5, 'value': 0, 'auto': true},
      };
      final waiting = {
        'phase': 'secondSubmit',
        'currentRound': {'round': 5, 'firstColor': 'black'},
      };
      expect(
        screen(waiting, private: auto),
        ElevenPhoneScreen.p06AutoSubmitted,
      );
      expect(
        screen(waiting, private: auto, autoHoldElapsed: true),
        ElevenPhoneScreen.p04FirstSubmitted,
      );
      expect(
        screen(
          {
            ...waiting,
            'currentRound': {
              'round': 5,
              'firstColor': 'black',
              'secondColor': 'white',
            },
          },
          private: auto,
          autoHoldElapsed: true,
        ),
        ElevenPhoneScreen.g6RoundResultWait,
      );
    },
  );

  test('winner, loser and draw remain on result screens', () {
    final finish = {
      'status': 'finished',
      'phase': 'finished',
      'winnerUid': 'a',
      'finishReason': 'winner',
      'finishDetail': 'allRounds',
    };
    expect(screen(finish), ElevenPhoneScreen.p08Winner);
    expect(screen(finish, uid: 'b'), ElevenPhoneScreen.p09Loser);
    expect(
      screen({...finish, 'finishDetail': 'earlyEnd'}, gameEndRevealed: false),
      ElevenPhoneScreen.g7EarlyEnd,
    );
    // 끝까지 한 판도 태블릿이 점수를 굴리기 전에는 승패를 말하지 않는다.
    expect(
      screen(finish, gameEndRevealed: false),
      ElevenPhoneScreen.g6RoundResultWait,
    );
    expect(
      screen({
        'status': 'finished',
        'phase': 'finished',
        'finishReason': 'draw',
        'finishDetail': 'allRounds',
      }),
      ElevenPhoneScreen.p10Draw,
    );
    expect(
      screen({
        'status': 'finished',
        'phase': 'finished',
        'finishReason': 'insufficientPlayers',
      }),
      ElevenPhoneScreen.closing,
    );
  });
}
