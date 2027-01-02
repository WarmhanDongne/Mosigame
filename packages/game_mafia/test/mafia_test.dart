import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/tablet/widgets/table_sign.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_mafia.dart';
import 'package:game_mafia/phone/phone_board.dart';
import 'package:game_mafia/phone/providers/game_stage.dart';
import 'package:game_mafia/shared/data/trivia.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/tablet/src/room_director.dart';
import 'package:game_mafia/tablet/tablet_board.dart';

const _now = 1000000;
const _names = ['지우', '하준', '민서', '서연', '도윤'];

Map<String, dynamic> _public(
  String phase, {
  int deadline = _now + 10000,
  Set<int> out = const {},
  Map<String, dynamic> more = const {},
}) => {
  'status': phase == 'finished' ? 'finished' : 'playing',
  'phase': phase,
  'round': 1,
  'startedAt': 1,
  'updatedAt': _now,
  'turnDeadlineAt': deadline,
  'players': {
    for (final (i, name) in _names.indexed)
      'p$i': {
        'uid': 'p$i',
        'nickname': name,
        'characterId': 'cat',
        'seatIndex': i,
        'status': out.contains(i) ? 'eliminated' : 'alive',
      },
  },
  ...more,
};

MafiaPhoneStage _stage(
  Map<String, dynamic> pub, {
  String role = 'citizen',
  String uid = 'p0',
  int now = _now,
  int? lockedUntil,
}) => resolveMafiaPhoneStage(
  view: MafiaView.fromPublic(pub),
  secret: MafiaSecret.fromPrivate({'role': role}),
  uid: uid,
  now: now,
  lockedUntil: lockedUntil,
);

