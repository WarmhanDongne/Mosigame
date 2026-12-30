import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/collection/play_settlement_watcher.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_screen.dart';
import 'package:project00/platform/home/tablet/tablet_seat_signals.dart';

Map<String, dynamic> _user(String? game, int plays, int streak) => {
  'playStats': {'plays': plays, 'wins': 2, 'streak': streak},
  if (game != null) 'lastPlay': {'gameInstanceId': game, 'outcome': 'win'},
};

/// 게임을 열 때의 기록만 있고, 끝난 판의 기록은 아직 오지 않은 상태입니다.
({
  PlaySettlementWatcher watcher,
  StreamController<Map<String, dynamic>?> changes,
})
_waiting() {
  final changes = StreamController<Map<String, dynamic>?>();
  addTearDown(changes.close);
  return (
    watcher: PlaySettlementWatcher(
      uid: 'me',
      read: () async => _user('old', 4, 1),
      watch: () => changes.stream,
    ),
    changes: changes,
  );
}

void main() {
  test('게임을 여는 순간과 나온 뒤를 비교해 정산한다', () async {
    final play = await PlaySettlementWatcher(
      uid: 'me',
      read: () async => _user('old', 4, 1),
      // 처음에는 서버가 아직 기록하지 않았습니다.
      watch: () =>
          Stream.fromIterable([_user('old', 4, 1), _user('new', 6, 3)]),
    ).finish('윷놀이');
    expect(play!.settlement.outcome, LobbyGameOutcome.win);
    expect(play.settlement.before.plays, 4);
    expect(play.settlement.after.plays, 6);
    expect(play.settlement.streakBefore, 1);
    expect(play.settlement.streakAfter, 3);
  });

  test('승부가 나지 않았거나 읽지 못하면 정산하지 않는다', () async {
    Future<PlaySettlement?> settle(
      Future<Map<String, dynamic>?> Function() read,
      Stream<Map<String, dynamic>?> changes,
    ) => PlaySettlementWatcher(
      uid: 'me',
      read: read,
      watch: () => changes,
    ).finish('윷놀이');
    final same = _user('same', 4, 1);
    expect(await settle(() async => same, Stream.value(same)), isNull);
    expect(await settle(() async => same, Stream.value(null)), isNull);
    expect(
      await settle(() async => same, Stream.error(StateError('offline'))),
      isNull,
    );
    expect(
      await settle(
        () async => throw StateError('offline'),
        Stream.value(_user('new', 5, 2)),
      ),
      isNull,
    );
  });

  testWidgets('서버 기록이 늦게 와도 기다렸다가 정산한다', (tester) async {
    final (:watcher, :changes) = _waiting();
    PlaySettlement? play;
    unawaited(watcher.finish('윷놀이').then((value) => play = value));
    await tester.pump(const Duration(seconds: 20));
    expect(play, isNull);
    changes.add(_user('new', 5, 2));
    await tester.pump();
    expect(play!.settlement.after.plays, 5);
    expect(changes.hasListener, isFalse);
  });

  testWidgets('끝까지 기록이 없거나 다음 게임이 열리면 그만 기다린다', (tester) async {
    for (final canceled in [false, true]) {
      final (:watcher, :changes) = _waiting();
      var finished = false;
      PlaySettlement? play;
      unawaited(
        watcher.finish('윷놀이').then((value) {
          finished = true;
          play = value;
        }),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(finished, isFalse);
      canceled ? watcher.cancel() : await tester.pump(watcher.waitLimit);
      await tester.pump();
      expect(finished, isTrue);
      expect(play, isNull);
      expect(changes.hasListener, isFalse);
    }
  });

  test('승부 없이 나오면 지금까지의 기록만 보여 준다', () async {
    final play = await PlaySettlementWatcher(
      uid: 'me',
      read: () async => _user('old', 4, 1),
      watch: () => const Stream.empty(),
    ).unchanged('윷놀이', LobbyGameOutcome.unranked);
    expect(play!.settlement.outcome, LobbyGameOutcome.unranked);
    expect(play.settlement.before.plays, 4);
    expect(play.settlement.after.plays, 4);
  });

  testWidgets('기록을 기다리다가 도착하면 결과로 바뀌고, 안 오면 늦어진다고 알린다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final arrives in [true, false]) {
      final (:watcher, :changes) = _waiting();
      final before = await watcher.unchanged('윷놀이', LobbyGameOutcome.waiting);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(arrives),
          home: PhoneSettleScreen(
            play: before!,
            result: watcher.finish('윷놀이'),
            characterId: 'cat',
          ),
        ),
      );
      await tester.pump();
      expect(find.text('기록을 정리하고 있어요'), findsOneWidget);
      if (arrives) {
        changes.add(_user('new', 5, 2));
        await tester.pump();
      } else {
        await tester.pump(watcher.waitLimit);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(find.text(arrives ? '이겼어요!' : '기록이 조금 늦어져요'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      watcher.cancel();
      await tester.pump();
    }
  });

  testWidgets('새로 누른 사람의 캐릭터만 잠깐 손을 든다', (tester) async {
    final signals = StreamController<Map<String, int>>();
    addTearDown(signals.close);
    late Set<String> waving;
    await tester.pumpWidget(
      TabletSeatSignals(
        signals: signals.stream,
        builder: (_, value) => ValueListenableBuilder(
          valueListenable: value,
          builder: (_, uids, _) {
            waving = uids;
            return const SizedBox();
          },
        ),
      ),
    );
    signals.add({'a': 1});
    await tester.pump();
    expect(waving, isEmpty);
    signals.add({'a': 1, 'b': 2});
    await tester.pump();
    await tester.pump();
    expect(waving, {'b'});
    await tester.pump(TabletSeatSignals.wave);
    await tester.pump();
    expect(waving, isEmpty);
  });
}
