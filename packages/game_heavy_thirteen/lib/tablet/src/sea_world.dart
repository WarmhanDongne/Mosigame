// [sea_world.dart] 는 무거운 13 바다 무대의 움직임을 계산하는 파일이다.
//
// - [Class] : 짐꾼·돌·뗏목·물결의 지금 모습([SeaWorld])
//
// 규칙은 모르고 시키는 동작만 합니다. 좌표는 판 단위이며 가로 x, 세로 z, 높이 y입니다.
// 위에서 내려다보는 그림은 `sea_painter.dart`가 그립니다.
import 'dart:math' as math;
import 'dart:ui';

import 'package:game_heavy_thirteen/game_theme.dart';
import 'package:game_kit/characters/character_mood.dart';

/// 무대에서 나는 소리입니다.
enum SeaCue { hello, rise, stone, tilt, sink, surface, spit, land }

double clamp01(double value) => value.clamp(0.0, 1.0);
double mix(double a, double b, double t) => a + (b - a) * t;
double _smooth(double p) => p * p * (3 - 2 * p);

/// 돌 하나입니다. 무거울수록 큽니다.
class SeaStone {
  SeaStone(this.weight, {this.angle = 0});
  final int weight;

  /// 숫자가 바로 보이는 방향입니다. 놓은 사람의 맞은편에서 읽습니다.
  double angle;
  double x = 0, y = 0, z = 0;

  double get radius => .4 + weight * .04;
}

/// 짐꾼 하나입니다.
class SeaPorter {
  SeaPorter(this.index) : x = SeaWorld.porterX[index];
  final int index;
  final double x;

  /// 등에 쌓인 돌입니다. 좌표는 짐꾼 가운데에서 잰 거리입니다.
  final stones = <SeaStone>[];
  int sum = 0;
  double dip = 0, wobble = 0, sag = 0, sink = 0, list = 0, dive = 0, swirl = 0;
  double height = 0, tiltX = 0, tiltZ = 0;

  double get side => index == 2 ? -1 : 1;
}

/// 뗏목에 앉은 한 사람입니다.
class SeaSeat {
  SeaSeat({
    required this.uid,
    required this.characterId,
    required this.index,
    required this.at,
    required this.out,
    required this.trayAt,
    required this.scale,
  }) : phase = index * 1.37 + 2;

  final String uid;
  final String characterId;
  final int index;

  /// 뗏목 가운데입니다.
  final Offset at;

  /// 판 바깥쪽 방향입니다. 머리가 이쪽을 향합니다.
  final Offset out;

  /// 고른 돌을 올려 두는 받침 자리입니다.
  final Offset trayAt;
  final double scale;
  final double phase;

  double glow = 0, dive = 0, hopAt = -9, hopHeight = .6, sadAt = -9;
  double blinkAt = 1, blinkFrom = -9;

  /// 조개 덮개: 0이면 없고 1이면 다 덮였습니다. [lidLift]는 열리며 떠오른 정도입니다.
  double lid = 0, lidLift = 0;
  SeaStone? stone;
  int? chip;

  /// 이름표 가운데 자리(판 단위)와 각도입니다. 맞은편에서 바로 읽습니다.
  Offset get tagAt => at - out * 1.42;
  double get facing => math.atan2(out.dx, -out.dy);
}

class SeaDrop {
  SeaDrop(
    this.x,
    this.y,
    this.z,
    this.vx,
    this.vy,
    this.vz,
    this.life,
    this.r, {
    this.gravity = 12,
    this.bubble = false,
  });
  double x, y, z, vx, vy, vz, age = 0;
  final double life, r, gravity;
  final bool bubble;
}

class SeaWave {
  SeaWave(this.x, this.z, this.radius, this.grow);
  final double x, z, radius, grow;
  double age = 0;
}

class _Tween {
  _Tween(this.from, this.length, this.step, this.done);
  final double from, length;
  final void Function(double t) step;
  final VoidCallback? done;
}

class SeaWorld {
  SeaWorld({required this.onCue, int? seed}) : _random = math.Random(seed);

  static const porterX = [-4.4, 0.0, 4.4];
  static const porterScale = .84;
  static const seaLevel = -.55;

