import 'dart:async';
import 'dart:math' as math;

import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';
import 'package:project00/preview/support/game_play_preview.dart';

/// 마피아 규칙을 기기 안에서 흉내 냅니다(`functions/src/mafia/game.ts`와 같은 규칙).
class MafiaPreviewServer extends GamePlayPreviewServer {
  MafiaPreviewServer({required this.players, this.myRole = MafiaRole.citizen}) {
    restart();
  }

  final int players;

  /// 미리보기 휴대폰(p0)의 역할입니다.
  final MafiaRole myRole;
  final _random = math.Random(7);
  final _roles = <String, MafiaRole>{};
  final _private = <String, Map<String, dynamic>>{};
  final _votes = <String, String>{};
  late Map<String, dynamic> _pub;

  @override
  Map<String, dynamic> get publicState => _pub;
  @override
  Map<String, dynamic> privateFor(String uid) => {...?_private[uid]};
  MafiaView get view => MafiaView.fromPublic(_pub);
  static int get _now => GamePlayPreviewServer.now;

  List<String> _alive([MafiaRole? role]) => [
    for (final player in view.alive)
      if (role == null || _roles[player.uid] == role) player.uid,
  ];

  @override
  void restart() {
    final rest = [
      for (var i = 0; i < (players > 5 ? 2 : 1); i++) MafiaRole.mafia,
      MafiaRole.police,
      MafiaRole.doctor,
    ];
    while (rest.length < players) {
      rest.add(MafiaRole.citizen);
    }
    rest
      ..remove(myRole)
      ..shuffle(_random);
    _roles
      ..clear()
      ..addAll({
        'p0': myRole,
        for (final (i, role) in rest.indexed) 'p${i + 1}': role,
      });
    _pub = {
      'gameType': MafiaCommands.id,
      'status': 'playing',
      'phase': 'role',
      'round': 1,
      'players': GamePlayPreviewServer.seats(players),
      'startedAt': _now,
      'updatedAt': _now,
      'turnDeadlineAt': _now + MafiaTiming.role.inMilliseconds,
    };
    _private
      ..clear()
      ..addAll({
        for (final entry in _roles.entries)
          entry.key: {'role': entry.value.name},
      });
    _syncMates();
    notifyListeners();
  }

  void _set(Map<String, dynamic> change) {
    _pub = {..._pub, ...change, 'updatedAt': _now};
    notifyListeners();
  }

  void _open(MafiaPhase phase, Duration time, [Map<String, dynamic>? more]) =>
      _set({
        'phase': phase.name,
        'turnDeadlineAt': _now + time.inMilliseconds,
        ...?more,
      });

  void _syncMates() {
    final gang = _alive(MafiaRole.mafia);
    for (final uid in gang) {
      _private[uid] = {
        ..._private[uid]!,
        'mates': {
          for (final mate in gang)
            if (mate != uid) mate: _private[mate]?['target'] ?? '',
        },
      };
    }
  }

  void _kill(String uid) {
    final seats = Map<String, dynamic>.from(_pub['players'] as Map);
    seats[uid] = {...seats[uid] as Map, 'status': 'eliminated'};
    _pub = {..._pub, 'players': seats};
  }

  @override
  bool handle(String uid, String command, Map<String, Object?> data) {
    final view = this.view;
    switch (command) {
      case MafiaCommands.confirmRole:
        final ready = {...view.readyUids, uid}.toList();
        _set({'readyUids': ready});
        if (ready.length == players) night();
      case MafiaCommands.chooseTarget:
        return _choose(uid, '${data['target']}', data['confirm'] == true);
      case MafiaCommands.requestVote:
        final ready = {...view.readyUids, uid}.toList();
        ready.length * 2 > view.alive.length
            ? vote()
            : _set({'readyUids': ready});
      case MafiaCommands.castVote:
        if (view.votedUids.contains(uid)) return false;
        if (data['target'] case final String target) _votes[uid] = target;
        final voted = [...view.votedUids, uid];
        _set({'votedUids': voted});
        if (voted.length == view.alive.length) _count();
      case 'game_mafia_advance_phase':
        advance();
      case _:
        _set({
          'status': 'finished',
          'phase': 'finished',
          'finishReason': 'manual',
        });
    }
    return true;
  }

  bool _choose(String uid, String target, bool confirm) {
    if (_private[uid]?['locked'] == true) return false;
    _private[uid] = {..._private[uid]!, 'target': target};
    final gang = _alive(MafiaRole.mafia);
    if (_roles[uid] == MafiaRole.mafia) {
      if (confirm) {
        if (gang.any((mate) => _private[mate]!['target'] != target)) {
          return false;
        }
        for (final mate in gang) {
          _private[mate] = {..._private[mate]!, 'locked': true};
        }
      }
      _syncMates();
    } else if (confirm) {
      _private[uid] = {
        ..._private[uid]!,
        'locked': true,
        if (_roles[uid] == MafiaRole.police)
          'checked': {
            ...?_private[uid]!['checked'] as Map?,
            target: _roles[target] == MafiaRole.mafia,
          },
      };
    }
    notifyListeners();
    return true;
  }

  void night() {
    for (final uid in _private.keys.toList()) {
      _private[uid] = {..._private[uid]!}
        ..remove('target')
        ..remove('locked');
    }
    _votes.clear();
    _syncMates();
    _open(MafiaPhase.night, MafiaTiming.night + const Duration(seconds: 2), {
      'readyUids': <String>[],
      'votedUids': <String>[],
      'verdict': null,
    });
  }

