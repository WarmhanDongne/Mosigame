// [game_state.dart] 는 마피아의 서버 상태를 화면이 읽기 쉬운 값으로 바꾸는 파일이다.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_kit/session/game_play_values.dart';

enum MafiaRole {
  mafia,
  police,
  doctor,
  citizen;

  static MafiaRole? read(Object? value) => values.asNameMap()['$value'];
  bool get isMafia => this == mafia;
}

enum MafiaPhase {
  /// 신분 확인
  role,
  night,

  /// 아침 소식
  dawn,
  meet,
  vote,

  /// 표와 역할 공개
  verdict,
  finished;

  static MafiaPhase read(Object? value) =>
      values.asNameMap()['$value'] ?? finished;
}

/// 단계별 시간입니다. 서버 `functions/src/mafia/game.ts`와 같습니다.
abstract final class MafiaTiming {
  static const role = Duration(seconds: 20);
  static const night = Duration(seconds: 20);
  static const meet = Duration(seconds: 60);
  static const vote = Duration(seconds: 20);
  static const players = [5, 6, 7, 8];

  // 아침: 덮개가 내려오고(cover) 날이 밝은 뒤(sunrise) 소식을 알립니다.
  static const cover = Duration(milliseconds: 1300);
  static const sunrise = Duration(milliseconds: 2600);
  static const suspense = Duration(milliseconds: 1100);
  static const dawnSafe = Duration(milliseconds: 6300);
  static const dawnDeath = Duration(milliseconds: 7600);

  // 투표 공개: 한 표씩(ballot) 연 뒤 최다 득표자를 비추고(spotlight) 역할을 밝힙니다.
  static const ballotLead = Duration(milliseconds: 500);
  static const ballot = Duration(milliseconds: 380);
  static const ballotTail = Duration(milliseconds: 700);
  static const spotlight = Duration(milliseconds: 1700);
  static const tie = Duration(milliseconds: 3800);
  static const verdict = Duration(milliseconds: 7300);

  // 끝난 뒤 한 사람씩 신분을 공개하는 간격입니다.
  static const revealLead = Duration(milliseconds: 900);
  static const revealCitizen = Duration(milliseconds: 430);
  static const revealPause = Duration(milliseconds: 1300);
  static const revealMafia = Duration(milliseconds: 900);
  static const revealTail = Duration(milliseconds: 500);
}

enum MafiaDawnKind { death, safe, split }

@immutable
class MafiaVerdict {
  const MafiaVerdict({
    required this.tally,
    required this.uid,
    required this.role,
  });

  /// 아무도 표를 받지 않은 결과입니다. 서버 저장소는 빈 값을 지우므로 앱이 채웁니다.
  static const empty = MafiaVerdict(tally: {}, uid: null, role: null);

  static MafiaVerdict? read(Object? value) {
    if (value is! Map) return null;
    final map = readMap(value);
    return MafiaVerdict(
      tally: readCounts(map['tally']),
      uid: map['uid'] as String?,
      role: MafiaRole.read(map['role']),
    );
  }

  final Map<String, int> tally;

  /// 나가는 사람입니다. 동점이거나 표가 없으면 null입니다.
  final String? uid;
  final MafiaRole? role;

  int get ballots => tally.values.fold(0, (total, count) => total + count);

  /// 한 표씩 공개하는 순서입니다. 두 기기가 같은 순서로 셉니다.
  List<String> get order {
    final uids = tally.keys.toList()..sort();
    final most = uids.fold(0, (most, uid) => math.max(most, tally[uid]!));
    return [
      for (var turn = 0; turn < most; turn++)
        for (final uid in uids)
          if (tally[uid]! > turn) uid,
    ];
  }

  /// 처음 [count]표만 센 결과입니다.
  Map<String, int> countUpTo(int count) {
    final counted = <String, int>{};
    for (final uid in order.take(count)) {
      counted[uid] = (counted[uid] ?? 0) + 1;
    }
    return counted;
  }
}

/// 모두에게 보이는 상태입니다.
@immutable
class MafiaView {
  const MafiaView({
    required this.finished,
    required this.finishReason,
    required this.phase,
    required this.round,
    required this.deadlineAt,
    required this.players,
    required this.readyUids,
    required this.votedUids,
    required this.dawn,
    required this.dawnUid,
    required this.verdict,
    required this.revealed,
    required this.mafiaWon,
    required this.winnerUids,
    required this.startedAt,
    required this.updatedAt,
  });

  factory MafiaView.fromPublic(Map<String, dynamic> pub) {
    final dawn = readMap(pub['dawn']);
    final phase = MafiaPhase.read(pub['phase']);
    return MafiaView(
      finished: pub['status'] == 'finished',
      finishReason: '${pub['finishReason'] ?? ''}',
      phase: phase,
      round: readInt(pub['round'], 1),
      deadlineAt: readInt(pub['turnDeadlineAt']),
      players: GamePlayPlayer.seated(
        GamePlayPlayer.readAll(pub['players']).values,
      ),
      readyUids: readList<String>(pub['readyUids']),
      votedUids: readList<String>(pub['votedUids']),
      dawn: MafiaDawnKind.values.asNameMap()['${dawn['kind']}'],
      dawnUid: dawn['uid'] as String?,
      verdict:
          MafiaVerdict.read(pub['verdict']) ??
          (phase == MafiaPhase.verdict ? MafiaVerdict.empty : null),
      revealed: {
        for (final entry in readMap(pub['revealed']).entries)
          entry.key: ?MafiaRole.read(entry.value),
      },
      mafiaWon: switch (pub['winningSide']) {
        'mafia' => true,
        'citizen' => false,
        _ => null,
      },
      winnerUids: readList<String>(pub['winnerUids']),
      startedAt: readInt(pub['startedAt']),
      updatedAt: readInt(pub['updatedAt']),
    );
  }