  final void Function(SeaCue cue, {double force}) onCue;
  final math.Random _random;

  late final porters = [for (var i = 0; i < 3; i++) SeaPorter(i)];
  List<SeaSeat> seats = const [];
  final drops = <SeaDrop>[];
  final waves = <SeaWave>[];

  /// 날아가는 돌입니다. 좌표는 판 단위입니다.
  final flying = <SeaStone>[];
  final moods = CharacterMoods();
  final _tweens = <_Tween>[];

  /// 움직임 줄이기 설정입니다. 연출을 건너뛰고 결과만 보여 줍니다.
  bool still = false;
  double time = 0, shake = 0;
  int turn = -1, winner = -1;
  double winAt = 0;

  bool get busy => _tweens.isNotEmpty;

  double _rnd(double a, double b) => a + _random.nextDouble() * (b - a);

  // =========================================================================
  // 자리
  // =========================================================================
  static const _cornerSeats = {
    4: [(7.0, 4.7), (-7.0, 4.7), (-7.0, -4.7), (7.0, -4.7)],
    5: [(4.0, 4.95), (-4.0, 4.95), (-8.25, -1.2), (0.0, -4.95), (8.25, -1.2)],
    6: [
      (3.6, 4.95),
      (-3.6, 4.95),
      (-8.25, 0.0),
      (-3.6, -4.95),
      (3.6, -4.95),
      (8.25, 0.0),
    ],
    7: [
      (3.2, 4.95),
      (-3.2, 4.95),
      (-8.25, 1.0),
      (-5.4, -4.9),
      (0.0, -4.95),
      (5.4, -4.9),
      (8.25, 1.0),
    ],
  };
  static const _sideSeats = {
    4: [(0.0, 4.95), (-8.25, 0.0), (0.0, -4.95), (8.25, 0.0)],
    5: [(0.0, 4.95), (-8.25, 1.2), (-4.0, -4.95), (4.0, -4.95), (8.25, 1.2)],
    6: [
      (0.0, 5.0),
      (-7.4, 4.5),
      (-7.4, -4.5),
      (0.0, -5.0),
      (7.4, -4.5),
      (7.4, 4.5),
    ],
    7: [
      (0.0, 4.95),
      (-5.4, 4.9),
      (-8.25, -1.0),
      (-3.2, -4.95),
      (3.2, -4.95),
      (8.25, -1.0),
      (5.4, 4.9),
    ],
  };

  /// 자리 배치 화면과 같은 순서(시계 방향)로 앉힙니다.
  void seat(
    List<(String uid, String characterId)> cast, {
    required bool corners,
  }) {
    _tweens.clear();
    flying.clear();
    drops.clear();
    waves.clear();
    moods.clear();
    turn = winner = -1;
    for (final porter in porters) {
      porter
        ..stones.clear()
        ..sum = 0
        ..sink = 0
        ..list = 0
        ..dip = 0
        ..wobble = 0
        ..dive = 0
        ..swirl = 0;
    }
    final count = cast.length;
    final spots = (corners ? _cornerSeats : _sideSeats)[count.clamp(4, 7)]!;
    seats = [
      for (var i = 0; i < count; i++)
        _seatAt(cast[i].$1, cast[i].$2, i, spots[i], count == 4 && corners),
    ];
  }

  SeaSeat _seatAt(
    String uid,
    String characterId,
    int index,
    (double, double) spot,
    bool diagonal,
  ) {
    final (x, z) = spot;
    final length = math.sqrt(x * x + z * z * 1.44);
    final side = x.abs() > 8;
    final out = diagonal
        ? Offset(x / length, z * 1.2 / length)
        : side
        ? Offset(x.sign, 0)
        : Offset(0, z.sign);
    final outer = x.abs() > 4.5 && x.abs() < 6;
    final shift = side
        ? Offset(0, (z < 0 || z == 0 ? 1 : -1) * 1.95)
        : Offset(
            (outer ? 1 : -1) *
                (x == 0 ? -1.0 : x.sign) *
                (diagonal ? 2.75 : 1.95),
            -out.dy * (diagonal ? .2 : .35),
          );
    return SeaSeat(
      uid: uid,
      characterId: characterId,
      index: index,
      at: Offset(x, z),
      out: out,
      trayAt: Offset(x, z) + shift,
      scale: .84 * (side ? .84 : 1),
    )..blinkAt = 1 + index * .5;
  }

