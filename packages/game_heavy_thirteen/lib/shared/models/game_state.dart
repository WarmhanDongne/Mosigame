// [game_state.dart] 는 무거운 13의 서버 상태를 화면이 읽기 쉬운 값으로 바꾸는 파일이다.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_kit/session/game_play_values.dart';

/// 짐꾼 셋입니다. 순서는 왼쪽부터 게·거북·고래이고, 칩 색도 같은 순서입니다.
enum Porter { crab, turtle, whale }

enum HeavyChip {
  red(Porter.crab),
  green(Porter.turtle),
  blue(Porter.whale),

  /// 가장 먼저, 아무 짐꾼에게나 놓습니다.
  rainbow(null);

  const HeavyChip(this.porter);
  final Porter? porter;

  static HeavyChip? read(Object? value) => values.asNameMap()['$value'];
}

/// 규칙 숫자와 시간입니다. 서버 `functions/src/heavy-thirteen/game.ts`와 같습니다.
abstract final class HeavyRules {
  static const limit = 13;
  static const rounds = 14;
  static const pick = Duration(seconds: 40);
  static const turn = Duration(seconds: 20);
  static const players = [4, 5, 6, 7];

  /// 태블릿 연출 길이입니다. 휴대폰은 그동안 다음 화면을 미루고 태블릿을 보게 합니다.
  static const reveal = Duration(milliseconds: 2900);
  static const landing = Duration(milliseconds: 1100);
  static const place = Duration(milliseconds: 1500);
  static Duration sink(int stones) =>
      Duration(milliseconds: 5900 + stones * 240);
}

@immutable
class HeavyPick {
  const HeavyPick(this.stone, this.chip);
  final int stone;
  final HeavyChip chip;

  static HeavyPick? read(Object? value) {
    final map = readMap(value), chip = HeavyChip.read(map['chip']);
    return chip == null ? null : HeavyPick(readInt(map['stone']), chip);
  }

  @override
  bool operator ==(Object other) =>
      other is HeavyPick && stone == other.stone && chip == other.chip;
  @override
  int get hashCode => Object.hash(stone, chip);
}

/// 방금 놓은 돌입니다.
@immutable
class HeavyPlacement {
  const HeavyPlacement({
    required this.uid,
    required this.porter,
    required this.stone,
    required this.sum,
    required this.sank,
    required this.penalty,
    required this.createdAt,
  });

  static HeavyPlacement? read(Object? value) {
    final map = readMap(value);
    final porter = Porter.values.asNameMap()['${map['porter']}'];
    if (porter == null) return null;
    return HeavyPlacement(
      uid: '${map['uid']}',
      porter: porter,
      stone: readInt(map['stone']),
      sum: readInt(map['sum']),
      sank: map['sank'] == true,
      penalty: readInt(map['penalty']),
      createdAt: readInt(map['createdAt']),
    );
  }

  final String uid;
  final Porter porter;
  final int stone;
  final int sum;
  final bool sank;
  final int penalty;
  final int createdAt;

  /// 돌이 짐꾼 등에 닿는 시각(서버 기준 ms)입니다. 그 전에는 결과를 알리지 않습니다.
  int get landedAt => createdAt + HeavyRules.landing.inMilliseconds;

  /// 태블릿이 이 돌을 다 보여 주는 시각(서버 기준 ms)입니다.
  int get settledAt =>
      createdAt +
      (sank ? HeavyRules.sink(penalty) : HeavyRules.place).inMilliseconds;
}

/// 모두에게 보이는 상태입니다.
@immutable
class HeavyView {
  const HeavyView({
    required this.status,
    required this.finishReason,
    required this.phase,
    required this.round,
    required this.turnUid,
    required this.deadlineAt,
    required this.canPass,
    required this.players,
    required this.loads,
    required this.penalties,
    required this.pickedUids,
    required this.picks,
    required this.order,
    required this.placedUids,
    required this.passedUids,
    required this.lastPlacement,
    required this.passUid,
    required this.passedAt,
    required this.ranking,
    required this.winnerUid,
    required this.startedAt,
  });

