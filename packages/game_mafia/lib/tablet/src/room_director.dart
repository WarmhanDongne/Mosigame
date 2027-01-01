// [room_director.dart] 는 서버 단계의 변화를 취조실 무대의 장면으로 옮기는 파일이다.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/tablet/scene_queue.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/game_sounds.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/tablet/src/room_world.dart';

enum RoomBannerTone { day, night, alarm }

/// 무대 위에 얹는 글자와 표시입니다.
@immutable
class RoomShown {
  const RoomShown({
    this.banner = '',
    this.tone = RoomBannerTone.day,
    this.votes = const {},
    this.voted = const {},
    this.out = const {},
    this.roles = const {},
    this.over = false,
  });

  final String banner;
  final RoomBannerTone tone;

  /// 지금까지 공개한 표 수입니다.
  final Map<String, int> votes;

  /// 투표를 마친 사람입니다.
  final Set<String> voted;

  /// 탈락한 사람입니다.
  final Set<String> out;

  /// 공개된 역할입니다.
  final Map<String, MafiaRole> roles;

  /// 신분 공개까지 끝나 결과를 보여 주는지입니다.
  final bool over;

  RoomShown copyWith({
    String? banner,
    RoomBannerTone? tone,
    Map<String, int>? votes,
    Set<String>? voted,
    Set<String>? out,
    Map<String, MafiaRole>? roles,
    bool? over,
  }) => RoomShown(
    banner: banner ?? this.banner,
    tone: tone ?? this.tone,
    votes: votes ?? this.votes,
    voted: voted ?? this.voted,
    out: out ?? this.out,
    roles: roles ?? this.roles,
    over: over ?? this.over,
  );
}

class RoomDirector {
  RoomDirector({required this.corners, required this.play, int? seed})
    : world = RoomWorld(seed: seed),
      _random = math.Random(seed);

  final bool corners;
  final void Function(String sound) play;
  final RoomWorld world;
  final math.Random _random;
  final shown = ValueNotifier(const RoomShown());
  final _scenes = SceneQueue();
  MafiaView? _view;
  double _chatter = 0;
  Timer? _late;

  void dispose() {
    _late?.cancel();
    shown.dispose();
  }

  void _show(RoomShown Function(RoomShown now) change) =>
      shown.value = change(shown.value);
  String _name(String? uid) => _view?.player(uid)?.nickname ?? '';

  /// 매 프레임 부릅니다. [clock]은 남은 시간의 비율입니다.
  void tick(double dt, {double? clock, bool hot = false}) {
    world
      ..clock = clock
      ..clockHot = hot
      ..advance(dt);
    _scenes.tick(dt);
    if (_view?.phase == MafiaPhase.meet && _scenes.isEmpty) _chat(dt);
  }

  /// 회의하는 동안 살아 있는 사람들이 번갈아 표정을 짓습니다. 실제로 누가 말하는지는
  /// 알 수 없으므로 이름표는 바꾸지 않습니다.
  void _chat(double dt) {
    _chatter -= dt;
    if (_chatter > 0 || world.still) return;
    _chatter = 1.5;
    final here = [
      for (final person in world.people)
        if (person.here) person.index,
    ];
    if (here.isEmpty) return;
    final index = here[_random.nextInt(here.length)];
    world
      ..feel(
        index,
        const [
          CharacterMood.angry,
          CharacterMood.think,
          CharacterMood.wow,
          CharacterMood.smug,
          CharacterMood.laugh,
          CharacterMood.focus,
        ][_random.nextInt(6)],
        2.2,
      )
      ..hop(index, .2);
  }

  void sync(MafiaView next) {
    final before = _view;
    if (identical(before, next)) return;
    _view = next;
    if (before == null || before.startedAt != next.startedAt) {
      _scenes.clear();
      world.seat([
        for (final player in next.players) (player.uid, player.characterId),
      ], corners: corners);
      _snap(next);
      return;
    }
    if (before.phase == next.phase && before.round == next.round) {
      _vote(before, next);
      _absent(next);
      return;
    }
    // 앞 장면이 밀려 있어도 새 단계가 오면 결과만 맞추고 새 장면부터 보여 줍니다.
    if (!_scenes.isEmpty) {
      _scenes.clear();
      _settle(next);
    }
    _open(next);
  }