  SeaSeat? seatOf(String? uid) {
    for (final seat in seats) {
      if (seat.uid == uid) return seat;
    }
    return null;
  }

  // =========================================================================
  // 돌이 쌓이는 자리
  // =========================================================================
  /// 짐꾼 등에서 [index]번째 돌의 자리입니다. 여섯을 두르고 일곱째는 가운데 위입니다.
  static (double, double, double) slot(int index) {
    final layer = index ~/ 7, spot = index % 7;
    if (spot == 6) return (0, layer * .62 + .3, 0);
    final angle =
        const [0, 3, 1, 4, 2, 5][spot] / 6 * math.pi * 2 + 1.05 + layer * .5;
    final radius = 1.16 - layer * .2;
    return (math.sin(angle) * radius, layer * .62, math.cos(angle) * radius);
  }

  void _rest(SeaStone stone, int index) {
    final (x, y, z) = slot(index);
    stone
      ..x = x * porterScale
      ..y = .35 + y + stone.radius * .7
      ..z = z * porterScale;
  }

  /// 이미 쌓인 채로 보여 줍니다(다시 접속했을 때).
  void preset(int porter, List<int> weights) {
    final target = porters[porter];
    target.stones
      ..clear()
      ..addAll([
        for (final (i, weight) in weights.indexed)
          SeaStone(weight, angle: i.isEven ? math.pi : 0),
      ]);
    for (final (i, stone) in target.stones.indexed) {
      _rest(stone, i);
    }
    target
      ..sum = weights.fold(0, (a, b) => a + b)
      ..sink = 0
      ..list = 0
      ..dive = 0;
  }

  // =========================================================================
  // 표정과 작은 동작
  // =========================================================================
  void feel(int index, CharacterMood mood, double seconds) {
    if (index < 0 || index >= seats.length) return;
    moods.react(seats[index].uid, mood, time, seconds: seconds);
  }

  void _others(int index, CharacterMood mood, double seconds) {
    for (final seat in seats) {
      if (seat.index != index) feel(seat.index, mood, seconds);
    }
  }

  void hop(int index, [double height = .5]) {
    if (index < 0 || index >= seats.length) return;
    seats[index]
      ..hopAt = time
      ..hopHeight = height;
  }

  void setTurn(int index) {
    turn = index;
    if (index >= 0) feel(index, CharacterMood.think, 2.4);
  }

  /// [length]초 동안 [step]을 부르고, 끝나면 [done]을 부릅니다.
  void _tween(
    double length,
    void Function(double t) step, [
    VoidCallback? done,
  ]) => _tweens.add(_Tween(time, still ? .01 : length, step, done));

  // =========================================================================
  // 시작: 모두 물속에서 하나씩 솟아오릅니다
  // =========================================================================
  void submerge() {
    for (final porter in porters) {
      porter.dive = 1;
    }
    for (final seat in seats) {
      seat.dive = 1;
    }
  }

  void risePorter(int index) {
    final porter = porters[index];
    _surface(
      porter.x,
      0,
      2.2 * porterScale,
      big: true,
      set: (v) => porter.dive = v,
      done: () => porter.wobble = .08,
    );
  }

  void riseSeat(int index) {
    final seat = seats[index];
    _surface(
      seat.at.dx,
      seat.at.dy,
      1.15,
      big: false,
      set: (v) => seat.dive = v,
      done: () {
        hop(index, .4);
        feel(index, CharacterMood.happy, 1.4);
      },
    );
  }

