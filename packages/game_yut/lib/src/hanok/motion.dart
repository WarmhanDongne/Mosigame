import 'dart:math' as math;

import 'package:game_yut/src/rules.dart';

/// 한옥 마당 윷놀이의 좌표와 던지기 안무입니다.
///
/// 물리 계산이 아니라 시간에 대한 함수라서, 같은 씨앗이면 언제 어디서 그려도
/// 똑같이 움직입니다. 단위는 마당 좌표(윷 하나 길이 2.9)입니다.
const _tau = math.pi * 2;

double mix(double a, double b, double u) => a + (b - a) * u;
double clamp01(double v) => v < 0
    ? 0
    : v > 1
    ? 1
    : v;
double smooth(double u) {
  final v = clamp01(u);
  return v * v * (3 - 2 * v);
}

/// 키프레임 [시각, 값] 사이를 되튐 없이 잇습니다(단조 3차 보간).
double curve(List<(double, double)> k, double t) {
  final n = k.length;
  if (t <= k.first.$1) return k.first.$2;
  if (t >= k.last.$1) return k.last.$2;
  var i = 0;
  while (t > k[i + 1].$1) {
    i++;
  }
  double d(int j) => (k[j + 1].$2 - k[j].$2) / (k[j + 1].$1 - k[j].$1);
  double m(int j) {
    if (j == 0) return d(0);
    if (j == n - 1) return d(n - 2);
    final a = d(j - 1), b = d(j);
    return a * b <= 0 ? 0 : 2 * a * b / (a + b);
  }

  final h = k[i + 1].$1 - k[i].$1, u = (t - k[i].$1) / h, u2 = u * u;
  final u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * k[i].$2 +
      (u3 - 2 * u2 + u) * h * m(i) +
      (3 * u2 - 2 * u3) * k[i + 1].$2 +
      (u3 - u2) * h * m(i + 1);
}

/// 마당의 점입니다. x는 오른쪽, y는 위(하늘), z는 아래쪽 자리 방향입니다.
class V3 {
  const V3(this.x, this.y, this.z);
  final double x, y, z;
  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(dot(this));
  V3 get unit {
    final l = length;
    return l == 0 ? this : this * (1 / l);
  }
}

/// 회전 행렬입니다. 물체의 x·y·z 축이 가리키는 방향을 담습니다.
class Rot {
  const Rot(this.x, this.y, this.z);
  final V3 x, y, z;

  factory Rot.axisX(double a) {
    final c = math.cos(a), s = math.sin(a);
    return Rot(const V3(1, 0, 0), V3(0, c, s), V3(0, -s, c));
  }
  factory Rot.axisY(double a) {
    final c = math.cos(a), s = math.sin(a);
    return Rot(V3(c, 0, -s), const V3(0, 1, 0), V3(s, 0, c));
  }
  factory Rot.axisZ(double a) {
    final c = math.cos(a), s = math.sin(a);
    return Rot(V3(c, s, 0), V3(-s, c, 0), const V3(0, 0, 1));
  }
  V3 apply(V3 p) => x * p.x + y * p.y + z * p.z;
  Rot operator *(Rot o) => Rot(apply(o.x), apply(o.y), apply(o.z));
}

/// 윷판 칸과 네 자리의 위치입니다.
abstract final class YardMap {
  static const halfX = 5.0;
  static const halfZ = 3.2;

  /// 팀 색 띠가 시작하는 마당 끝입니다.
  static const edgeX = 6.76;
  static const edgeZ = 4.42;

  /// 변 번호: 0 오른쪽, 1 아래, 2 왼쪽, 3 위. 값은 가운데에서 그 변을 향한 방향입니다.
  static const directions = [(1.0, 0.0), (0.0, 1.0), (-1.0, 0.0), (0.0, -1.0)];

  /// 자리 배치 화면(면 자리)과 같은 순서로 자리 번호를 변에 맞춥니다.
  static List<int> sidesFor(int players) => switch (players) {
    2 => const [3, 1],
    3 => const [0, 1, 2],
    _ => const [3, 0, 1, 2],
  };

  static const big = {0, 5, 10, 15, 22};

