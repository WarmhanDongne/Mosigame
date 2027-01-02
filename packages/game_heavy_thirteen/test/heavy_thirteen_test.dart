import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_heavy_thirteen.dart';
import 'package:game_heavy_thirteen/game_sounds.dart';
import 'package:game_heavy_thirteen/phone/phone_board.dart';
import 'package:game_heavy_thirteen/phone/providers/game_stage.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_kit/core/time/server_clock.dart';

const _now = 1000000;

Map<String, dynamic> _public({
  String phase = 'picking',
  int round = 2,
  int? deadline,
  Map<String, dynamic> more = const {},
}) => {
  'status': 'playing',
  'phase': phase,
  'round': round,
  'startedAt': 1,
  'turnDeadlineAt': deadline ?? _now + 10000,
  'players': {
    for (final (i, name) in const ['지우', '하준', '민서', '서연'].indexed)
      'p$i': {
        'uid': 'p$i',
        'nickname': name,
        'characterId': 'cat',
        'seatIndex': i,
        'status': 'alive',
      },
  },
  // 서버 저장소는 빈 배열을 지우므로 고래만 있는 상태로 옵니다.
  'loads': {
    'whale': [5, 6],
  },
  ...more,
};

HeavyPhoneStage _stage(
  Map<String, dynamic> pub, {
  bool picked = false,
  String uid = 'p0',
  int now = _now,
}) => resolveHeavyPhoneStage(
  view: HeavyView.fromPublic(pub),
  uid: uid,
  picked: picked,
  now: now,
);

void main() {
  testWidgets('배경음악과 무대 소리 파일이 모두 앱에 들어 있다', (tester) async {
    for (final sound in [HeavySounds.background, ...HeavySounds.tablet]) {
      // 패키지 안에서 돌리는 테스트는 앞의 패키지 이름 없이 읽습니다.
      final file = sound.replaceFirst('packages/game_heavy_thirteen/', '');
      final data = await tester.runAsync(() => rootBundle.load(file));
      expect(data?.lengthInBytes, greaterThan(0), reason: sound);
    }
  });

  test('게임 정보', () {
    const game = HeavyThirteenGame();
    expect(game.id, 'heavy_thirteen');
    expect(game.commands.gameId, game.id);
    expect(game.supportedPlayerCounts, [4, 5, 6, 7]);
    expect(game.leaveFunctionName, 'game_heavy_thirteen_leave_game');
  });

  test('비어 있는 짐꾼과 손패를 채워 읽는다', () {
    final view = HeavyView.fromPublic(_public());
    expect(view.sumOf(Porter.whale), 11);
    expect(view.sumOf(Porter.crab), 0);
    expect(view.penaltyOf('p3'), 0);
    expect(HeavyHand.fromPrivate(const {}).pick, isNull);
  });

  test('첫 라운드는 시작 연출이 끝난 뒤에 고른다', () {
    final late = _now + HeavyRules.pick.inMilliseconds + 500;
    expect(_stage(_public(round: 1, deadline: late)), HeavyPhoneStage.intro);
    expect(_stage(_public()), HeavyPhoneStage.pick);
    expect(_stage(_public(), picked: true), HeavyPhoneStage.picked);
  });

  test('내 차례에만 싣기 화면이 열린다', () {
    final pub = _public(
      phase: 'placing',
      more: {
        'turnUid': 'p0',
        'order': ['p0', 'p1'],
        'picks': {
          'p0': {'stone': 3, 'chip': 'rainbow'},
          'p1': {'stone': 2, 'chip': 'red'},
        },
      },
    );
    expect(_stage(pub), HeavyPhoneStage.place);
    expect(_stage(pub, uid: 'p1'), HeavyPhoneStage.turn);
  });

  test('태블릿에서 가라앉는 연출이 끝나기 전에는 다음 장면으로 가지 않는다', () {
    final pub = _public(
      more: {
        'lastPlacement': {
          'uid': 'p1',
          'porter': 'whale',
          'stone': 4,
          'sum': 15,
          'sank': true,
          'penalty': 2,
          'createdAt': _now,
        },
      },
    );
    final placement = HeavyView.fromPublic(pub).lastPlacement!;
    expect(_stage(pub), HeavyPhoneStage.placed);
    expect(_stage(pub, now: placement.landedAt), HeavyPhoneStage.sunk);
    expect(
      _stage({
        ...pub,
        'turnDeadlineAt': placement.settledAt + 9000,
      }, now: placement.settledAt),
      HeavyPhoneStage.pick,
    );
  });

  testWidgets('낸 뒤에는 바로 골랐다고 보여 주고, 실패하면 되돌린다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    ServerClock.debugSetOffset(0);
    final sent = <HeavyPick>[];
    final reply = Completer<bool>();
    final view = HeavyView.fromPublic(
      _public(deadline: ServerClock.nowMillis() + 20000),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HeavyPhoneBoard(
          view: view,
          hand: HeavyHand.fromPrivate(const {
            'stones': [0, 1, 2, 3, 4, 5, 6],
            'chips': {'red': 2, 'green': 2, 'blue': 2, 'rainbow': 1},
          }),
          uid: 'p0',
          busy: false,
          onPick: (pick) {
            sent.add(pick);
            return reply.future;
          },
          onPlace: (_) async => true,
          onPass: () async => true,
          onExit: (_, _) {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.bySemanticsLabel('3'));
    await tester.tap(find.bySemanticsLabel(RegExp('^빨강')));
    await tester.pump(const Duration(milliseconds: 300));
    final submit = HeavyCopy.submit(const HeavyPick(3, HeavyChip.red));
    await tester.tap(find.bySemanticsLabel(submit));
    await tester.pump();
    expect(sent, hasLength(1));
    // 응답이 오기 전에는 골랐다고 보여 주고, 실패하면 고르던 화면으로 돌아옵니다.
    expect(find.text(HeavyCopy.picked), findsOneWidget);
    reply.complete(false);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.bySemanticsLabel(submit), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