  void _surface(
    double x,
    double z,
    double radius, {
    required bool big,
    required void Function(double) set,
    required VoidCallback done,
  }) {
    var bubbles = 0;
    var out = false;
    _tween(
      .55,
      (p) {
        final step = (p * 5).floor();
        if (step <= bubbles) return;
        bubbles = step;
        _bubble(x, z, radius * .8, big ? 6 : 3);
        if (step == 2) waves.add(SeaWave(x, z, radius * .6, .9));
      },
      () {
        _tween(
          big ? 1.05 : .85,
          (p) {
            final late = (p - .62) / .38;
            final e = p < .62
                ? 1 - math.pow(1 - p / .62, 2.4).toDouble()
                : 1 + .13 * math.sin(late * math.pi) * (1 - late * .4);
            set(1 - e);
            if (out || e <= .72) return;
            out = true;
            _splash(x, z, radius, big ? 34 : 18);
            waves.add(SeaWave(x, z, radius, big ? 1.5 : 1.1));
            shake = math.max(shake, big ? .45 : .16);
            onCue(SeaCue.rise, force: big ? 1 : .5);
          },
          () {
            set(0);
            done();
          },
        );
      },
    );
  }

  /// 짐꾼이 고개를 까딱이며 인사합니다.
  void nudge(int index) {
    for (final seat in seats) {
      feel(seat.index, CharacterMood.wow, .9);
    }
    porters[index]
      ..dip = .35
      ..wobble = .12;
    _splash(porters[index].x, 0, 2.3, 10);
  }

  // =========================================================================
  // 고르기와 공개
  // =========================================================================
  void cover(int index) {
    final seat = seats[index]..lidLift = 0;
    feel(
      index,
      _random.nextBool() ? CharacterMood.smug : CharacterMood.happy,
      1.8,
    );
    _tween(
      .36,
      (p) => seat.lid = p < .7 ? p / .7 * 1.12 : mix(1.12, 1, (p - .7) / .3),
    );
    hop(index, .25);
  }

  void uncover(int index, int stone, int chip) {
    final seat = seats[index]
      ..chip = chip
      ..stone = (SeaStone(stone, angle: seats[index].facing)..y = -.2);
    if (seat.lid <= 0) return;
    _tween(.45, (p) {
      seat
        ..lidLift = p
        ..lid = math.max(.01, 1 - p);
    }, () => seat.lid = 0);
  }

  void clearPicks() {
    for (final seat in seats) {
      seat
        ..stone = null
        ..chip = null
        ..lid = 0;
    }
  }

  // =========================================================================
  // 놓기와 침몰
  // =========================================================================
  void _fly(
    SeaStone stone,
    (double, double, double) to,
    double length,
    double height,
    VoidCallback done,
  ) {
    final from = (stone.x, stone.y, stone.z);
    flying.add(stone);
    _tween(
      length,
      (p) {
        final e = _smooth(p);
        stone
          ..x = mix(from.$1, to.$1, e)
          ..y = mix(from.$2, to.$2, p) + height * 4 * p * (1 - p)
          ..z = mix(from.$3, to.$3, e);
      },
      () {
        flying.remove(stone);
        done();
      },
    );
  }

  void place(int index, int porter, int weight, VoidCallback done) {
    final seat = seats[index], target = porters[porter];
    final stone = SeaStone(weight, angle: seat.facing)
      ..x = seat.trayAt.dx
      ..y = -.2
      ..z = seat.trayAt.dy;
    seat
      ..stone = null
      ..chip = null;
    hop(index, .45);
    feel(index, weight >= 4 ? CharacterMood.focus : CharacterMood.happy, 1.4);
    final (x, y, z) = slot(target.stones.length);
    _fly(
      stone,
      (target.x + x * porterScale, .3 + y + stone.radius * .7, z * porterScale),
      .62,
      2.6,
      () {
        _rest(stone, target.stones.length);
        target
          ..stones.add(stone)
          ..dip = .1 + weight * .05
          ..wobble = .03 + weight * .012;
        shake = math.max(shake, .06 + weight * .035);
        _splash(target.x, 0, 2.3, 4 + weight * 2);
        onCue(SeaCue.stone, force: .6 + weight * .06);
        done();
      },
    );
  }

