import 'dart:math' as math;

import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:project00/preview/support/game_play_preview.dart';

/// 무거운 13 규칙을 기기 안에서 흉내 냅니다(`functions/src/heavy-thirteen/game.ts`와 같은 규칙).
class HeavyPreviewServer extends GamePlayPreviewServer {
  HeavyPreviewServer({required this.players}) {
    restart();
  }

  final int players;
  final _random = math.Random(13);
  final _hands = <String, Map<String, dynamic>>{};
  final _penaltySeq = <String, int>{};
  late String _first;
  late Map<String, dynamic> _pub;

  @override
  Map<String, dynamic> get publicState => _pub;
  @override
  Map<String, dynamic> privateFor(String uid) => {...?_hands[uid]};
  Iterable<String> get uids => [for (var i = 0; i < players; i++) 'p$i'];

  static Map<String, dynamic> _newHand() => {
    'stones': [0, 1, 2, 3, 4, 5, 6],
    'chips': {'red': 2, 'green': 2, 'blue': 2, 'rainbow': 1},
  };

  @override
  void restart() {
    _first = 'p0';
    _penaltySeq.clear();
    for (final uid in uids) {
      _hands[uid] = _newHand();
    }
    final now = GamePlayPreviewServer.now;
    _pub = {
      'gameType': HeavyCommands.id,
      'status': 'playing',
      'phase': 'picking',
      'round': 1,
      'players': GamePlayPreviewServer.seats(players),
      'loads': {'crab': <int>[], 'turtle': <int>[], 'whale': <int>[]},
      'penalties': {for (final uid in uids) uid: 0},
      'startedAt': now,
      'turnDeadlineAt':
          now + 6200 + players * 230 + HeavyRules.pick.inMilliseconds,
    };
    notifyListeners();
  }

  HeavyView get view => HeavyView.fromPublic(_pub);

  /// 쌓인 돌과 라운드를 정해 두고 고르기부터 시작합니다.
  void stage(List<List<int>> loads, {int round = 4, Map<String, int>? pen}) {
    restart();
    _set({
      'round': round,
      'loads': {
        for (final porter in Porter.values) porter.name: loads[porter.index],
      },
      'penalties': ?pen,
      'turnDeadlineAt':
          GamePlayPreviewServer.now + HeavyRules.pick.inMilliseconds,
    });
  }

  void _set(Map<String, dynamic> change) {
    _pub = {..._pub, ...change};
    notifyListeners();
  }

  @override
  bool handle(String uid, String command, Map<String, Object?> data) {
    switch (command) {
      case HeavyCommands.submitPick:
        return pick(uid, data['stone']! as int, '${data['chip']}');
      case HeavyCommands.placeStone:
        return place(uid, data['porter'] as String?);
      case HeavyCommands.passTurn:
        return pass(uid);
      case 'game_heavy_thirteen_timeout_turn':
        return auto(null);
      case _:
        _set({
          'status': 'finished',
          'phase': 'finished',
          'finishReason': 'manual',
        });
        return true;
    }
  }

  bool pick(String uid, int stone, String chip) {
    final view = this.view, hand = _hands[uid]!;
    if (!view.picking || hand['pick'] != null) return false;
    final chips = {...hand['chips'] as Map<String, int>};
    if ((chips[chip] ?? 0) < 1) return false;
    chips[chip] = chips[chip]! - 1;
    _hands[uid] = {
      'stones': [...hand['stones'] as List]..remove(stone),
      'chips': chips,
      'pick': {'stone': stone, 'chip': chip},
    };
    _set({
      'pickedUids': [...view.pickedUids, uid],
    });
    if (uids.every((uid) => _hands[uid]!['pick'] != null)) _reveal();
    return true;
  }

  void _reveal() {
    final picks = {for (final uid in uids) uid: _hands[uid]!['pick']};
    int stone(String uid) => (picks[uid] as Map)['stone'] as int;
    int rainbow(String uid) => (picks[uid] as Map)['chip'] == 'rainbow' ? 1 : 0;
    int turn(String uid) =>
        (uids.toList().indexOf(uid) - uids.toList().indexOf(_first)) % players;
    final order = uids.toList()
      ..sort((a, b) {
        final byChip = rainbow(b) - rainbow(a);
        if (byChip != 0) return byChip;
        final byStone = stone(b) - stone(a);
        return byStone != 0 ? byStone : turn(a) - turn(b);
      });
    _pub = {
      ..._pub,
      'phase': 'placing',
      'picks': picks,
      'order': order,
      'placedUids': <String>[],
      'passedUids': <String>[],
    };
    _next(HeavyRules.reveal);
  }

