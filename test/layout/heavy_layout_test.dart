import 'package:flutter/widgets.dart';
import 'package:game_heavy_thirteen/phone/phone_board.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/widgets/rule_summary.dart';
import 'package:game_heavy_thirteen/tablet/tablet_board.dart';
import 'package:game_kit/core/time/server_clock.dart';

import 'layout_sweep.dart';

Map<String, Map<String, dynamic>> _scenes(int count) {
  final now = ServerClock.nowMillis();
  Map<String, dynamic> pub(Map<String, dynamic> more) => {
    'status': 'playing',
    'phase': 'picking',
    'round': 4,
    'startedAt': 1,
    'turnDeadlineAt': now + 15000,
    'loads': {
      'crab': [6, 5],
      'turtle': [1, 2, 3, 4],
      'whale': <int>[],
    },
    'penalties': {for (var i = 0; i < count; i++) 'p$i': 11 + i},
    'players': {
      for (var i = 0; i < count; i++)
        'p$i': {
          'uid': 'p$i',
          'nickname': sweepNames[i],
          'characterId': 'cat',
          'seatIndex': i,
          'status': 'alive',
        },
    },
    ...more,
  };
  final order = [for (var i = 0; i < count; i++) 'p$i'];
  Map<String, dynamic> placing(Map<String, dynamic> more) => pub({
    'phase': 'placing',
    'order': order,
    'picks': {
      for (final uid in order) uid: {'stone': 6, 'chip': 'rainbow'},
    },
    'turnUid': 'p0',
    'canPass': true,
    ...more,
  });
  Map<String, dynamic> placed({required String uid, required bool sank}) =>
      placing({
        'turnUid': 'p2',
        'placedUids': [uid],
        'lastPlacement': {
          'uid': uid,
          'porter': 'turtle',
          'stone': 6,
          'sank': sank,
          'penalty': sank ? 16 : 0,
          'createdAt': now - (sank ? 2500 : 200),
        },
      });
  return {
    '시작': pub({'round': 1, 'turnDeadlineAt': now + 60000}),
    '고르기': pub({}),
    '고름': pub({
      'pickedUids': ['p0', 'p1'],
    }),
    '공개': placing({'turnDeadlineAt': now + 60000}),
    '내 차례': placing({}),
    '내 차례 마지막': placing({
      'canPass': false,
      'passedUids': ['p0'],
    }),
    '다른 차례': placing({'turnUid': 'p1'}),
    '놓음': placed(uid: 'p1', sank: false),
    '내가 가라앉힘': placed(uid: 'p0', sank: true),
    '남이 가라앉힘': placed(uid: 'p1', sank: true),
    for (final first in const ['p0', 'p1'])
      '결과 $first': pub({
        'status': 'finished',
        'phase': 'finished',
        'finishReason': 'winner',
        'turnDeadlineAt': null,
        'ranking': [first, ...order.where((uid) => uid != first)],
        'winnerUid': first,
      }),
    '결과 그만': pub({
      'status': 'finished',
      'phase': 'finished',
      'finishReason': 'manual',
    }),
  };
}

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '무거운13 휴대폰',
    devices: sweepPhones,
    scenes: () => {
      for (final count in const [4, 7])
        for (final MapEntry(key: name, value: pub) in _scenes(count).entries)
          '$count명 $name': LayoutScene(
            () => HeavyPhoneBoard(
              view: HeavyView.fromPublic(pub),
              hand: HeavyHand.fromPrivate({
                'stones': [0, 1, 2, 3, 4, 5, 6],
                'chips': {'red': 2, 'green': 2, 'blue': 2, 'rainbow': 1},
                if (name == '고름') 'pick': {'stone': 6, 'chip': 'red'},
              }),
              uid: 'p0',
              busy: false,
              onPick: (_) async => true,
              onPlace: (_) async => true,
              onPass: () async => true,
              onExit: (_, _) {},
            ),
          ),
      '규칙': LayoutScene(() => const HeavyPhoneRules()),
    },
  );
  sweepLayouts(
    '무거운13 태블릿',
    devices: sweepTablets,
    scenes: () => {
      for (final corners in const [true, false])
        for (final MapEntry(key: name, value: pub) in _scenes(7).entries)
          '${corners ? '모서리' : '면'} $name': LayoutScene(
            () => HeavyTabletBoard(
              view: HeavyView.fromPublic(pub),
              corners: corners,
              settings: (_) => const SizedBox(),
              onRestart: () {},
              onLobby: () {},
            ),
            settle: const [100, 300, 600, 900, 900, 900],
          ),
      '규칙': LayoutScene(() => const HeavyTabletRules()),
    },
  );
}