  static final List<(double, double)> _nodes = [
    for (final point in YutBoard.nodes(lo: 0, hi: 1))
      (mix(-halfX, halfX, point.dx), mix(-halfZ, halfZ, point.dy)),
  ];

  static (double, double) node(int n) => _nodes[n.clamp(0, 28)];

  /// 자리 번호가 앉는 방향입니다. 0 오른쪽부터 시계 방향으로 45°씩이며, 짝수는 변,
  /// 홀수는 모서리입니다. 자리 배치 화면과 같은 순서입니다.
  static List<int> spotsFor(int players, {required bool corners}) =>
      switch ((players, corners)) {
        (2, true) => const [4, 0],
        (2, false) => const [6, 2],
        (3, true) => const [6, 1, 3],
        (3, false) => const [0, 2, 4],
        (_, true) => const [5, 7, 1, 3],
        (_, false) => const [6, 0, 2, 4],
      };

  /// 그 방향에서 윷이 날아오는 변입니다.
  static int sideOfSpot(int spot) => ((spot + 1) ~/ 2) % 4;

  /// 변 [side]의 앞쪽(0)·뒤쪽(1) 절반이 누구 자리인지 찾습니다.
  static int seatOfHalf(List<int> spots, int side, int half) {
    final at = side * 2 + (half == 0 ? .5 : -.5);
    var best = 0;
    var near = double.infinity;
    for (final (seat, spot) in spots.indexed) {
      final d = ((spot - at) % 8 + 8) % 8, gap = math.min(d, 8 - d);
      if (gap < near - .01) {
        near = gap;
        best = seat;
      }
    }
    return best;
  }

  /// 아직 판에 나가지 않은 말이 기다리는 곳입니다. [count]는 함께 기다리는 말의 수입니다.
  static (double, double) waiting(int spot, int index, [int count = 2]) {
    if (spot.isEven) {
      final along = (index - (count - 1) / 2) * 1.02;
      return switch (spot ~/ 2) {
        0 => (6.33, along),
        1 => (-along, 4.0),
        2 => (-6.33, -along),
        _ => (along, -4.0),
      };
    }
    final x = spot == 1 || spot == 7 ? 6.33 : -6.33;
    final down = spot == 1 || spot == 3 ? 1.0 : -1.0;
    return (x, down * (3.87 - index * 1.0));
  }
}

/// 캐릭터 말의 치수입니다.
abstract final class YardPieceSpec {
  /// 판 좌표 1을 캐릭터 그림 좌표 1로 바꾸는 비율입니다. 캐릭터 키가 약 1입니다.
  static const artScale = .34;

  /// 자리에서 기다리는 말은 줄여 이름표·화면 끝과 겹치지 않게 합니다.
  static const waiting = .78;

  /// 옆 칸의 말과 닿을 때 줄이는 한도입니다.
  static const tight = .7;

  /// 크기 1인 말이 차지하는 반지름입니다.
  static const reach = .53;

  /// 업은 말 [count]개가 한 칸에 모일 때의 크기입니다.
  static double stacked(int count) => count > 2
      ? .68
      : count > 1
      ? .8
      : 1;

  /// 업은 말의 자리입니다. 둘은 나란히, 셋은 삼각, 넷은 두 줄로 섭니다.
  static (double, double) stackAt(int index, int count) => switch (count) {
    < 2 => (0, 0),
    2 => (index == 0 ? -.42 : .42, 0),
    3 => const [(0.0, -.36), (-.37, .36), (.37, .36)][index % 3],
    _ => (index.isOdd ? .37 : -.37, index > 1 ? .36 : -.36),
  };

  /// 이긴 캐릭터의 크기입니다.
  static const winScale = 3.0;
}

/// 윷 하나의 모양입니다. 길이 방향이 x, 평평한 면이 +y입니다.
abstract final class StickShape {
  static const length = 2.9;
  static const _r = .36;

  static double radius(double s) {
    final a = s.abs();
    var r = _r * (1 - .2 * math.pow(a, 2.4));
    if (a > .93) {
      r *= math.sqrt(math.max(0, 1 - math.pow((a - .93) / .07, 2)));
    }
    return r;
  }

  static V3 shell(double s, double v) {
    final r = radius(s), a = v * math.pi;
    return V3(s * length / 2, .1 - math.sin(a) * r * .86, math.cos(a) * r);
  }