void main() {
  test('게임 정보', () {
    const game = MafiaGame();
    expect(game.id, 'mafia');
    expect(game.commands.gameId, game.id);
    expect(game.supportedPlayerCounts, [5, 6, 7, 8]);
    expect(game.leaveFunctionName, 'game_mafia_leave_game');
  });

  test('밤이 시작되면 직업과 상관없이 같은 덮개로 시작한다', () {
    final pub = _public(
      'night',
      deadline: _now + MafiaTiming.night.inMilliseconds + 1500,
    );
    for (final role in MafiaRole.values) {
      expect(_stage(pub, role: role.name), MafiaPhoneStage.cover);
      expect(
        _stage(pub, role: role.name, now: _now + 1500),
        role == MafiaRole.citizen ? MafiaPhoneStage.quiz : MafiaPhoneStage.pick,
      );
    }
  });

  test('할 일을 마치면 퀴즈로 넘어가고, 탈락한 사람은 덮개를 본다', () {
    final pub = _public('night');
    expect(
      _stage(pub, role: 'police', lockedUntil: _now + 1),
      MafiaPhoneStage.pick,
    );
    expect(
      _stage(pub, role: 'police', lockedUntil: _now),
      MafiaPhoneStage.quiz,
    );
    expect(
      _stage(_public('night', out: {0}), role: 'police'),
      MafiaPhoneStage.cover,
    );
  });

  test('아무도 투표하지 않아 서버가 결과를 비워 보내도 멈추지 않는다', () {
    final pub = _public('verdict');
    final view = MafiaView.fromPublic(pub);
    expect(view.verdict!.ballots, 0);
    expect(_stage(pub, now: view.stageStartedAt), MafiaPhoneStage.count);
    expect(_stage(pub, now: view.deadlineAt), MafiaPhoneStage.nobody);
    expect(mafiaPhoneMoments(view), isNotEmpty);
  });

  test('표를 모두 공개한 뒤에 최다 득표자와 역할을 차례로 밝힌다', () {
    final pub = _public(
      'verdict',
      out: {1},
      more: {
        'verdict': {
          'tally': {'p1': 3, 'p2': 1},
          'uid': 'p1',
          'role': 'mafia',
        },
      },
    );
    final view = MafiaView.fromPublic(pub);
    final from = view.stageStartedAt;
    expect(view.verdict!.order, ['p1', 'p2', 'p1', 'p1']);
    expect(view.verdict!.countUpTo(2), {'p1': 1, 'p2': 1});
    expect(openedBallots(view, from), 0);
    expect(openedBallots(view, view.deadlineAt), 4);
    final stages = <MafiaPhoneStage>{
      for (var at = from; at < view.deadlineAt; at += 100) _stage(pub, now: at),
    };
    expect(stages.toList(), [
      MafiaPhoneStage.count,
      MafiaPhoneStage.suspect,
      MafiaPhoneStage.verdict,
    ]);
  });

  test('신분 공개는 마피아가 마지막이고 시간이 뒤로 가지 않는다', () {
    final view = MafiaView.fromPublic(
      _public(
        'finished',
        more: {
          'winningSide': 'citizen',
          'revealed': {
            'p0': 'mafia',
            'p1': 'police',
            'p2': 'doctor',
            'p3': 'citizen',
            'p4': 'citizen',
          },
        },
      ),
    );
    expect(view.revealOrder.last, 'p0');
    final times = [for (var i = 0; i <= 5; i++) view.revealAt(i)];
    expect(times, [...times]..sort());
    expect(times.toSet(), hasLength(6));
  });

  test('다시 들어온 태블릿은 탈락한 사람을 소리 없이 치워 둔다', () {
    final sounds = <String>[];
    final director = RoomDirector(corners: true, play: sounds.add, seed: 1)
      ..sync(MafiaView.fromPublic(_public('meet', out: {2})))
      ..tick(.016);
    expect(director.shown.value.out, {'p2'});
    expect(director.shown.value.banner, MafiaCopy.meeting);
    expect(director.world.people[2].gone, greaterThan(.9));
    expect(sounds, hasLength(1));
    director.dispose();
  });

  test('밤사이 탈락은 아침 연출에서 알린다', () {
    final director = RoomDirector(corners: true, play: (_) {}, seed: 1)
      ..sync(MafiaView.fromPublic(_public('night')))
      ..sync(
        MafiaView.fromPublic(
          _public(
            'dawn',
            out: {3},
            more: {
              'dawn': {'kind': 'death', 'uid': 'p3'},
            },
          ),
        ),
      )
      ..tick(.016);
    expect(director.shown.value.out, isEmpty);
    for (var i = 0; i < 80; i++) {
      director.tick(.1);
    }
    expect(director.shown.value.out, {'p3'});
    expect(director.shown.value.banner, MafiaCopy.out('서연'));
    director.dispose();
  });

  test('퀴즈의 답은 서로 다르고 네 개다', () {
    for (final (question, answers, story) in mafiaTrivia) {
      expect(answers.toSet(), hasLength(4), reason: question);
      expect(story, isNotEmpty, reason: question);
    }
  });

  testWidgets('둘러앉으면 이름표를 돌리고, TV처럼 같은 쪽에서 보면 바로 세운다', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1280, 720);
    addTearDown(tester.view.reset);
    ServerClock.debugSetOffset(0);
    Future<Iterable<TableSign>> signs({required bool sameSide}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MafiaTabletBoard(
            key: ValueKey(sameSide),
            view: MafiaView.fromPublic(
              _public('meet', deadline: ServerClock.nowMillis() + 50000),
            ),
            corners: false,
            sameSide: sameSide,
            settings: (_) => const SizedBox(),
            onRestart: () {},
            onLobby: () {},
          ),
        ),
      );
      // 방 그림을 읽은 뒤에 사람이 앉습니다.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      return tester.widgetList<TableSign>(find.byType(TableSign));
    }

    final around = await signs(sameSide: false);
    expect(around, hasLength(5));
    expect(around.any((sign) => sign.angle != 0), isTrue);
    final upright = await signs(sameSide: true);
    expect(upright, hasLength(5));
    expect(upright.every((sign) => sign.angle == 0), isTrue);
  });

  testWidgets('투표가 실패하면 다시 고를 수 있다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    ServerClock.debugSetOffset(0);
    final votes = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MafiaPhoneBoard(
          view: MafiaView.fromPublic(
            _public('vote', deadline: ServerClock.nowMillis() + 15000),
          ),
          secret: MafiaSecret.fromPrivate(const {'role': 'citizen'}),
          uid: 'p0',
          busy: false,
          onConfirmRole: () async => true,
          onTarget: (_, {required confirm}) async => true,
          onVoteNow: () async => true,
          onVote: (target) async {
            votes.add(target);
            return false;
          },
          onExit: (_, _) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('하준'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(MafiaCopy.voteFor('하준')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(votes, ['p1']);
    expect(find.text(MafiaCopy.voteFor('하준')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('내 신분 보기는 잠깐 보였다가 저절로 가려진다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    ServerClock.debugSetOffset(0);
    await tester.pumpWidget(
      MaterialApp(
        home: MafiaPhoneBoard(
          view: MafiaView.fromPublic(
            _public('meet', deadline: ServerClock.nowMillis() + 50000),
          ),
          secret: MafiaSecret.fromPrivate(const {'role': 'police'}),
          uid: 'p0',
          busy: false,
          onConfirmRole: () async => true,
          onTarget: (_, {required confirm}) async => true,
          onVoteNow: () async => true,
          onVote: (_) async => true,
          onExit: (_, _) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(MafiaCopy.team), findsNothing);
    await tester.tap(find.text(MafiaCopy.showRole));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(MafiaCopy.team), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(MafiaCopy.team), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
