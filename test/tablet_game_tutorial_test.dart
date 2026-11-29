import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/tutorial/tutorial_session.dart';
import 'package:project00/platform/home/tablet/tablet_game_tutorial.dart';

void main() {
  TutorialSnapshot snapshot(Map<String, bool> completed) =>
      TutorialSnapshot.fromValue({
        'players': {
          for (final entry in completed.entries)
            entry.key: {'gameId': 'liars_poker', 'seen': entry.value},
        },
      });

  test('참가자 중 한 명이라도 미완료이면 전체 튜토리얼이 필요하다', () {
    expect(
      tutorialNeedDecision(
        snapshot: snapshot({'a': true, 'b': false}),
        gameId: 'liars_poker',
        uids: const ['a', 'b'],
      ),
      isTrue,
    );
  });

  test('모든 참가자가 완료했으면 전체 튜토리얼을 건너뛴다', () {
    expect(
      tutorialNeedDecision(
        snapshot: snapshot({'a': true, 'b': true}),
        gameId: 'liars_poker',
        uids: const ['a', 'b'],
      ),
      isFalse,
    );
  });

  test('참가자 응답이 아직 없거나 다른 게임 응답이면 결정을 기다린다', () {
    expect(
      tutorialNeedDecision(
        snapshot: snapshot({'a': true}),
        gameId: 'liars_poker',
        uids: const ['a', 'b'],
      ),
      isNull,
    );
    expect(
      tutorialNeedDecision(
        snapshot: TutorialSnapshot.fromValue({
          'players': {
            'a': {'gameId': 'final_call', 'seen': true},
          },
        }),
        gameId: 'liars_poker',
        uids: const ['a'],
      ),
      isNull,
    );
  });
}