  void _next(Duration animation) {
    final view = this.view;
    final waiting = [
      for (final uid in view.order)
        if (!view.placedUids.contains(uid) && !view.passedUids.contains(uid))
          uid,
    ];
    final uid = waiting.firstOrNull ?? view.passedUids.lastOrNull;
    final now = GamePlayPreviewServer.now + animation.inMilliseconds;
    if (uid != null) {
      return _set({
        'turnUid': uid,
        'canPass':
            waiting.isNotEmpty && waiting.length + view.passedUids.length > 1,
        'turnDeadlineAt': now + HeavyRules.turn.inMilliseconds,
      });
    }
    if (view.round >= HeavyRules.rounds) return _finish();
    for (final uid in uids) {
      _hands[uid] = view.round == 7 ? _newHand() : {..._hands[uid]!}
        ..remove('pick');
    }
    _set({
      'round': view.round + 1,
      'phase': 'picking',
      'turnUid': null,
      'canPass': false,
      'pickedUids': <String>[],
      'picks': <String, Object?>{},
      'order': <String>[],
      'placedUids': <String>[],
      'passedUids': <String>[],
      'turnDeadlineAt': now + 300 + HeavyRules.pick.inMilliseconds,
    });
  }

  void _finish() {
    final penalties = view.penalties;
    final ranking = uids.toList()
      ..sort((a, b) {
        final byPenalty = penalties[a]! - penalties[b]!;
        return byPenalty != 0
            ? byPenalty
            : (_penaltySeq[a] ?? 0) - (_penaltySeq[b] ?? 0);
      });
    _set({
      'status': 'finished',
      'phase': 'finished',
      'finishReason': 'winner',
      'turnUid': null,
      'turnDeadlineAt': null,
      'ranking': ranking,
      'winnerUid': ranking.first,
    });
  }

  bool place(String uid, String? porterName) {
    final view = this.view, pick = view.picks[uid];
    if (!view.placing || view.turnUid != uid || pick == null) return false;
    final porter =
        pick.chip.porter ?? Porter.values.asNameMap()[porterName ?? ''];
    if (porter == null) return false;
    final before = view.loads[porter.index];
    final sum = view.sumOf(porter) + pick.stone;
    final sank = sum >= HeavyRules.limit;
    if (sank) {
      _first = uid;
      _penaltySeq[uid] = _penaltySeq.length + GamePlayPreviewServer.now;
    }
    _pub = {
      ..._pub,
      'loads': {
        for (final other in Porter.values) other.name: view.loads[other.index],
        porter.name: sank ? [pick.stone] : [...before, pick.stone],
      },
      'penalties': {
        ...view.penalties,
        uid: view.penaltyOf(uid) + (sank ? before.length : 0),
      },
      'placedUids': [...view.placedUids, uid],
      'passedUids': [...view.passedUids]..remove(uid),
      'lastPlacement': {
        'uid': uid,
        'porter': porter.name,
        'stone': pick.stone,
        'sum': sum,
        'sank': sank,
        'penalty': sank ? before.length : 0,
        'createdAt': GamePlayPreviewServer.now,
      },
    };
    _next(sank ? HeavyRules.sink(before.length) : HeavyRules.place);
    return true;
  }

  bool pass(String uid) {
    final view = this.view;
    if (view.turnUid != uid || !view.canPass) return false;
    _pub = {
      ..._pub,
      'passedUids': [...view.passedUids, uid],
      'lastPass': {'uid': uid, 'createdAt': GamePlayPreviewServer.now},
    };
    _next(const Duration(milliseconds: 1200));
    return true;
  }

  /// [me]가 아닌 한 사람을 대신 움직입니다. [me]가 null이면 누구든 움직입니다.
  bool auto(String? me) {
    final view = this.view;
    if (view.finished || !view.deadline.isOpen(GamePlayPreviewServer.now)) {
      return false;
    }
    if (view.picking) {
      for (final uid in uids) {
        final hand = _hands[uid]!;
        if (uid == me || hand['pick'] != null) continue;
        final stones = [...hand['stones'] as List<Object?>].cast<int>();
        final chips = [
          for (final chip in (hand['chips'] as Map<String, int>).entries)
            if (chip.value > 0) chip.key,
        ];
        return pick(
          uid,
          stones[_random.nextInt(stones.length)],
          chips[_random.nextInt(chips.length)],
        );
      }
      return false;
    }
    final uid = view.turnUid;
    if (uid == null || uid == me) return false;
    final chip = view.picks[uid]!.chip;
    final spot =
        chip.porter ??
        Porter.values.reduce((a, b) => view.sumOf(b) < view.sumOf(a) ? b : a);
    if (view.canPass &&
        view.sumOf(spot) + view.picks[uid]!.stone >= HeavyRules.limit) {
      return pass(uid);
    }
    return place(uid, spot.name);
  }
}