  /// 화면을 새로 열었을 때 지금 모습을 바로 보여 줍니다.
  void _snap(MafiaView view) {
    shown.value = const RoomShown();
    world.setDay(on: view.phase != MafiaPhase.night, now: true);
    _settle(view);
    if (view.finished) {
      _finish(view);
    } else {
      _open(view);
    }
  }

  /// 탈락한 사람과 공개된 역할을 지금 상태로 맞춥니다.
  void _settle(MafiaView view) {
    world.spot = -1;
    final out = <String>{};
    for (final player in view.players) {
      // 지금 단계에서 보여 줄 탈락은 그 장면이 처리합니다.
      final pending =
          (view.phase == MafiaPhase.dawn && player.uid == view.dawnUid) ||
          (view.phase == MafiaPhase.verdict && player.uid == view.verdict?.uid);
      if (player.alive || pending) continue;
      out.add(player.uid);
      final person = world.people[world.indexOf(player.uid)];
      if (person.here) world.leave(person.index, now: true);
    }
    _show((now) => now.copyWith(out: out, votes: const {}));
  }

  void _open(MafiaView view) {
    _show((now) => now.copyWith(votes: const {}, voted: const {}));
    switch (view.phase) {
      case MafiaPhase.role:
        play(MafiaSounds.start);
        _banner(MafiaCopy.checkRole);
      case MafiaPhase.night:
        world
          ..spot = -1
          ..setDay(on: false);
        play(MafiaSounds.gong);
        _banner(MafiaCopy.night(view.round), RoomBannerTone.night);
      case MafiaPhase.dawn:
        _dawn(view);
      case MafiaPhase.meet:
        world.setDay(on: true);
        play(MafiaSounds.turn);
        _banner(MafiaCopy.meeting);
      case MafiaPhase.vote:
        play(MafiaSounds.open);
        _banner(MafiaCopy.voting);
      case MafiaPhase.verdict:
        _verdict(view);
      case MafiaPhase.finished:
        _finish(view);
    }
  }

  void _banner(String text, [RoomBannerTone tone = RoomBannerTone.day]) =>
      _show((now) => now.copyWith(banner: text, tone: tone));

  void _vote(MafiaView before, MafiaView next) {
    if (next.phase != MafiaPhase.vote) return;
    for (final uid in next.votedUids) {
      if (before.votedUids.contains(uid)) continue;
      world.hop(world.indexOf(uid), .2);
      play(MafiaSounds.pick);
    }
    _show((now) => now.copyWith(voted: next.votedUids.toSet()));
  }

  /// 게임에서 나간 사람을 치웁니다.
  void _absent(MafiaView view) {
    if (!_scenes.isEmpty) return;
    for (final player in view.players) {
      final index = world.indexOf(player.uid);
      if (player.alive || !world.people[index].here) continue;
      world.leave(index);
      _show((now) => now.copyWith(out: {...now.out, player.uid}));
    }
  }

  static double _s(Duration duration) => duration.inMilliseconds / 1000;

  void _dawn(MafiaView view) {
    final uid = view.dawnUid, index = world.indexOf(uid);
    _scenes
      ..then(_s(MafiaTiming.cover), () {})
      ..then(_s(MafiaTiming.sunrise), () {
        world.setDay(on: true);
        _banner(MafiaCopy.morning);
      });
    if (uid == null || index < 0) {
      _scenes.then(2, () {
        world.feelAll(CharacterMood.happy, 2);
        play(MafiaSounds.win);
        _banner(MafiaCopy.allSafe);
      });
      return;
    }
    _scenes
      ..then(_s(MafiaTiming.suspense), () {
        world
          ..spot = index
          ..feelAll(CharacterMood.scared, 2.6, except: index)
          ..feel(index, CharacterMood.dizzy, 3);
        play(MafiaSounds.heart);
      })
      ..then(2.4, () {
        world.leave(index);
        play(MafiaSounds.slam);
        _show(
          (now) => now.copyWith(
            banner: MafiaCopy.out(_name(uid)),
            tone: RoomBannerTone.alarm,
            out: {...now.out, uid},
          ),
        );
      })
      ..then(0, () => world.spot = -1);
  }

