import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/phone/widgets/game_action_tour.dart';
import 'package:game_kit/tutorial/tutorial_progress_remote.dart';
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

    group('서버 기록', () {
      late _Remote remote;
      setUp(() {
        remote = _Remote();
        TutorialSeenStore.remote = remote;
        addTearDown(
          () =>
              TutorialSeenStore.remote = const FirebaseTutorialProgressRemote(),
        );
      });

      test('새 위치에 기록이 있으면 옛 위치를 읽지 않는다', () async {
        remote.stored['a/eleven'] = 2;
        expect(await TutorialSeenStore.isSeen('a', 'eleven'), isTrue);
        expect(remote.legacyReads, 0);
        expect(remote.writes, isEmpty);
        // 다음부터는 오프라인에서도 압니다.
        remote.offline = true;
        expect(
          await TutorialSeenStore.isSeen('a', 'eleven', version: 2),
          isTrue,
        );
      });

      test('예전 앱의 기록은 한 번 옮기고 다시 옮기지 않는다', () async {
        remote.legacy['a/yut'] = 3;
        expect(await TutorialSeenStore.isSeen('a', 'yut'), isTrue);
        await pumpEventQueue();
        expect(remote.writes, ['a/yut v3 migration']);
        expect(await TutorialSeenStore.isSeen('a', 'yut'), isTrue);
        await pumpEventQueue();
        expect(remote.writes, hasLength(1));
      });

      test('새 위치를 읽지 못해도 옛 기록으로 판단한다', () async {
        remote
          ..storedFails = true
          ..legacy['a/yut'] = 1;
        expect(await TutorialSeenStore.isSeen('a', 'yut'), isTrue);
      });

      test('기록이 어디에도 없으면 보여 주고, 완료하면 새 위치에만 쓴다', () async {
        expect(await TutorialSeenStore.isSeen('a', 'mafia'), isFalse);
        await TutorialSeenStore.markSeen('a', 'mafia', source: 'detail');
        await pumpEventQueue();
        expect(remote.writes, ['a/mafia v1 detail']);
        expect(remote.legacy, isEmpty);
      });

      test('연결이 없으면 기기 기록으로 판단하고 복구되면 올린다', () async {
        remote.offline = true;
        await TutorialSeenStore.markSeen('a', 'holdem');
        await pumpEventQueue();
        expect(await TutorialSeenStore.isSeen('a', 'holdem'), isTrue);
        expect(await TutorialSeenStore.isSeen('a', 'final_call'), isFalse);
        remote.offline = false;
        expect(await TutorialSeenStore.isSeen('a', 'holdem'), isTrue);
        await pumpEventQueue();
        expect(remote.stored['a/holdem'], 1);
      });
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

class _Remote implements TutorialProgressRemote {
  final stored = <String, int>{};
  final legacy = <String, int>{};
  final writes = <String>[];
  var legacyReads = 0;
  var offline = false;
  var storedFails = false;

  @override
  Future<int> readVersion(String uid, String progressId) async {
    if (offline || storedFails) throw StateError('unavailable');
    return stored['$uid/$progressId'] ?? 0;
  }

  @override
  Future<int> readLegacyVersion(String uid, String progressId) async {
    legacyReads++;
    if (offline) throw StateError('unavailable');
    return legacy['$uid/$progressId'] ?? 0;
  }

  @override
  Future<void> writeVersion(
    String uid,
    String progressId, {
    required int version,
    required String source,
  }) async {
    if (offline) throw StateError('unavailable');
    writes.add('$uid/$progressId v$version $source');
    stored['$uid/$progressId'] = version;
  }
}