  static V3 flat(double s, double v) {
    final r = radius(s), c = v * 2 - 1;
    return V3(
      s * length / 2,
      .1 + .044 * (1 - c * c * c * c) * (r / _r),
      c * r,
    );
  }

  static final List<V3> _probe = [
    for (final s in const [-.99, -.86, 0.0, .86, .99]) ...[
      for (var j = 0; j <= 8; j++) shell(s, j / 8),
      V3(s * length / 2, .142, 0),
    ],
  ];

  /// 어떤 각도든 바닥을 뚫지 않도록, 가운데에서 가장 낮은 점까지의 거리입니다.
  static double clearance(Rot rot) {
    var low = 9.0;
    for (final p in _probe) {
      final y = rot.x.y * p.x + rot.y.y * p.y + rot.z.y * p.z;
      if (y < low) low = y;
    }
    return -low;
  }
}

class ThrowHit {
  const ThrowHit(this.time, this.stick, this.x, this.z, this.force);
  final double time;
  final int stick;
  final double x, z, force;
}

class _StickPlan {
  _StickPlan({
    required this.flat,
    required this.from,
    required this.hit,
    required this.bounces,
    required this.fallAt,
    required this.last,
    required this.rest,
    required this.spin,
    required this.flip,
    required this.yaw,
    required this.landX,
    required this.landZ,
    required this.sign,
    required this.slide,
  });
  final bool flat;
  final int from;

  /// 처음 닿는 때와 두 번 더 튀는 때입니다.
  final List<double> hit;
  final List<(double, double)> bounces;
  final double fallAt;
  final bool last;
  final double rest;
  final List<(double, double)> spin, flip, yaw;
  final double landX, landZ, sign;
  final List<(double, double)> slide;
}

class StickPose {
  const StickPose(this.position, this.rotation, this.height);
  final V3 position;
  final Rot rotation;
  final double height;
}

/// 한 번 던진 윷 네 개의 움직임 전체입니다.
class YutThrow {
  YutThrow._({
    required this._sticks,
    required this.hits,
    required this.settle,
    required this.row,
    required this.count,
    required this.word,
    required this.together,
    required this.paired,
    required this.fallen,
    required this.apex,
    required this.seed,
  });

  static const rise = .62;
  static const hang = 1.18;

  /// 결과를 읽을 수 있게 나란히 멈춘 뒤 더 보여 주는 시간입니다.
  static const readTime = .9;

  final List<_StickPlan> _sticks;
  final List<ThrowHit> hits;
  final double settle;
  final List<int> row;
  final Map<int, double> count;

  /// 결과 글자가 찍히는 때입니다.
  final double word;

  /// 한 사람이 네 개를 함께 던졌는지(일반), 네 사람이 하나씩 던졌는지(전략)입니다.
  final bool together;
  final bool paired;
  final bool fallen;
  final double apex;
  final int seed;

  double get end => word + readTime;

  /// 윷이 처음 바닥에 닿는 때입니다.
  double landsAt(int stick) => _sticks[stick].hit[0];
  double restAngle(int stick) => _sticks[stick].rest;