  void _verdict(MafiaView view) {
    final verdict = view.verdict;
    if (verdict == null) return;
    _scenes.then(_s(MafiaTiming.ballotLead), () {
      _banner(MafiaCopy.counting);
      _show((now) => now.copyWith(voted: const {}));
    });
    for (final uid in verdict.order) {
      _scenes.then(_s(MafiaTiming.ballot), () {
        _show(
          (now) => now.copyWith(
            votes: {...now.votes, uid: (now.votes[uid] ?? 0) + 1},
          ),
        );
        play(MafiaSounds.lock);
        world.feel(world.indexOf(uid), CharacterMood.scared, 1.2);
      });
    }
    _scenes.then(_s(MafiaTiming.ballotTail), () {});
    final uid = verdict.uid, role = verdict.role, index = world.indexOf(uid);
    if (uid == null || role == null || index < 0) {
      _scenes.then(2, () {
        _banner(verdict.ballots == 0 ? MafiaCopy.noVotes : MafiaCopy.tie);
        play(MafiaSounds.none);
        world.feelAll(CharacterMood.happy, 1.8);
      });
      return;
    }
    _scenes
      ..then(_s(MafiaTiming.spotlight), () {
        world
          ..spot = index
          ..feel(index, CharacterMood.cry, 3);
        _banner(MafiaCopy.mostVotes(_name(uid)));
        _beat();
      })
      ..then(3.5, () {
        world
          ..dress(index, role)
          ..feel(
            index,
            role.isMafia ? CharacterMood.angry : CharacterMood.cry,
            4,
          )
          ..feelAll(
            role.isMafia ? CharacterMood.laugh : CharacterMood.wow,
            2.6,
            except: index,
          );
        play(MafiaSounds.open);
        play(MafiaSounds.hit);
        _show(
          (now) => now.copyWith(
            banner: MafiaCopy.wasRole(_name(uid), role),
            tone: RoomBannerTone.alarm,
            roles: {...now.roles, uid: role},
          ),
        );
      })
      ..then(.8, () {
        world
          ..spot = -1
          ..leave(index);
        play(MafiaSounds.slam);
        _show((now) => now.copyWith(out: {...now.out, uid}));
      });
  }

  /// 심장 소리를 두 번 냅니다.
  void _beat() {
    play(MafiaSounds.heart);
    _late?.cancel();
    _late = Timer(
      const Duration(milliseconds: 700),
      () => play(MafiaSounds.heart),
    );
  }

  /// 시민 편부터 한 사람씩, 마피아는 마지막에 한 박자 쉬고 신분을 밝힙니다.
  void _finish(MafiaView view) {
    world
      ..setDay(on: true)
      ..spot = -1;
    if (view.mafiaWon == null) {
      _show((now) => now.copyWith(banner: '', over: true));
      return;
    }
    _scenes.then(_s(MafiaTiming.revealLead), () {
      world.bringBack();
      _show(
        (now) => now.copyWith(
          banner: MafiaCopy.revealing,
          tone: RoomBannerTone.day,
          votes: const {},
          out: const {},
          roles: const {},
        ),
      );
    });
    var paused = false;
    for (final uid in view.revealOrder) {
      final role = view.revealed[uid], index = world.indexOf(uid);
      if (role == null || index < 0) continue;
      if (role.isMafia && !paused) {
        paused = true;
        _scenes.then(_s(MafiaTiming.revealPause), () {
          world.spot = index;
          _beat();
        });
      }
      _scenes.then(
        _s(role.isMafia ? MafiaTiming.revealMafia : MafiaTiming.revealCitizen),
        () {
          world
            ..spot = index
            ..dress(index, role)
            ..feel(
              index,
              role.isMafia ? CharacterMood.angry : CharacterMood.happy,
              1.6,
            );
          play(role.isMafia ? MafiaSounds.open : MafiaSounds.pick);
          _show((now) => now.copyWith(roles: {...now.roles, uid: role}));
        },
      );
    }
    _scenes
      ..then(_s(MafiaTiming.revealTail), () {})
      ..then(0, () {
        world
          ..spot = -1
          ..win(view.winnerUids.toSet());
        play(MafiaSounds.win);
        _show((now) => now.copyWith(banner: '', over: true));
      });
  }
}
