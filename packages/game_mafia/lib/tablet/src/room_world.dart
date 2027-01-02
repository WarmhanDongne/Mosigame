// [room_world.dart] 는 취조실 무대의 움직임을 계산하는 파일이다.
//
// - [Class] : 낮과 밤, 둘러선 캐릭터, 조명과 시계의 지금 모습([RoomWorld])
//
// 규칙은 모르고 시키는 동작만 합니다. 살아 있는 사람의 역할은 부르는 쪽([dress])이 지킵니다.
import 'dart:math' as math;
import 'dart:ui';

import 'package:game_kit/characters/character_mood.dart';
import 'package:game_mafia/game_theme.dart';
import 'package:game_mafia/shared/models/game_state.dart';

double clamp01(double value) => value.clamp(0.0, 1.0);
double mix(double a, double b, double t) => a + (b - a) * t;

/// 둘러선 한 사람입니다.
class RoomPerson {
  RoomPerson({
    required this.uid,
    required this.characterId,
    required this.index,
    required this.at,
    required this.out,
    required this.scale,
  }) : phase = index * 1.37 + 2;

  final String uid;
  final String characterId;
  final int index;
  final Offset at;

  /// 판 바깥쪽 방향입니다. 머리가 이쪽을 향합니다.
  final Offset out;
  final double scale;
  final double phase;

  bool here = true;

  /// 사라진 정도(0이면 서 있음, 1이면 분필 자국만)입니다.
  double gone = 0;
  double glow = 0, hopAt = -9, hopHeight = .6;
  double blinkAt = 1, blinkFrom = -9;
  MafiaRole? costume;
  double dressedAt = -9;

  /// 이름표 가운데 자리와 각도입니다. 맞은편에서 바로 읽습니다.
  Offset get tagAt => at - out * (1.62 * scale);
  double get facing => math.atan2(out.dx, -out.dy);

  /// 이름표를 바로 세웠을 때 몸을 가리지 않게 테이블 쪽으로 비키는 정도입니다.
  /// 옆에 앉은 사람일수록 크고, 위아래에 앉은 사람은 그대로입니다.
  Offset get uprightNudge =>
      Offset(-out.dx.sign * math.max(0, out.dx.abs() - out.dy.abs()) / 2, 0);
}

class RoomPuff {
  RoomPuff(this.at, this.velocity, this.life, this.radius, this.color);
  Offset at;
  final Offset velocity;
  final double life, radius;
  final Color color;
  double age = 0;
}

class RoomWorld {
  RoomWorld({int? seed}) : _random = math.Random(seed);

  final math.Random _random;
  final moods = CharacterMoods();
  List<RoomPerson> people = const [];
  final puffs = <RoomPuff>[];

  /// 움직임 줄이기 설정입니다.
  bool still = false;
  double time = 0, shake = 0;

  /// 0이면 밤, 1이면 낮입니다.
  double day = 1;
  double _dayTo = 1;
  bool get waking => _dayTo == 1;

  /// 비추는 사람입니다.
  int spot = -1;
  double spotGlow = 0;

  /// 책상 테두리 시계: 남은 비율(0~1)입니다. null이면 숨깁니다.
  double? clock;
  bool clockHot = false;
  double clockShown = 1, clockOpacity = 0;

  Set<String>? party;
  double partyZoom = 0;

  double _rnd(double a, double b) => a + _random.nextDouble() * (b - a);

  /// 자리 배치 화면과 같은 순서(시계 방향)로 둘러 세웁니다.
  void seat(
    List<(String uid, String characterId)> cast, {
    required bool corners,
  }) {
    puffs.clear();
    moods.clear();
    spot = -1;
    party = null;
    final count = cast.length, half = corners ? .5 : 0;
    final scale = count > 7
        ? .78
        : count > 6
        ? .82
        : .88;
    people = [
      for (final (i, (uid, characterId)) in cast.indexed)
        () {
          final angle = (i - half) / count * math.pi * 2;
          final at = Offset(-math.sin(angle) * 6.1, math.cos(angle) * 4.15);
          return RoomPerson(
            uid: uid,
            characterId: characterId,
            index: i,
            at: at,
            out: at / at.distance,
            scale: scale,
          )..blinkAt = 1 + i * .5;
        }(),
    ];
  }

  int indexOf(String? uid) => people.indexWhere((person) => person.uid == uid);

  void feel(int index, CharacterMood mood, double seconds) {
    if (index < 0 || index >= people.length || !people[index].here) return;
    moods.react(people[index].uid, mood, time, seconds: seconds);
  }