  /// 침몰: 기우뚱 → 물속으로 → 있던 돌이 하나씩 튀어나와 놓은 사람에게 → 방금 놓은 돌만
  /// 이고 떠오릅니다. 돌이 떨어질 때마다 [onStone]을 부릅니다.
  void burst(
    int porter,
    int index, {
    required VoidCallback onStone,
    required VoidCallback done,
  }) {
    final target = porters[porter], seat = seats[index];
    if (target.stones.isEmpty) return done();
    final keep = target.stones.removeLast();
    final old = target.stones.toList();
    target.stones
      ..clear()
      ..addAll([...old, keep]);
    target
      ..dip = .5
      ..wobble = .16;
    shake = .7;
    _splash(target.x, 0, 2.4 * porterScale, 16);
    seat.sadAt = time;
    feel(index, CharacterMood.scared, 2.2);
    _others(index, CharacterMood.wow, 2.2);
    onCue(SeaCue.tilt);

    void rise() {
      _rest(keep, 0);
      target.stones
        ..clear()
        ..add(keep);
      target.list = -.25;
      onCue(SeaCue.surface);
      var up = false;
      _tween(
        .75,
        (p) {
          target
            ..sink = math.pow(1 - p, 3).toDouble()
            ..list = -.25 * (1 - p)
            ..swirl = 1 - p;
          if (up || p <= .3) return;
          up = true;
          _splash(target.x, 0, 2.2 * porterScale, 30);
          waves.add(SeaWave(target.x, 0, 2.2 * porterScale, 1.5));
          shake = math.max(shake, .4);
        },
        () {
          target
            ..sink = 0
            ..list = 0
            ..swirl = 0
            ..dip = .35
            ..wobble = .1;
          done();
        },
      );
    }

    void spit() {
      if (old.isEmpty) return _tween(.3, (_) {}, rise);
      var left = old.length;
      for (final (k, stone) in old.indexed) {
        _tween(.05 + k * .24, (_) {}, () {
          stone
            ..x = target.x
            ..y = -.7
            ..z = 0;
          _splash(target.x, 0, .5, 9);
          waves.add(SeaWave(target.x, 0, .7, 1));
          onCue(SeaCue.spit);
          _fly(stone, (seat.at.dx, .4, seat.at.dy), .72, 3.4, () {
            feel(index, CharacterMood.cry, 2.2);
            if (k == 0) _others(index, CharacterMood.laugh, 2);
            seat.sadAt = time;
            hop(index, .3);
            shake = math.max(shake, .22);
            _splash(seat.at.dx, seat.at.dy, 1.1, 5);
            onCue(SeaCue.land);
            onStone();
            if (--left == 0) _tween(.25, (_) {}, rise);
          });
        });
      }
    }

    _tween(
      .75,
      (p) {
        target
          ..list = .35 * p * p + math.sin(p * math.pi * 3) * .07 * (1 - p)
          ..sink = .07 * p;
      },
      () {
        onCue(SeaCue.sink);
        shake = math.max(shake, .8);
        _splash(target.x, 0, 2.3 * porterScale, 34);
        waves.add(SeaWave(target.x, 0, 2.3 * porterScale, 1.6));
        var bubbles = 0;
        _tween(
          1.25,
          (p) {
            target
              ..list = .35 + .65 * math.min(1, p * 1.5)
              ..sink = .07 + .93 * _smooth(p)
              ..swirl = clamp01(p * 1.6 - .35);
            final step = (p * 14).floor();
            if (step <= bubbles) return;
            bubbles = step;
            _bubble(target.x, 0, 1.9 * porterScale, 5);
            if (step == 5 || step == 9) {
              waves.add(SeaWave(target.x, 0, 1.5 * porterScale, 1.3));
            }
          },
          () {
            target.stones
              ..clear()
              ..add(keep);
            _bubble(target.x, 0, 1.9 * porterScale, 10);
            _tween(.45, (_) {}, spit);
          },
        );
      },
    );
  }

  void win(int index) {
    for (final seat in seats) {
      final mood = seat.index == index
          ? CharacterMood.laugh
          : CharacterMood.sad;
      moods.hold(seat.uid, mood);
      feel(seat.index, mood, .1);
    }
    winner = index;
    winAt = time;
  }

  /// 이긴 사람에게 다가간 정도(0~1)입니다.
  double get winZoom {
    if (winner < 0) return 0;
    if (still) return 1;
    final p = clamp01((time - winAt - .15) / 1.15);
    return p < .5 ? 4 * p * p * p : 1 - math.pow(-2 * p + 2, 3) / 2;
  }

