import 'package:flutter/foundation.dart';

Map<String, dynamic> _map(Object? value) => value is Map
    ? value.map((key, value) => MapEntry('$key', value))
    : <String, dynamic>{};
int _int(Object? value, [int fallback = 0]) =>
    value is num ? value.toInt() : fallback;

enum RouletteAction { spin, shield, none }

RouletteAction? actionFromWire(Object? value) => switch (value) {
  'spin' => RouletteAction.spin,
  'shield' => RouletteAction.shield,
  'none' => RouletteAction.none,
  _ => null,
};

@immutable
class RoulettePlayerView {
  const RoulettePlayerView({
    required this.uid,
    required this.nickname,
    required this.characterId,
    required this.seatIndex,
    required this.alive,
    required this.shieldLocked,
    required this.rank,
  });

  final String uid;
  final String nickname;
  final String characterId;
  final int seatIndex;
  final bool alive;
  final bool shieldLocked;
  final int? rank;
}

@immutable
class RussianRouletteView {
  const RussianRouletteView({
    required this.loaded,
    required this.status,
    required this.phase,
    required this.round,
    required this.targetUid,
    required this.deadlineAt,
    required this.choiceCount,
    this.choiceUids = const {},
    required this.spinCount,
    required this.players,
    required this.actions,
    required this.winnerUid,
    required this.shotBlocked,
    required this.eliminatedUid,
    required this.paused,
    this.phaseStartedAt = 0,
    this.startedAt = 0,
  });

  factory RussianRouletteView.fromPublic(Map<String, dynamic> pub) {
    final players = <String, RoulettePlayerView>{};
    _map(pub['players']).forEach((uid, raw) {
      final player = _map(raw);
      players[uid] = RoulettePlayerView(
        uid: uid,
        nickname: '${player['nickname'] ?? ''}',
        characterId: '${player['characterId'] ?? ''}',
        seatIndex: _int(player['seatIndex']),
        alive: player['status'] != 'eliminated',
        shieldLocked: player['shieldLocked'] == true,
        rank: player['rank'] is num ? (player['rank'] as num).toInt() : null,
      );
    });
    return RussianRouletteView(
      loaded: pub.isNotEmpty,
      status: '${pub['status'] ?? ''}',
      phase: '${pub['phase'] ?? ''}',
      round: _int(pub['round'], 1),
      targetUid: pub['targetUid'] as String?,
      deadlineAt: _int(pub['turnDeadlineAt']),
      choiceCount: _int(pub['choiceCount']),
      choiceUids: {
        if (pub['choiceUids'] case final List<Object?> uids)
          for (final uid in uids) '$uid',
      },
      spinCount: _int(pub['spinCount']),
      players: players,
      actions: _map(pub['revealedActions']).map(
        (uid, value) =>
            MapEntry(uid, actionFromWire(value) ?? RouletteAction.none),
      ),
      winnerUid: pub['winnerUid'] as String?,
      shotBlocked: pub['shotBlocked'] as bool?,
      eliminatedUid: pub['eliminatedUid'] as String?,
      paused: _map(pub['recovery'])['paused'] == true,
      phaseStartedAt: _int(pub['phaseStartedAt']),
      startedAt: _int(pub['startedAt']),
    );
  }

  final bool loaded;
  final String status;
  final String phase;
  final int round;
  final String? targetUid;
  final int deadlineAt;
  final int choiceCount;

  /// 이번 턴에 다 고른 사람입니다. 이전 서버는 보내지 않아 비어 있습니다.
  final Set<String> choiceUids;
  final int spinCount;
  final Map<String, RoulettePlayerView> players;
  final Map<String, RouletteAction> actions;
  final String? winnerUid;
  final bool? shotBlocked;
  final String? eliminatedUid;
  final bool paused;

  /// 지금 단계가 시작된 서버 시각(ms)입니다. 이전 서버는 보내지 않아 0입니다.
  final int phaseStartedAt;

  /// 게임이 시작된 서버 시각(ms)입니다. 다시 시작한 게임을 이전 게임과 구분합니다.
  final int startedAt;

  /// 게임을 끝낸 마지막 한 발을 발포 결과 단계처럼 다시 보여 줄 때 씁니다.
  RussianRouletteView asLastShot() => RussianRouletteView(
    loaded: loaded,
    status: 'playing',
    phase: 'outcome',
    round: round,
    targetUid: targetUid,
    deadlineAt: deadlineAt,
    choiceCount: choiceCount,
    choiceUids: choiceUids,
    spinCount: spinCount,
    players: players,
    actions: actions,
    winnerUid: winnerUid,
    shotBlocked: shotBlocked,
    eliminatedUid: eliminatedUid,
    paused: paused,
    phaseStartedAt: phaseStartedAt,
    startedAt: startedAt,
  );

  bool get finished => status == 'finished';
  List<RoulettePlayerView> get orderedPlayers =>
      players.values.toList()
        ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
  int get aliveCount => players.values.where((player) => player.alive).length;
}