  final bool finished;
  final String finishReason;
  final MafiaPhase phase;

  /// 며칠째인지입니다. 첫 번째 밤이 1입니다.
  final int round;
  final int deadlineAt;

  /// 앉은 순서입니다.
  final List<GamePlayPlayer> players;

  /// 신분을 확인한 사람, 또는 회의에서 바로 투표하자고 한 사람입니다.
  final List<String> readyUids;
  final List<String> votedUids;
  final MafiaDawnKind? dawn;

  /// 밤사이 탈락한 사람입니다.
  final String? dawnUid;
  final MafiaVerdict? verdict;
  final Map<String, MafiaRole> revealed;

  /// 이긴 편입니다. 승부가 나지 않았으면 null입니다.
  final bool? mafiaWon;
  final List<String> winnerUids;
  final int startedAt;
  final int updatedAt;

  bool get shortHanded => finished && finishReason == 'insufficientPlayers';

  GamePlayPlayer? player(String? uid) {
    for (final player in players) {
      if (player.uid == uid) return player;
    }
    return null;
  }

  List<GamePlayPlayer> get alive => [
    for (final player in players)
      if (player.alive) player,
  ];

  /// 조작할 수 있는 단계의 마감입니다. 연출 단계는 [stageStartedAt]으로 셉니다.
  GamePlayDeadline get deadline => GamePlayDeadline(deadlineAt, switch (phase) {
    MafiaPhase.role => MafiaTiming.role,
    MafiaPhase.night => MafiaTiming.night,
    MafiaPhase.vote => MafiaTiming.vote,
    _ => MafiaTiming.meet,
  });

  /// 아침·공개·끝처럼 연출만 있는 단계가 시작된 서버 시각(ms)입니다.
  int get stageStartedAt => switch (phase) {
    MafiaPhase.dawn =>
      deadlineAt -
          (dawn == MafiaDawnKind.death
                  ? MafiaTiming.dawnDeath
                  : MafiaTiming.dawnSafe)
              .inMilliseconds,
    MafiaPhase.verdict =>
      deadlineAt -
          (verdict?.uid == null ? MafiaTiming.tie : MafiaTiming.verdict)
              .inMilliseconds -
          (verdict?.ballots ?? 0) * MafiaTiming.ballot.inMilliseconds,
    MafiaPhase.finished => updatedAt,
    _ => deadline.opensAt,
  };

  /// 끝난 뒤 신분을 공개하는 순서입니다. 시민 편부터, 마피아는 마지막입니다.
  List<String> get revealOrder => [
    for (final mafia in const [false, true])
      for (final player in players)
        if ((revealed[player.uid]?.isMafia ?? false) == mafia) player.uid,
  ];

  /// [revealOrder]의 [index]번째가 공개되는 시각(시작부터 ms)입니다.
  int revealAt(int index) {
    var at = MafiaTiming.revealLead.inMilliseconds;
    final order = revealOrder;
    var paused = false;
    for (var i = 0; i <= index && i < order.length; i++) {
      final mafia = revealed[order[i]]?.isMafia ?? false;
      if (mafia && !paused) {
        paused = true;
        at += MafiaTiming.revealPause.inMilliseconds;
      }
      if (i == index) return at;
      at += (mafia ? MafiaTiming.revealMafia : MafiaTiming.revealCitizen)
          .inMilliseconds;
    }
    return at + MafiaTiming.revealTail.inMilliseconds;
  }
}

/// 나만 보는 역할과 밤의 선택입니다.
@immutable
class MafiaSecret {
  const MafiaSecret({
    required this.role,
    required this.target,
    required this.locked,
    required this.mates,
    required this.checked,
  });

  factory MafiaSecret.fromPrivate(Map<String, dynamic> map) => MafiaSecret(
    role: MafiaRole.read(map['role']),
    target: map['target'] as String?,
    locked: map['locked'] == true,
    mates: {
      for (final entry in readMap(map['mates']).entries)
        entry.key: '${entry.value ?? ''}',
    },
    checked: {
      for (final entry in readMap(map['checked']).entries)
        entry.key: entry.value == true,
    },
  );

  /// 아직 받지 못했으면 null입니다.
  final MafiaRole? role;

  /// 오늘 밤 고른 사람입니다.
  final String? target;

  /// 더는 바꿀 수 없는지입니다.
  final bool locked;

  /// 살아 있는 동료 마피아와 그 의견(고르기 전이면 '')입니다.
  final Map<String, String> mates;

  /// 경찰이 지금까지 조사한 사람이 마피아였는지입니다.
  final Map<String, bool> checked;

  /// 동료와 의견이 모두 같은지입니다.
  bool agrees(String? target) =>
      target != null && mates.values.every((opinion) => opinion == target);
}
