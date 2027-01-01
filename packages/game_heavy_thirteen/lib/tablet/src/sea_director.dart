// [sea_director.dart] 는 서버 상태의 변화를 바다 무대의 장면으로 차례차례 옮기는 파일이다.
//
// 서버는 한 사람이 놓는 순간 다음 차례까지 한꺼번에 알려 줍니다. 여기서는 그 변화를
// 순서([SceneQueue])로 세워 하나씩 보여 주고, 위에 얹는 글자([SeaShown])도 장면에 맞춰 바꿉니다.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/game_sounds.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/tablet/src/sea_world.dart';
import 'package:game_kit/tablet/scene_queue.dart';

/// 무대 위에 얹는 글자와 표시입니다.
@immutable
class SeaShown {
  const SeaShown({
    this.banner = '',
    this.alarm = false,
    this.turnUid,
    this.order = const [],
    this.placed = const {},
    this.passed = const {},
    this.penalties = const {},
    this.sums = const [0, 0, 0],
    this.sinkingUid,
    this.intro = false,
    this.labels = true,
    this.ended = false,
  });

  /// 위쪽 안내입니다. [alarm]이면 빨간색입니다.
  final String banner;
  final bool alarm;
  final String? turnUid;
  final List<String> order;
  final Set<String> placed;
  final Set<String> passed;
  final Map<String, int> penalties;
  final List<int> sums;

  /// 방금 가라앉혀 벌점을 받는 사람입니다.
  final String? sinkingUid;
  final bool intro;

  /// 이름표와 합 표시를 보여 주는지입니다.
  final bool labels;
  final bool ended;

  SeaShown copyWith({
    String? banner,
    bool? alarm,
    String? Function()? turnUid,
    List<String>? order,
    Set<String>? placed,
    Set<String>? passed,
    Map<String, int>? penalties,
    List<int>? sums,
    String? Function()? sinkingUid,
    bool? intro,
    bool? labels,
    bool? ended,
  }) => SeaShown(
    banner: banner ?? this.banner,
    alarm: alarm ?? this.alarm,
    turnUid: turnUid == null ? this.turnUid : turnUid(),
    order: order ?? this.order,
    placed: placed ?? this.placed,
    passed: passed ?? this.passed,
    penalties: penalties ?? this.penalties,
    sums: sums ?? this.sums,
    sinkingUid: sinkingUid == null ? this.sinkingUid : sinkingUid(),
    intro: intro ?? this.intro,
    labels: labels ?? this.labels,
    ended: ended ?? this.ended,
  );
}

class SeaDirector extends ChangeNotifier {
  SeaDirector({required this.corners, required this.play, int? seed}) {
    world = SeaWorld(onCue: _onCue, seed: seed);
  }

  final bool corners;
  final void Function(String sound) play;
  late final SeaWorld world;

  /// 글자가 바뀔 때만 알립니다. 무대 그림은 화면의 시계가 매 프레임 다시 그립니다.
  final shown = ValueNotifier(const SeaShown());

  final _scenes = SceneQueue();
  HeavyView? _view;

  HeavyView? get view => _view;
  bool get idle => _scenes.isEmpty;

  void _onCue(SeaCue cue, {double force = 1}) => play(switch (cue) {
    SeaCue.hello => HeavySounds.hello,
    SeaCue.rise => HeavySounds.rise,
    SeaCue.stone => HeavySounds.stone,
    SeaCue.tilt => HeavySounds.tilt,
    SeaCue.sink => HeavySounds.sink,
    SeaCue.surface => HeavySounds.rise,
    SeaCue.spit => HeavySounds.spit,
    SeaCue.land => HeavySounds.land,
  });

  int _seat(String? uid) => world.seatOf(uid)?.index ?? -1;
  String _name(String? uid) => _view?.player(uid)?.nickname ?? '';
  void _show(SeaShown Function(SeaShown now) change) =>
      shown.value = change(shown.value);

  @override
  void dispose() {
    shown.dispose();
    super.dispose();
  }

  /// 매 프레임 부릅니다.
  void tick(double dt) {
    world.advance(dt);
    _scenes.tick(dt);
  }

  /// 새 서버 상태입니다. [introLeft]는 첫 라운드 조작이 열릴 때까지 남은 시간입니다.
  void sync(HeavyView next, {required Duration introLeft}) {
    final before = _view;
    if (before != null && identical(before, next)) return;
    _view = next;
    final fresh = before == null || before.startedAt != next.startedAt;
    if (fresh) {
      _scenes.clear();
      world.seat([
        for (final player in next.players) (player.uid, player.characterId),
      ], corners: corners);
      final opening =
          next.picking &&
          next.round == 1 &&
          next.pickedUids.isEmpty &&
          introLeft > const Duration(seconds: 2);
      opening ? _intro(next) : _snap(next);
      return;
    }
    if (_missed(before, next)) {
      _scenes.clear();
      _snap(next);
      return;
    }
    _follow(before, next);
  }