  /// 아침 소식입니다. [kill]을 비우면 고른 대로 정합니다.
  void dawn({MafiaDawnKind? kind}) {
    final picks = {
      for (final uid in _alive(MafiaRole.mafia)) _private[uid]?['target'],
    };
    var target = picks.length == 1 ? picks.first as String? : null;
    final saved = _alive(
      MafiaRole.doctor,
    ).any((uid) => target != null && _private[uid]?['target'] == target);
    if (kind == MafiaDawnKind.death) target ??= _alive(MafiaRole.citizen).last;
    final result =
        kind ??
        (target == null
            ? MafiaDawnKind.split
            : saved
            ? MafiaDawnKind.safe
            : MafiaDawnKind.death);
    final dead = result == MafiaDawnKind.death;
    if (dead) _kill(target!);
    _open(
      MafiaPhase.dawn,
      dead ? MafiaTiming.dawnDeath : MafiaTiming.dawnSafe,
      {
        'dawn': {'kind': result.name, 'uid': dead ? target : null},
      },
    );
  }

  void vote() {
    _votes.clear();
    _open(MafiaPhase.vote, MafiaTiming.vote, {
      'readyUids': <String>[],
      'votedUids': <String>[],
    });
  }

  void _count() {
    final tally = <String, int>{};
    for (final target in _votes.values) {
      tally[target] = (tally[target] ?? 0) + 1;
    }
    final most = tally.values.fold(0, math.max);
    final top = [
      for (final entry in tally.entries)
        if (entry.value == most) entry.key,
    ];
    final uid = top.length == 1 ? top.first : null;
    if (uid != null) _kill(uid);
    _open(
      MafiaPhase.verdict,
      MafiaTiming.ballot * _votes.length +
          (uid == null ? MafiaTiming.tie : MafiaTiming.verdict),
      {
        'verdict': {'tally': tally, 'uid': uid, 'role': _roles[uid]?.name},
      },
    );
  }

  void advance() {
    switch (view.phase) {
      case MafiaPhase.role:
        night();
      case MafiaPhase.night:
        dawn();
      case MafiaPhase.meet:
        vote();
      case MafiaPhase.vote:
        _count();
      case MafiaPhase.dawn || MafiaPhase.verdict:
        final mafia = _alive(MafiaRole.mafia).length;
        if (mafia == 0 || mafia * 2 >= _alive().length) {
          finish(mafiaWon: mafia > 0);
        } else if (view.phase == MafiaPhase.dawn) {
          _open(MafiaPhase.meet, MafiaTiming.meet);
        } else {
          _pub = {..._pub, 'round': view.round + 1};
          night();
        }
      case MafiaPhase.finished:
        break;
    }
  }

  void finish({required bool mafiaWon}) => _set({
    'status': 'finished',
    'phase': 'finished',
    'finishReason': 'winner',
    'winningSide': mafiaWon ? 'mafia' : 'citizen',
    'revealed': {
      for (final entry in _roles.entries) entry.key: entry.value.name,
    },
    'winnerUids': [
      for (final entry in _roles.entries)
        if (entry.value.isMafia == mafiaWon) entry.key,
    ],
    'turnDeadlineAt': null,
  });

  /// [me]가 아닌 사람 가운데 한 명을 대신 움직입니다.
  void auto(String me) {
    final view = this.view;
    if (!view.deadline.isOpen(_now)) return;
    final others = [
      for (final uid in _alive())
        if (uid != me) uid,
    ];
    switch (view.phase) {
      case MafiaPhase.role:
        final wait = others.where((uid) => !view.readyUids.contains(uid));
        if (wait.isNotEmpty) handle(wait.first, MafiaCommands.confirmRole, {});
      case MafiaPhase.night:
        final mine = _roles[me] == MafiaRole.mafia
            ? _private[me]!['target']
            : null;
        for (final uid in others) {
          final role = _roles[uid]!, entry = _private[uid]!;
          if (role == MafiaRole.citizen || entry['locked'] == true) continue;
          if (role.isMafia && mine != null && entry['target'] != mine) {
            _choose(uid, '$mine', false);
            return;
          }
          if (entry['target'] != null) continue;
          final gangPick = _alive(
            MafiaRole.mafia,
          ).map((mate) => _private[mate]!['target']).nonNulls.firstOrNull;
          final pool = [
            for (final other in _alive())
              if (other != uid && (!role.isMafia || !_roles[other]!.isMafia))
                other,
          ];
          _choose(
            uid,
            role.isMafia && gangPick != null
                ? '$gangPick'
                : pool[_random.nextInt(pool.length)],
            !role.isMafia,
          );
          return;
        }
      case MafiaPhase.vote:
        final wait = others.where((uid) => !view.votedUids.contains(uid));
        if (wait.isEmpty) return;
        final uid = wait.first;
        final pool = [
          for (final other in _alive())
            if (other != uid) other,
        ];
        // 표가 한 사람에게 조금 몰리게 합니다.
        final target = _random.nextBool()
            ? pool.last
            : pool[_random.nextInt(pool.length)];
        unawaited(
          Future.microtask(
            () => handle(uid, MafiaCommands.castVote, {'target': target}),
          ),
        );
      case _:
        break;
    }
  }
}