  void feelAll(CharacterMood mood, double seconds, {int except = -1}) {
    for (final person in people) {
      if (person.index != except) feel(person.index, mood, seconds);
    }
  }

  void hop(int index, [double height = .6]) {
    if (index < 0 || index >= people.length) return;
    people[index]
      ..hopAt = time
      ..hopHeight = height;
  }

  /// 밤과 낮을 바꿉니다. 잠들고 깨는 표정도 함께 바뀝니다.
  void setDay({required bool on, bool now = false}) {
    _dayTo = on ? 1 : 0;
    if (now || still) day = _dayTo;
    for (final person in people) {
      if (!person.here) continue;
      moods.hold(person.uid, on ? null : CharacterMood.sleepy);
      if (!on || now) continue;
      feel(
        person.index,
        const [
          CharacterMood.wow,
          CharacterMood.happy,
          CharacterMood.think,
        ][person.index % 3],
        1.6,
      );
      person
        ..hopAt = time + person.index * .05
        ..hopHeight = .25;
    }
  }

  void dress(int index, MafiaRole? role) {
    final person = people[index]..costume = role;
    if (role == null) return;
    person
      ..here = true
      ..gone = math.min(person.gone, .3)
      ..dressedAt = time;
    hop(index, .5);
    _puff(person.at - person.out * 1.2, 12, const Color(0xFFFFF3D0));
  }

  /// 탈락해서 분필 윤곽선만 남깁니다.
  void leave(int index, {bool now = false}) {
    if (index < 0) return;
    final person = people[index]..here = false;
    if (now) {
      person.gone = 1;
      return;
    }
    shake = .5;
    _puff(person.at, 16, const Color(0xFFD9D4E8));
  }

  /// 마지막 신분 공개를 위해 모두 다시 세웁니다.
  void bringBack() {
    for (final person in people) {
      person
        ..here = true
        ..costume = null;
      moods.hold(person.uid, null);
    }
  }

  void win(Set<String> winners) {
    party = winners;
    for (final person in people) {
      moods.hold(
        person.uid,
        winners.contains(person.uid) ? CharacterMood.laugh : CharacterMood.cry,
      );
    }
  }

  void _puff(Offset at, int count, Color color) {
    if (still) return;
    for (var i = 0; i < count; i++) {
      puffs.add(
        RoomPuff(
          at + Offset(_rnd(-.5, .5), _rnd(-.5, .5)),
          Offset(_rnd(-2.2, 2.2), _rnd(-2.2, 2.2)),
          _rnd(.4, .8),
          _rnd(.08, .2),
          color,
        ),
      );
    }
  }

  void advance(double dt) {
    time += dt;
    final gap = _dayTo - day;
    day += gap.sign * math.min(gap.abs(), dt * .42);
    spotGlow += ((spot >= 0 ? 1 : 0) - spotGlow) * math.min(1, dt * 6);
    final clock = this.clock;
    clockOpacity +=
        ((clock == null ? 0 : 1) - clockOpacity) * math.min(1, dt * 5);
    if (clock != null) {
      final rate = (clock - clockShown).abs() > .2 ? 6 : 2.2;
      clockShown += (clock - clockShown) * math.min(1, dt * rate);
    }
    final party = this.party;
    partyZoom +=
        ((party == null ? 0 : 1) - partyZoom) *
        (still ? 1 : math.min(1, dt * 2.4));
    for (final person in people) {
      person.gone +=
          ((person.here ? 0 : 1) - person.gone) * math.min(1, dt * 5);
      final lit =
          person.index == spot || (party?.contains(person.uid) ?? false);
      person.glow += ((lit ? 1 : 0) - person.glow) * math.min(1, dt * 9);
      if (time > person.blinkAt) {
        person
          ..blinkFrom = time
          ..blinkAt = time + 1.5 + _random.nextDouble() * 3;
      }
      if (!still &&
          (party?.contains(person.uid) ?? false) &&
          time - person.hopAt > .75 + person.index * .02) {
        hop(person.index, .55);
      }
    }
    for (final puff in puffs) {
      puff
        ..age += dt
        ..at += puff.velocity * dt;
    }
    puffs.removeWhere((puff) => puff.age >= puff.life);
    shake *= math.exp(-dt * 6);
  }

  late final confetti = [
    for (var i = 0; i < 110; i++)
      (
        color: MafiaColors.confetti[i % MafiaColors.confetti.length],
        x: _rnd(-9, 9),
        z: _rnd(-6, 6),
        from: _random.nextDouble(),
        speed: _rnd(.14, .24),
        angle: _rnd(0, 6),
        spin: _rnd(2, 6),
      ),
  ];
}