  /// [flats]는 윷마다 평평한 뒷면이 위로 나왔는지, [from]은 윷마다 날아오는 변입니다.
  factory YutThrow({
    required List<bool> flats,
    required List<int> from,
    required int seed,
    bool fallen = false,
    List<int>? row,
  }) {
    final random = math.Random(seed);
    double r() => random.nextDouble();
    final together = from.toSet().length == 1;
    const spots = [
      (-1.95, -1.15, .38),
      (1.75, -1.5, -.22),
      (1.95, 1.15, .46),
      (-1.6, 1.45, -.3),
    ];
    final turn = random.nextInt(4);
    final order = [0, 1, 2, 3]..shuffle(random);
    final hits = <ThrowHit>[];
    final sticks = <_StickPlan>[];
    for (var i = 0; i < 4; i++) {
      final o = order.indexOf(i), last = o == 3 && !fallen;
      final spot = spots[(i + turn) % 4];
      final dir = YardMap.directions[from[i]];
      final t0 = 1.66 + o * .075 + (last ? .06 : 0);
      final bounces = last
          ? [(.36, 1.05), (.2, .24), (.1, .05)]
          : fallen
          ? [(.34, 1.25 + r() * .4), (.42, .9), (.5, .5)]
          : [(.32, .85 + r() * .3), (.19, .24), (.1, .06)];
      final t1 = t0 + bounces[0].$1, t2 = t1 + bounces[1].$1;
      final t3 = t2 + bounces[2].$1;
      final sign = r() < .5 ? -1.0 : 1.0;
      final spin = [
        (0.0, 6.0),
        (rise, 1.95),
        (hang, 1.5),
        (t0, .72),
        (t1, last ? .27 : .14),
        if (last) ...[(t2, .245), (t2 + .2, .225)],
      ];
      final fallAt = last ? t2 + .34 : t2;
      spin.add((fallAt, 0));
      final flip = [
        (0.0, sign * 1.25),
        (rise, sign * .42),
        (hang, sign * .2),
        (t0, sign * .055),
        (t1, -sign * .03),
        (t2, sign * .009),
        (t3, 0.0),
      ];
      final yaw0 =
          math.atan2(-dir.$2, dir.$1) + (together ? (i - 1.5) * .3 : 0);
      var rest = spot.$3 + (r() - .5) * .24;
      rest += ((yaw0 - 2.6 - rest) / math.pi).roundToDouble() * math.pi;
      final yaw = [
        (0.0, yaw0 + 2.2),
        (rise, yaw0 + .5),
        (hang, yaw0 - 1.5),
        (t0, rest + .35),
        (t1, rest + .08),
        (t2, rest),
      ];
      double landX, landZ;
      List<(double, double)> slide;
      if (fallen) {
        // 낙: 던진 사람 맞은편 마당 끝에 떨어져 띠를 넘어 화면 밖으로 나갑니다.
        final reach = dir.$1 != 0 ? 5.2 : 3.4;
        final spread = (i - 1.5) * (dir.$1 != 0 ? 1.5 : 2.1);
        landX = -dir.$1 * reach + dir.$2 * spread;
        landZ = -dir.$2 * reach + dir.$1 * spread;
        slide = [(t0, .9), (t1, 1.45), (t2, 2.15), (t3, 3.1)];
      } else {
        landX = spot.$1 - (together ? dir.$1 * .45 : 0) + (r() - .5) * .24;
        landZ = spot.$2 * .94 - (together ? dir.$2 * .12 : 0) + (r() - .5) * .2;
        slide = [(t0, .86), (t1, .97), (t2, 1)];
      }
      hits.addAll([
        ThrowHit(t0, i, landX * slide[0].$2, landZ * slide[0].$2, .27),
        ThrowHit(t1, i, landX * slide[1].$2, landZ * slide[1].$2, .12),
        if (!fallen) ThrowHit(t2, i, landX, landZ, .035),
        if (last) ThrowHit(fallAt, i, landX, landZ, .07),
      ]);
      sticks.add(
        _StickPlan(
          flat: flats[i],
          from: from[i],
          hit: [t0, t1, t2],
          bounces: bounces,
          fallAt: fallAt,
          last: last,
          rest: rest,
          spin: spin,
          flip: flip,
          yaw: yaw,
          landX: landX,
          landZ: landZ,
          sign: sign,
          slide: slide,
        ),
      );
    }
    hits.sort((a, b) => a.time.compareTo(b.time));
    final settle = sticks.map((s) => s.fallAt).reduce(math.max) + .42;
    final line =
        row ??
        ([0, 1, 2, 3]
          ..sort((a, b) => sticks[a].landX.compareTo(sticks[b].landX)));
    final count = <int, double>{};
    for (final i in line) {
      if (flats[i]) count[i] = settle + .42 + .13 * count.length;
    }
    return YutThrow._(
      sticks: sticks,
      hits: hits,
      settle: settle,
      row: line,
      count: count,
      word: fallen
          ? sticks.map((s) => s.hit[1]).reduce(math.min)
          : settle + .52 + .13 * math.max(count.length, 1),
      together: together,
      paired: row != null,
      fallen: fallen,
      apex: 6.2,
      seed: seed,
    );
  }