  /// 화면이 꺼져 있던 동안 여러 번 바뀌었으면 연출 대신 지금 모습을 바로 보여 줍니다.
  static bool _missed(HeavyView before, HeavyView next) {
    if (next.round > before.round + 1) return true;
    if (next.round == before.round + 1) {
      final left = before.order.length - before.placedUids.length;
      return before.placing ? left > 1 : true;
    }
    if (next.finished) return false;
    return next.placedUids.length > before.placedUids.length + 1 ||
        (before.picking && next.placedUids.isNotEmpty);
  }

  void _snap(HeavyView view) {
    for (final porter in Porter.values) {
      world.preset(porter.index, view.loads[porter.index]);
    }
    world.clearPicks();
    final placed = view.placedUids.toSet();
    if (view.placing) {
      for (final seat in world.seats) {
        final pick = view.picks[seat.uid];
        if (pick != null && !placed.contains(seat.uid)) {
          world.uncover(seat.index, pick.stone, pick.chip.index);
        }
      }
    } else {
      for (final uid in view.pickedUids) {
        final seat = _seat(uid);
        if (seat >= 0) world.cover(seat);
      }
    }
    world.setTurn(_seat(view.turnUid));
    shown.value = SeaShown(
      banner: _bannerOf(view),
      turnUid: view.turnUid,
      order: view.order,
      placed: placed,
      passed: view.passedUids.toSet(),
      penalties: view.penalties,
      sums: [for (final porter in Porter.values) view.sumOf(porter)],
    );
    if (view.finished) _end(view);
  }

  String _bannerOf(HeavyView view) => view.placing && view.turnUid != null
      ? HeavyCopy.turnOf(_name(view.turnUid))
      : view.picking
      ? HeavyCopy.round(view.round)
      : '';

  // =========================================================================
  // 시작: 짐꾼 셋이 솟아올라 인사하고, 뗏목이 하나씩 떠오릅니다
  // =========================================================================
  void _intro(HeavyView view) {
    shown.value = const SeaShown(intro: true, labels: false);
    if (!world.still) world.submerge();
    _scenes.then(.55, () {});
    for (final porter in Porter.values) {
      if (!world.still) _scenes.then(.78, () => world.risePorter(porter.index));
      _scenes.then(.42, () {
        play(HeavySounds.hello);
        if (world.still) world.nudge(porter.index);
        _show((now) => now.copyWith(banner: HeavyCopy.hello(porter)));
      });
    }
    if (!world.still) {
      for (final seat in world.seats) {
        _scenes.then(.23, () => world.riseSeat(seat.index));
      }
      _scenes.then(1.15, () {});
    }
    _scenes.then(.9, () {
      for (final seat in world.seats) {
        world.hop(seat.index, .6);
      }
      play(HeavySounds.start);
      _show((now) => now.copyWith(banner: ''));
    });
    _scenes.then(0, () => _startRound(view));
  }

  /// 시작 연출을 건너뜁니다. 고르는 시간은 서버가 정한 대로 흐릅니다.
  void skipIntro() {
    final view = _view;
    if (view == null || !shown.value.intro) return;
    _scenes.clear();
    world.seat([
      for (final seat in world.seats) (seat.uid, seat.characterId),
    ], corners: corners);
    _snap(view);
    play(HeavySounds.turn);
  }

  void _startRound(HeavyView view) {
    world
      ..clearPicks()
      ..setTurn(-1);
    play(HeavySounds.turn);
    shown.value = SeaShown(
      banner: HeavyCopy.round(view.round),
      penalties: shown.value.penalties,
      sums: shown.value.sums,
    );
    // 연출을 보여 주는 동안 먼저 고른 사람도 조개로 덮습니다.
    for (final uid in _view?.pickedUids ?? const <String>[]) {
      if (_view?.round == view.round) _cover(uid);
    }
  }

  void _cover(String uid) {
    final seat = _seat(uid);
    if (seat < 0 || world.seats[seat].lid > 0) return;
    world.cover(seat);
    play(HeavySounds.lock);
  }