  // =========================================================================
  // 물보라
  // =========================================================================
  void _splash(double x, double z, double radius, int count) {
    if (still) return;
    for (var i = 0; i < count; i++) {
      final a = _rnd(0, 7);
      drops.add(
        SeaDrop(
          x + math.sin(a) * radius,
          -.4,
          z + math.cos(a) * radius,
          math.sin(a) * _rnd(.6, 2),
          _rnd(2.4, 4.6),
          math.cos(a) * _rnd(.6, 2),
          _rnd(.45, .8),
          _rnd(.05, .12),
        ),
      );
    }
  }

  void _bubble(double x, double z, double radius, int count) {
    if (still) return;
    for (var i = 0; i < count; i++) {
      final a = _rnd(0, 7), l = math.sqrt(_random.nextDouble()) * radius;
      drops.add(
        SeaDrop(
          x + math.sin(a) * l,
          -.5,
          z + math.cos(a) * l,
          0,
          .9,
          0,
          _rnd(.35, .8),
          _rnd(.07, .2),
          gravity: 1.5,
          bubble: true,
        ),
      );
    }
  }

  // =========================================================================
  // 한 프레임
  // =========================================================================
  void advance(double dt) {
    time += dt;
    for (final tween in _tweens.toList()) {
      final t = clamp01((time - tween.from) / tween.length);
      tween.step(t);
      if (t >= 1) {
        _tweens.remove(tween);
        tween.done?.call();
      }
    }
    double sway(double speed, double phase, double size) =>
        still ? 0 : math.sin(time * speed + phase) * size;
    for (final porter in porters) {
      final i = porter.index;
      porter
        ..dip *= math.exp(-dt * 3.2)
        ..wobble *= math.exp(-dt * 2.6)
        ..sag +=
            (math.min(13, porter.sum) * .02 - porter.sag) * math.min(1, dt * 5)
        ..height =
            sway(1.25, i * 2.1, .05) -
            porter.dip * .5 -
            porter.sag -
            porter.sink * 3.6 -
            porter.dive * 3.8
        ..tiltX =
            -porter.list * .42 +
            math.sin(time * 13) * porter.wobble +
            sway(.9, i.toDouble(), .012)
        ..tiltZ =
            -porter.side * porter.list * .62 +
            math.cos(time * 11 + i) * porter.wobble +
            sway(.8, i * 2 + math.pi / 2, .012);
    }
    for (final seat in seats) {
      final on = winner < 0 ? seat.index == turn : seat.index == winner;
      seat.glow += ((on ? 1 : 0) - seat.glow) * math.min(1, dt * 9);
      if (time > seat.blinkAt) {
        seat
          ..blinkFrom = time
          ..blinkAt = time + 1.5 + _random.nextDouble() * 3;
      }
      if (seat.index == winner && !still) {
        final since = math.max(0, time - winAt - .2);
        seat
          ..hopAt = winAt + .2 + (since / .95).floor() * .95
          ..hopHeight = .6;
      }
    }
    for (final drop in drops) {
      drop
        ..age += dt
        ..vy -= drop.gravity * dt
        ..x += drop.vx * dt
        ..y += drop.vy * dt
        ..z += drop.vz * dt;
    }
    drops.removeWhere((drop) => drop.age >= drop.life);
    for (final wave in waves) {
      wave.age += dt;
    }
    waves.removeWhere((wave) => wave.age >= 1.3);
    shake *= math.exp(-dt * 5);
  }

  /// 승리 꽃가루입니다(고정된 배열이라 매 프레임 새로 만들지 않습니다).
  late final confetti = [
    for (var i = 0; i < 110; i++)
      (
        color: HeavyColors.confetti[i % HeavyColors.confetti.length],
        x: _rnd(-5, 5),
        z: _rnd(-3.6, 3.6),
        from: _random.nextDouble(),
        speed: _rnd(.16, .28),
        angle: _rnd(0, 6),
        spin: _rnd(2, 6),
      ),
  ];
}