  (double, double) shakeAt(double t) {
    var x = 0.0, z = 0.0;
    for (final h in hits) {
      final a = t - h.time;
      if (a <= 0 || a >= .4) continue;
      final k = h.force * .55 * math.exp(-11 * a);
      x += k * math.sin(a * 70 + h.stick);
      z += k * math.cos(a * 62 + h.stick * 2);
    }
    return (x, z);
  }

  StickPose pose(int i, double t) {
    final s = _sticks[i], d = YardMap.directions[s.from];
    final lateral = together ? (i - 1.5) * .62 : 0.0;
    final started = clamp01((t - (together ? i * .03 : 0)) / rise);
    final uA = 1 - math.pow(1 - started, 3).toDouble();
    final ring =
        (together ? i * _tau / 4 + .5 : math.atan2(d.$2, d.$1)) -
        2.9 * smooth((t - .15) / 1.45);
    final radius = 1.12 + .12 * math.sin(t * 5 + i);
    final pull = together ? 1.5 * (1 - smooth(t / 1.3)) : 0.0;
    var x = mix(
      d.$1 * 9.6 + d.$2 * lateral,
      math.cos(ring) * radius + d.$1 * pull,
      uA,
    );
    var z = mix(
      d.$2 * 7.4 + d.$1 * lateral,
      math.sin(ring) * radius + d.$2 * pull,
      uA,
    );
    final t0 = s.hit[0];
    final c = smooth((t - hang + .1) / (t0 - hang + .1));
    final slide = curve(s.slide, t);
    x = mix(x, s.landX * slide, c);
    z = mix(z, s.landZ * slide, c);
    final lift = apex + (i.isOdd ? .35 : -.35);
    double h;
    if (t < rise) {
      h = mix(2.2, lift, 1 - math.pow(1 - math.max(0, t) / rise, 2).toDouble());
    } else if (t < hang) {
      h = lift + .28 * math.sin((t - rise) / (hang - rise) * math.pi);
    } else if (t < t0) {
      h = lift * (1 - math.pow((t - hang) / (t0 - hang), 1.8).toDouble());
    } else {
      h = 0;
      var from = t0;
      for (final (length, top) in s.bounces) {
        if (t >= from && t < from + length) {
          final u = (t - from) / length;
          h = 4 * top * u * (1 - u);
        }
        from += length;
      }
    }
    var roll = (s.flat ? 0 : math.pi) - s.sign * curve(s.spin, t) * _tau;
    var pitch = curve(s.flip, t) * _tau;
    var yaw = curve(s.yaw, t);
    if (s.last && t > s.hit[1] && t < s.fallAt) {
      final a = t - s.hit[1];
      roll += math.sin(a * 26) * .09 * math.exp(-a * 2);
    }
    final a = t - s.fallAt;
    if (a > 0 && !fallen) {
      if (s.flat) {
        roll += s.sign * .5 * math.exp(-6 * a) * math.sin(a * 19);
      } else {
        pitch += .05 * math.exp(-11 * a) * math.sin(a * 42);
      }
    }
    if (fallen && t > t0) {
      roll += s.sign * (t - t0) * 9;
      pitch += s.sign * (t - t0) * 3;
    }
    // 네 개를 나란히 세워 결과를 한눈에 보여 줍니다.
    final line = fallen ? 0.0 : smooth((t - settle) / .36);
    if (line > 0) {
      final p = row.indexOf(i);
      final gap = paired ? .3 : 0.0;
      x = mix(x, (p - 1.5) * 1.02 + (p < 2 ? -gap : gap), line);
      z = mix(z, 0, line);
      final up =
          math.pi / 2 +
          ((yaw - math.pi / 2) / math.pi).roundToDouble() * math.pi;
      yaw = mix(yaw, up, line);
      h += math.sin(line * math.pi) * .5;
      final counted = count[i];
      if (counted != null) {
        final v = clamp01((t - counted) / .24);
        h += 4 * .62 * v * (1 - v);
      }
    }
    final rotation = Rot.axisY(yaw) * Rot.axisZ(pitch) * Rot.axisX(roll);
    return StickPose(
      V3(x, StickShape.clearance(rotation) + h + .03, z),
      rotation,
      h,
    );
  }
}
