import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/phone/widgets/game_action_tour.dart';
import 'package:game_kit/tutorial/tutorial_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('TutorialSnapshot', () {
    test('진행 상태와 플레이어 응답을 읽는다', () {
      final snapshot = TutorialSnapshot.fromValue({
        'session': {
          'id': 's1',
          'gameId': 'liars_poker',
          'round': 1,
          'step': 3,
          'phase': 0,
          'ended': false,
          'players': ['a', 'b'],
        },
        'players': {
          'a': {
            'gameId': 'liars_poker',
            'seen': false,
            'sid': 's1',
            'round': 1,
            'step': 3,
            'phase': 0,
            'done': true,
            'value': '0,2',
            'memo': '0,2',
          },
          'b': {'gameId': 'liars_poker', 'seen': true},
        },
      });

      final session = snapshot.session!;
      expect(session.players, ['a', 'b']);
      expect(session.running, isTrue);
      expect(snapshot.entryOf('a').doneAt(session), isTrue);
      expect(snapshot.entryOf('a').memo, '0,2');
      expect(snapshot.entryOf('b').doneAt(session), isFalse);
      expect(snapshot.entryOf('b').seen, isTrue);
      expect(snapshot.entryOf('c').belongsTo(session), isFalse);
    });

    test('다른 회차 응답은 지금 단계 완료로 보지 않는다', () {
      final snapshot = TutorialSnapshot.fromValue({
        'session': {
          'id': 's1',
          'gameId': 'g',
          'round': 2,
          'step': 0,
          'players': ['a'],
        },
        'players': {
          'a': {'sid': 's1', 'round': 1, 'step': 0, 'phase': 0, 'done': true},
        },
      });
      expect(snapshot.entryOf('a').doneAt(snapshot.session!), isFalse);
    });

    test('RTDB가 숫자 키 맵으로 준 플레이어 목록도 읽는다', () {
      final session = TutorialSession.fromValue({
        'id': 's',
        'gameId': 'g',
        'players': {'0': 'a', '1': 'b'},
        'result': 'start',
      })!;
      expect(session.players, ['a', 'b']);
      expect(session.running, isFalse);
    });

    test('응답을 다시 쓰면 값이 보존된다', () {
      const entry = TutorialEntry(uid: 'a', gameId: 'g', sid: 's', memo: '1');
      final next = entry.copyWith(step: 4, done: true, value: 'ok');
      expect(next.memo, '1');
      expect(TutorialEntry.fromValue('a', next.toMap()).value, 'ok');
    });
  });

  group('TutorialSeenStore', () {
    test('완료 기록은 사용자와 게임별로 분리한다', () async {
      await TutorialSeenStore.markSeen('a', 'liars_poker', syncRemote: false);

      expect(
        await TutorialSeenStore.isSeen('a', 'liars_poker', syncRemote: false),
        isTrue,
      );
      expect(
        await TutorialSeenStore.isSeen('b', 'liars_poker', syncRemote: false),
        isFalse,
      );
      expect(
        await TutorialSeenStore.isSeen('a', 'final_call', syncRemote: false),
        isFalse,
      );
    });

    test('기존 bool 완료 기록은 튜토리얼 버전 1로 승계한다', () async {
      SharedPreferences.setMockInitialValues({
        'mosigame.tutorialSeen.a.liars_poker': true,
      });

      expect(
        await TutorialSeenStore.isSeen('a', 'liars_poker', syncRemote: false),
        isTrue,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('mosigame.tutorialVersion.a.liars_poker'), 1);
    });

    test('이전 버전 완료자는 새 버전 튜토리얼을 다시 본다', () async {
      await TutorialSeenStore.markSeen(
        'a',
        'liars_poker',
        version: 1,
        syncRemote: false,
      );
      expect(
        await TutorialSeenStore.isSeen(
          'a',
          'liars_poker',
          version: 2,
          syncRemote: false,
        ),
        isFalse,
      );
      await TutorialSeenStore.markSeen(
        'a',
        'liars_poker',
        version: 2,
        syncRemote: false,
      );
      expect(
        await TutorialSeenStore.isSeen(
          'a',
          'liars_poker',
          version: 2,
          syncRemote: false,
        ),
        isTrue,
      );
    });

    test('개인 조작 안내 기록은 튜토리얼 및 다른 사용자와 분리한다', () async {
      await TutorialSeenStore.markSeen('a', 'liars_poker', syncRemote: false);
      expect(await GameTourSeenStore.isSeen('a', 'liars_poker'), isFalse);

      await GameTourSeenStore.markSeen('a', 'liars_poker');
      expect(await GameTourSeenStore.isSeen('a', 'liars_poker'), isTrue);
      expect(await GameTourSeenStore.isSeen('b', 'liars_poker'), isFalse);
      expect(await GameTourSeenStore.isSeen('a', 'russian_roulette'), isFalse);
    });
  });
}