  factory HeavyView.fromPublic(Map<String, dynamic> pub) {
    final loads = readMap(pub['loads']), pass = readMap(pub['lastPass']);
    return HeavyView(
      status: '${pub['status'] ?? ''}',
      finishReason: '${pub['finishReason'] ?? ''}',
      phase: '${pub['phase'] ?? ''}',
      round: readInt(pub['round'], 1),
      turnUid: pub['turnUid'] as String?,
      deadlineAt: readInt(pub['turnDeadlineAt']),
      canPass: pub['canPass'] == true,
      players: GamePlayPlayer.seated(
        GamePlayPlayer.readAll(pub['players']).values,
      ),
      loads: [
        for (final porter in Porter.values)
          [
            for (final stone in readList<num>(loads[porter.name]))
              stone.toInt(),
          ],
      ],
      penalties: readCounts(pub['penalties']),
      pickedUids: readList<String>(pub['pickedUids']),
      picks: {
        for (final entry in readMap(pub['picks']).entries)
          entry.key: ?HeavyPick.read(entry.value),
      },
      order: readList<String>(pub['order']),
      placedUids: readList<String>(pub['placedUids']),
      passedUids: readList<String>(pub['passedUids']),
      lastPlacement: HeavyPlacement.read(pub['lastPlacement']),
      passUid: pass['uid'] as String?,
      passedAt: readInt(pass['createdAt']),
      ranking: readList<String>(pub['ranking']),
      winnerUid: pub['winnerUid'] as String?,
      startedAt: readInt(pub['startedAt']),
    );
  }

  final String status;
  final String finishReason;
  final String phase;
  final int round;
  final String? turnUid;
  final int deadlineAt;
  final bool canPass;

  /// 앉은 순서입니다.
  final List<GamePlayPlayer> players;

  /// 짐꾼마다 쌓인 돌입니다([Porter] 순서).
  final List<List<int>> loads;
  final Map<String, int> penalties;
  final List<String> pickedUids;

  /// 모두 고른 뒤 공개된 돌과 칩입니다.
  final Map<String, HeavyPick> picks;
  final List<String> order;
  final List<String> placedUids;
  final List<String> passedUids;
  final HeavyPlacement? lastPlacement;
  final String? passUid;
  final int passedAt;
  final List<String> ranking;
  final String? winnerUid;
  final int startedAt;

  bool get finished => status == 'finished';
  bool get picking => phase == 'picking';
  bool get placing => phase == 'placing';
  bool get shortHanded => finished && finishReason == 'insufficientPlayers';

  GamePlayDeadline get deadline =>
      GamePlayDeadline(deadlineAt, picking ? HeavyRules.pick : HeavyRules.turn);

  GamePlayPlayer? player(String? uid) {
    for (final player in players) {
      if (player.uid == uid) return player;
    }
    return null;
  }

  int sumOf(Porter porter) =>
      loads[porter.index].fold(0, (total, stone) => total + stone);
  int penaltyOf(String uid) => penalties[uid] ?? 0;

  /// 자기 차례 순서(1부터)입니다. 이번 라운드에 없으면 0입니다.
  int orderOf(String uid) => order.indexOf(uid) + 1;
}

/// 나만 보는 돌과 칩입니다.
@immutable
class HeavyHand {
  const HeavyHand({
    required this.stones,
    required this.chips,
    required this.pick,
  });

  factory HeavyHand.fromPrivate(Map<String, dynamic> map) {
    final chips = readCounts(map['chips']);
    return HeavyHand(
      stones: {for (final stone in readList<num>(map['stones'])) stone.toInt()},
      chips: [
        for (final chip in HeavyChip.values) math.max(0, chips[chip.name] ?? 0),
      ],
      pick: HeavyPick.read(map['pick']),
    );
  }

  final Set<int> stones;

  /// 남은 칩 수입니다([HeavyChip] 순서).
  final List<int> chips;

  /// 이번 라운드에 낸 것입니다. 고르기 전이면 null입니다.
  final HeavyPick? pick;

  int left(HeavyChip chip) => chips[chip.index];
}