  // =========================================================================
  // 진행
  // =========================================================================
  void _follow(HeavyView before, HeavyView next) {
    if (next.picking && before.round == next.round) {
      for (final uid in next.pickedUids) {
        if (!before.pickedUids.contains(uid)) {
          _scenes.then(0, () => _cover(uid));
        }
      }
      return;
    }
    if (before.picking && next.placing) _reveal(next);
    final placement = next.lastPlacement;
    if (placement != null &&
        placement.createdAt != before.lastPlacement?.createdAt) {
      _place(placement, next);
    }
    if (next.passUid != null && next.passedAt != before.passedAt) {
      _pass(next.passUid!, next);
    }
    if (next.finished) {
      _scenes.then(0, () => _end(next));
    } else if (next.round != before.round) {
      _scenes.then(.4, () {
        world.setTurn(-1);
        _show((now) => now.copyWith(turnUid: () => null));
      });
      _scenes.then(0, () => _startRound(next));
    } else if (next.placing &&
        (next.turnUid != before.turnUid || before.picking)) {
      _scenes.then(.35, () => _turn(next));
    }
  }

  void _reveal(HeavyView next) {
    _scenes.then(.5, () {
      for (final uid in next.order) {
        _cover(uid);
      }
    });
    _scenes.then(.9, () {
      for (final entry in next.picks.entries) {
        final seat = _seat(entry.key);
        if (seat < 0) continue;
        world.uncover(seat, entry.value.stone, entry.value.chip.index);
      }
      play(HeavySounds.open);
      _show((now) => now.copyWith(banner: HeavyCopy.opened));
    });
    _scenes.then(
      1.1,
      () => _show(
        (now) => now.copyWith(banner: HeavyCopy.heavyFirst, order: next.order),
      ),
    );
  }

  void _turn(HeavyView view) {
    final uid = view.turnUid;
    world.setTurn(_seat(uid));
    world.hop(_seat(uid), .35);
    play(HeavySounds.turn);
    _show(
      (now) => now.copyWith(
        banner: HeavyCopy.turnOf(_name(uid)),
        turnUid: () => uid,
      ),
    );
  }

  void _pass(String uid, HeavyView next) => _scenes.then(.8, () {
    play(HeavySounds.none);
    world.hop(_seat(uid), .25);
    _show(
      (now) => now.copyWith(
        banner: HeavyCopy.passedBy(_name(uid)),
        passed: next.passedUids.toSet(),
      ),
    );
  });

  void _place(HeavyPlacement placement, HeavyView next) {
    final porter = placement.porter.index, uid = placement.uid;
    _scenes.until(placement.sank ? .45 : .5, (done) {
      final seat = _seat(uid);
      _show(
        (now) => now.copyWith(
          turnUid: () => uid,
          placed: {...now.placed, uid},
          passed: {...now.passed}..remove(uid),
        ),
      );
      void settled() {
        if (placement.sum >= 10 && !placement.sank) play(HeavySounds.warn);
        final sum = math.min(HeavyRules.limit, placement.sum);
        world.porters[porter].sum = sum;
        _show((now) => now.copyWith(sums: [...now.sums]..[porter] = sum));
        done();
      }

      if (seat < 0) return settled();
      world.place(seat, porter, placement.stone, settled);
    });
    if (!placement.sank) return;
    _scenes.until(.6, (done) {
      final seat = _seat(uid);
      var landed = 0;
      _show(
        (now) => now.copyWith(
          banner: HeavyCopy.sunk(placement.porter),
          alarm: true,
          sinkingUid: () => uid,
        ),
      );
      void finish() {
        world.porters[porter].sum = placement.stone;
        _show(
          (now) => now.copyWith(
            sums: [...now.sums]..[porter] = placement.stone,
            penalties: next.penalties,
          ),
        );
        done();
      }

      if (seat < 0) return finish();
      world.burst(
        porter,
        seat,
        onStone: () {
          landed++;
          _show(
            (now) => now.copyWith(
              banner: HeavyCopy.penaltyFor(_name(uid), landed),
              penalties: {...now.penalties, uid: (now.penalties[uid] ?? 0) + 1},
            ),
          );
        },
        done: finish,
      );
    });
    _scenes.then(
      0,
      () => _show((now) => now.copyWith(alarm: false, sinkingUid: () => null)),
    );
  }

  void _end(HeavyView view) {
    world
      ..clearPicks()
      ..setTurn(-1);
    final winner = _seat(view.winnerUid);
    if (winner >= 0) {
      world.win(winner);
      play(HeavySounds.win);
    }
    shown.value = SeaShown(
      labels: false,
      ended: true,
      penalties: view.penalties,
    );
  }
}
