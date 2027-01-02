import 'package:flutter/material.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_mafia/phone/phone_board.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/widgets/rule_summary.dart';
import 'package:game_mafia/tablet/tablet_board.dart';

import 'layout_sweep.dart';

typedef _Scene = ({
  Map<String, dynamic> pub,
  Map<String, dynamic> secret,
  int deadline,
});

Map<String, dynamic> _public(
  String phase,
  int count,
  int deadline, {
  Set<int> out = const {},
  Map<String, dynamic> more = const {},
}) => {
  'status': phase == 'finished' ? 'finished' : 'playing',
  'phase': phase,
  'round': 2,
  'startedAt': 1,
  'updatedAt': ServerClock.nowMillis() - 60000,
  'turnDeadlineAt': ServerClock.nowMillis() + deadline,
  'players': {
    for (var i = 0; i < count; i++)
      'p$i': {
        'uid': 'p$i',
        'nickname': sweepNames[i],
        'characterId': 'cat',
        'seatIndex': i,
        'status': out.contains(i) ? 'eliminated' : 'alive',
      },
  },
  ...more,
};

/// 휴대폰에 나오는 모든 장면입니다.
Map<String, _Scene> _scenes(int count) {
  final mates = count > 5 ? {'p1': 'p3'} : <String, String>{};
  final tally = {'p2': count - 2, 'p3': 1};
  _Scene scene(
    Map<String, dynamic> pub, [
    Map<String, dynamic> secret = const {'role': 'citizen'},
  ]) => (pub: pub, secret: secret, deadline: 0);
  return {
    for (final role in MafiaRole.values) ...{
      '신분 ${role.name}': scene(_public('role', count, 15000), {
        'role': role.name,
        if (role.isMafia) 'mates': mates,
      }),
      '신분 기다림 ${role.name}': scene(
        _public(
          'role',
          count,
          15000,
          more: {
            'readyUids': ['p0'],
          },
        ),
        {'role': role.name, if (role.isMafia) 'mates': mates},
      ),
      if (role != MafiaRole.citizen)
        for (final (label, more) in [
          ('고르기', <String, Object?>{}),
          ('고름', {'target': 'p3'}),
          (
            '확정',
            {
              'target': 'p3',
              'locked': true,
              'checked': {'p3': true},
            },
          ),
        ])
          '밤 ${role.name} $label': scene(
            _public('night', count, label == '확정' ? 20000 : 15000),
            {'role': role.name, if (role.isMafia) 'mates': mates, ...more},
          ),
    },
    '밤 덮개': scene(_public('night', count, 15000, out: {0})),
    '밤 시작': scene(_public('night', count, 30000)),
    '퀴즈': scene(_public('night', count, 15000)),
    for (final kind in MafiaDawnKind.values) ...{
      '아침 ${kind.name}': scene(
        _public(
          'dawn',
          count,
          kind == MafiaDawnKind.death ? 5500 : 4300,
          more: {
            'dawn': {
              'kind': kind.name,
              if (kind == MafiaDawnKind.death) 'uid': 'p2',
            },
          },
        ),
        {'role': 'doctor'},
      ),
      '신문 ${kind.name}': scene(
        _public(
          'dawn',
          count,
          1000,
          more: {
            'dawn': {
              'kind': kind.name,
              if (kind == MafiaDawnKind.death) 'uid': 'p2',
            },
          },
        ),
        {'role': 'doctor'},
      ),
    },
    '회의': scene(_public('meet', count, 50000)),
    '회의 기다림': scene(
      _public(
        'meet',
        count,
        50000,
        more: {
          'readyUids': ['p0', 'p1'],
        },
      ),
    ),
    '회의 탈락': scene(_public('meet', count, 50000, out: {0})),
    '투표': scene(_public('vote', count, 15000)),
    '투표 마침': scene(
      _public(
        'vote',
        count,
        15000,
        more: {
          'votedUids': ['p0', 'p1'],
        },
      ),
    ),
    for (final (label, left) in [
      ('표 공개', 7300 + 900),
      ('최다 득표', 5200),
      ('역할 공개', 1000),
    ])
      label: scene(
        _public(
          'verdict',
          count,
          left,
          more: {
            'verdict': {'tally': tally, 'uid': 'p2', 'role': 'citizen'},
          },
        ),
      ),
    '동점': scene(
      _public(
        'verdict',
        count,
        300,
        more: {
          'verdict': {
            'tally': {'p2': 2, 'p3': 2},
          },
        },
      ),
    ),
    '표 없음': scene(_public('verdict', count, 300)),
    for (final side in ['mafia', 'citizen'])
      '결과 $side': scene(
        _public(
          'finished',
          count,
          0,
          more: {
            'winningSide': side,
            'finishReason': 'winner',
            'winnerUids': ['p0'],
            'revealed': {
              for (var i = 0; i < count; i++)
                'p$i': i < (count > 5 ? 2 : 1)
                    ? 'mafia'
                    : i == 2
                    ? 'police'
                    : i == 3
                    ? 'doctor'
                    : 'citizen',
            },
          },
        ),
      ),
    '결과 인원 부족': scene(
      _public(
        'finished',
        count,
        0,
        more: {'finishReason': 'insufficientPlayers'},
      ),
    ),
  };
}

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '마피아 휴대폰',
    devices: sweepPhones,
    scenes: () => {
      for (final count in const [5, 8])
        for (final MapEntry(key: name, value: scene) in _scenes(count).entries)
          '$count명 $name': LayoutScene(
            () => MafiaPhoneBoard(
              view: MafiaView.fromPublic(scene.pub),
              secret: MafiaSecret.fromPrivate(scene.secret),
              uid: 'p0',
              busy: false,
              onConfirmRole: () async => true,
              onTarget: (_, {required confirm}) async => true,
              onVoteNow: () async => true,
              onVote: (_) async => true,
              onExit: (_, _) {},
            ),
          ),
      '규칙': LayoutScene(() => const MafiaPhoneRules()),
    },
  );
  sweepLayouts(
    '마피아 태블릿',
    devices: sweepTablets,
    scenes: () => {
      for (final corners in const [true, false])
        for (final MapEntry(key: name, value: scene) in _scenes(8).entries)
          if (!name.startsWith('신분 ') || name == '신분 citizen')
            if (!name.startsWith('밤 ') || name == '밤 시작')
              '${corners ? '모서리' : '면'} $name': LayoutScene(
                () => MafiaTabletBoard(
                  view: MafiaView.fromPublic(scene.pub),
                  corners: corners,
                  settings: (_) => const SizedBox(),
                  onRestart: () {},
                  onLobby: () {},
                ),
                settle: const [100, 300, 600, 900, 900, 900],
              ),
      // TV에서는 이름표를 모두 바로 세웁니다.
      for (final count in const [5, 8])
        for (final corners in const [true, false])
          for (final MapEntry(key: name, value: scene) in _scenes(
            count,
          ).entries)
            if (const {'회의', '투표', '표 공개', '결과 mafia'}.contains(name))
              'TV $count명 ${corners ? '모서리' : '면'} $name': LayoutScene(
                () => MafiaTabletBoard(
                  view: MafiaView.fromPublic(scene.pub),
                  corners: corners,
                  sameSide: true,
                  settings: (_) => const SizedBox(),
                  onRestart: () {},
                  onLobby: () {},
                ),
                settle: const [100, 300, 600, 900, 900, 900],
              ),
      '규칙': LayoutScene(() => const MafiaTabletRules()),
    },
  );
}
