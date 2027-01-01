import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';

/// 떠다니는 사람 한 명입니다. 화면이 읽는 값만 밖에 보입니다.
class LobbyFloater {
  LobbyFloater._({
    required this.player,
    required this.seed,
    required this.position,
    required double now,
  }) : _born = now,
       gray = player.offline ? 1 : 0,
       _nextBlink = now + 1 + seed * .3;

  LobbyPlayerView player;

  /// 사람마다 다른 박자를 주는 번호입니다.
  final int seed;

  /// 몸 가운데입니다(시안 px).
  Offset position;
  Offset velocity = Offset.zero;
  double rotation = 0;
  bool held = false;

  /// 회색 정도입니다(0 = 원래 색, 1 = 무채색).
  double gray;

  /// 방에서 나간 시각입니다. 있으면 사라지는 중입니다.
  double? _leftAt;
  double _spin = 0;
  double _born;
  double _poked = double.negativeInfinity;
  double _blinked = double.negativeInfinity;
  double _nextBlink;
  double _nextGaze = 0;
  Offset _gazeTarget = Offset.zero;
  Offset _gaze = Offset.zero;
  double _grip = 1;

  /// 잇달아 톡톡 친 횟수와 마지막으로 친 때, 화가 풀리는 때입니다.
  int _taps = 0;
  double _tappedAt = double.negativeInfinity;
  double _angryUntil = double.negativeInfinity;

  /// 마지막으로 무슨 일이 있던 때입니다. 오래 조용하면 좁니다.
  late double _calmSince = _born;
  double _bumpedAt = double.negativeInfinity;
  bool _napping = false;

  String get _key => player.id;

  bool get leaving => _leftAt != null;

  /// 잠깐 연결이 끊긴 사람입니다. 다시 연결되면 색이 돌아옵니다.
  bool get isGray => player.offline;
  double get _phase => seed * 1.37;
}

/// 한 프레임에 한 사람을 그리는 데 필요한 값입니다.
@immutable
class LobbyFloatPose {
  const LobbyFloatPose({
    required this.center,
    required this.rotation,
    required this.scaleX,
    required this.scaleY,
    required this.column,
    required this.row,
    required this.gray,
    this.mood,
    this.shake = Offset.zero,
  });

  /// 짓고 있는 표정입니다. 없으면 [column]·[row]의 평소 그림을 씁니다.
  final CharacterMood? mood;

  /// 떨리는 표정의 흔들림(몸 크기 비율)입니다.
  final Offset shake;

  final Offset center;
  final double rotation;
  final double scaleX;
  final double scaleY;

  /// 움직임 그림에서 쓸 칸입니다.
  final int column;
  final int row;
  final double gray;
}

/// 참가자 캐릭터가 물에 뜬 듯 떠다니는 자리를 계산합니다.
///
/// 그리기와 떨어진 순수 계산이라 테스트가 시간을 직접 흘려 확인할 수 있습니다.
/// 좌표는 태블릿 시안 px입니다.
class LobbyFloatField extends ChangeNotifier {
  final List<LobbyFloater> _floaters = <LobbyFloater>[];
  Size _size = Size.zero;
  List<Rect> _obstacles = const <Rect>[];
  double _now = 0;
  int _count = 0;
  String? _room;
  bool _settled = false;

  /// 움직임 줄이기가 켜져 있으면 스스로 흐르지 않습니다. 손으로는 옮길 수 있습니다.
  bool reduceMotion = false;

  LobbyFloater? _held;
  Offset _grabOffset = Offset.zero;
  Offset _pointer = Offset.zero;
  Offset _pointerVelocity = Offset.zero;

  /// 사라지는 중인 사람까지 모두입니다(그리기용).
  List<LobbyFloater> get floaters => List.unmodifiable(_floaters);

  /// 지금 방에 있는 사람입니다(이름표·터치용).
  Iterable<LobbyFloater> get present =>
      _floaters.where((floater) => !floater.leaving);
  bool get isHolding => _held != null;

  final CharacterMoods _moods = CharacterMoods();

  void _react(LobbyFloater floater, CharacterMood mood, double seconds) {
    floater
      .._calmSince = _now
      .._napping = false;
    _moods.react(floater._key, mood, _now, seconds: seconds);
  }

  /// 방에 생일인 사람이 들어왔습니다. 모두 함께 신이 납니다.
  void cheer(String playerId) {
    for (final floater in present) {
      if (floater.isGray) continue;
      final mine = floater._key == playerId;
      _react(
        floater,
        mine ? CharacterMood.star : CharacterMood.laugh,
        LobbyFloatSpec.cheerSeconds,
      );
    }
  }

  /// 움직이는 화면의 크기와 비켜 갈 자리를 정합니다.
  void configure({required Size size, required List<Rect> obstacles}) {
    _size = size;
    _obstacles = obstacles;
    if (!_settled && !size.isEmpty) _settle();
  }

  /// 처음 보일 때 겹치거나 버튼을 가린 채 시작하지 않게 자리를 잡아 둡니다.
  void _settle() {
    _settled = true;
    for (final floater in _floaters) {
      floater.position = _emptySpot(floater.seed);
    }
    if (reduceMotion) return;
    for (var t = 0.0; t < LobbyFloatSpec.settleSeconds; t += .025) {
      _now += .025;
      _move(.025);
    }
    for (final floater in _floaters) {
      floater._born = _now;
    }
  }

  /// 방에 있는 사람 목록과 맞춥니다.
  ///
  /// 방에서 나간 사람은 작아지며 사라집니다. 연결만 끊긴 사람은 목록에 남아
  /// 있으므로 회색으로 계속 떠다닙니다. 방이 바뀌면 앞 방의 사람을 모두 비웁니다.
  void sync(List<LobbyPlayerView> players, {required String room}) {
    if (_room != null && _room != room) {
      release();
      _floaters.clear();
      _moods.clear();
      _settled = false;
    }
    _room = room;
    final waiting = <String, LobbyPlayerView>{
      for (final player in players)
        if (!player.left) player.id: player,
    };
    for (final floater in _floaters) {
      final player = waiting.remove(floater.player.id);
      if (player == null) {
        if (identical(floater, _held)) release();
        floater._leftAt ??= _now;
        continue;
      }
      // 다시 들어왔거나 캐릭터를 바꾼 사람은 그 자리에서 다시 튀어나옵니다.
      if (floater.leaving ||
          floater.player.characterAsset != player.characterAsset) {
        floater._born = _now;
      }
      floater
        ..player = player
        .._leftAt = null;
    }
    for (final player in waiting.values) {
      _count += 1;
      _floaters.add(
        LobbyFloater._(
          player: player,
          seed: _count,
          position: _emptySpot(_count),
          now: _now,
        ),
      );
    }
    if (reduceMotion) dropLeaving();
    notifyListeners();
  }

  /// 사라지는 중인 사람을 바로 치웁니다. 화면이 가려져 사라지는 모습을 보여 줄
  /// 수 없을 때 씁니다.
  void dropLeaving() => _floaters.removeWhere((floater) => floater.leaving);

  /// 사람·버튼과 가장 먼 빈 곳입니다.
  Offset _emptySpot(int seed) {
    if (_size.isEmpty) return Offset.zero;
    const r = LobbyFloatSpec.edge;
    final width = math.max(0.0, _size.width - r * 2);
    final height = math.max(0.0, _size.height - r * 2 - LobbyFloatSpec.tagRoom);
    var best = _size.center(Offset.zero);
    var bestScore = double.negativeInfinity;
    for (var i = 0; i < 60; i++) {
      final point = Offset(
        r + ((i * .618 + seed * .37) % 1) * width,
        r + ((i * .7549 + seed * .21) % 1) * height,
      );
      var score = 400.0;
      for (final other in _floaters) {
        score = math.min(score, (other.position - point).distance);
      }
      if (_obstacles.any((rect) => _around(rect).contains(point))) {
        score -= 1000;
      }
      if (score > bestScore) {
        bestScore = score;
        best = point;
      }
    }
    return best;
  }

  /// 몸과 이름표가 [rect]를 가리지 않으려면 비워야 하는 넓이입니다.
  static Rect _around(Rect rect) => Rect.fromLTRB(
    rect.left - LobbyFloatSpec.body,
    rect.top - LobbyFloatSpec.body - LobbyFloatSpec.tagRoom,
    rect.right + LobbyFloatSpec.body,
    rect.bottom + LobbyFloatSpec.body,
  );

  /// 시간을 [seconds]만큼 흘립니다.
  void advance(double seconds) {
    if (_size.isEmpty) return;
    final dt = seconds.clamp(0.0, LobbyFloatSpec.maxStep);
    if (dt <= 0) return;
    _now += dt;
    // 세게 밀렸을 때도 버튼을 뚫고 지나가지 않게 반씩 나눠 계산합니다.
    _move(dt / 2);
    _move(dt / 2);
    _express(dt);
    _floaters.removeWhere((floater) {
      final left = floater._leftAt;
      return left != null && _now - left >= LobbyFloatSpec.leaveSeconds;
    });
    notifyListeners();
  }

  void _move(double dt) {
    for (final floater in _floaters) {
      if (floater.held) {
        _follow(floater, dt);
      } else if (!reduceMotion) {
        _drift(floater, dt);
      }
    }
  }

  void _follow(LobbyFloater floater, double dt) {
    const margin = LobbyFloatSpec.body * .6;
    final target = Offset(
      (_pointer.dx + _grabOffset.dx).clamp(
        margin,
        math.max(margin, _size.width - margin),
      ),
      (_pointer.dy + _grabOffset.dy).clamp(
        margin,
        math.max(margin, _size.height - margin),
      ),
    );
    final rate = 1 - math.exp(-dt * LobbyFloatSpec.followRate);
    final step = (target - floater.position) * rate;
    floater
      ..velocity = step / dt
      ..position += step
      .._spin = 0;
    final lean =
        (-floater.velocity.dx / 1400).clamp(-.5, .5) +
        (reduceMotion ? 0 : math.sin(_now * 9) * .05);
    floater.rotation += (lean - floater.rotation) * math.min(1, dt * 9);
    // 손가락이 멈춰 있으면 놓을 때 던져지지 않게 속도를 잊습니다.
    _pointerVelocity *= math.exp(-dt * 8);
  }

  void _drift(LobbyFloater floater, double dt) {
    final t = _now;
    final s = floater._phase;
    var ax =
        math.sin(t * .23 + s * 5) * LobbyFloatSpec.driftX +
        math.sin(t * .11 + s * 9) * LobbyFloatSpec.driftXSlow;
    var ay =
        math.cos(t * .19 + s * 7) * LobbyFloatSpec.driftY +
        math.sin(t * .31 + s * 3) * LobbyFloatSpec.driftYFast;

    for (final rect in _obstacles) {
      final away = _avoid(floater.position, _around(rect));
      ax += away.dx;
      ay += away.dy;
    }
    for (final other in _floaters) {
      if (identical(other, floater)) continue;
      final gap = floater.position - other.position;
      final distance = math.max(1.0, gap.distance);
      final overlap = LobbyFloatSpec.personal - distance;
      if (overlap <= 0) continue;
      if (overlap > LobbyFloatSpec.bumpOverlap &&
          other.velocity.distance > LobbyFloatSpec.bumpSpeed &&
          _now - floater._bumpedAt > LobbyFloatSpec.bumpGap) {
        floater._bumpedAt = _now;
        _react(floater, CharacterMood.wow, 1.4);
      }
      final force =
          overlap *
          (other.held ? LobbyFloatSpec.heldPush : LobbyFloatSpec.push);
      ax += gap.dx / distance * force;
      ay += gap.dy / distance * force;
    }
    const edge = LobbyFloatSpec.edge;
    final p = floater.position;
    if (p.dx < edge) ax += (edge - p.dx) * LobbyFloatSpec.edgePull;
    if (p.dx > _size.width - edge) {
      ax -= (p.dx - _size.width + edge) * LobbyFloatSpec.edgePull;
    }
    if (p.dy < edge) ay += (edge - p.dy) * LobbyFloatSpec.edgePull;
    final floor = _size.height - edge - LobbyFloatSpec.tagRoom;
    if (p.dy > floor) ay -= (p.dy - floor) * LobbyFloatSpec.edgePull;

    final drag = math.exp(
      -dt *
          (floater.velocity.distance > LobbyFloatSpec.fastSpeed
              ? LobbyFloatSpec.fastDrag
              : LobbyFloatSpec.calmDrag),
    );
    floater.velocity = (floater.velocity + Offset(ax, ay) * dt) * drag;
    floater.position += floater.velocity * dt;

    final lean =
        math.sin(t * .5 + s * 4) * .2 +
        (-floater.velocity.dx / 900).clamp(-.3, .3);
    floater._spin += (lean - floater.rotation) * 5 * dt;
    floater._spin *= math.exp(-dt * 1.5);
    floater.rotation += floater._spin * dt;
    if (floater.rotation.abs() > math.pi) {
      floater.rotation -= floater.rotation.sign * math.pi * 2;
    }
  }

  /// [zone] 안에 들어간 사람을 가장 가까운 바깥으로 밀어내는 힘입니다. 화면
  /// 밖으로 이어지는 쪽으로는 밀지 않습니다.
  Offset _avoid(Offset p, Rect zone) {
    if (!zone.contains(p)) return Offset.zero;
    const r = LobbyFloatSpec.body;
    final exits = <(double, Offset)>[
      if (zone.left >= r) (p.dx - zone.left, const Offset(-1, 0)),
      if (zone.right <= _size.width - r)
        (zone.right - p.dx, const Offset(1, 0)),
      if (zone.top >= r) (p.dy - zone.top, const Offset(0, -1)),
      if (zone.bottom <= _size.height - r)
        (zone.bottom - p.dy, const Offset(0, 1)),
    ];
    if (exits.isEmpty) return Offset.zero;
    final nearest = exits.reduce((a, b) => a.$1 <= b.$1 ? a : b);
    return nearest.$2 *
        (LobbyFloatSpec.avoidBase +
            LobbyFloatSpec.avoidSlope *
                math.min(LobbyFloatSpec.avoidDepth, nearest.$1));
  }

  /// 시선·눈 깜박임·색을 바꿉니다.
  void _express(double dt) {
    for (final floater in _floaters) {
      _nap(floater);
      final noise = math.sin(_now * 91.7 + floater.seed * 13);
      if (!reduceMotion) {
        if (_now >= floater._nextBlink) {
          floater
            .._blinked = _now
            .._nextBlink =
                _now +
                LobbyFloatSpec.blinkGapMin +
                (noise + 1) / 2 * LobbyFloatSpec.blinkGapRange;
        }
        if (_now >= floater._nextGaze) {
          // 사람처럼 한곳을 잠깐 보다가 다른 곳으로 눈을 옮깁니다.
          floater
            .._gazeTarget = Offset(
              math.sin(_now * 37.1 + floater.seed * 5),
              math.sin(_now * 53.3 + floater.seed * 11) * .7,
            )
            .._nextGaze =
                _now +
                LobbyFloatSpec.gazeHoldMin +
                (noise + 1) / 2 * LobbyFloatSpec.gazeHoldRange;
        }
      }
      final gazeRate = 1 - math.exp(-dt * LobbyFloatSpec.gazeRate);
      floater._gaze += (floater._gazeTarget - floater._gaze) * gazeRate;
      final target = floater.isGray ? 1.0 : 0.0;
      floater.gray = reduceMotion
          ? target
          : floater.gray +
                (target - floater.gray) *
                    (1 - math.exp(-dt * LobbyFloatSpec.grayRate));
      final grip = floater.held ? LobbyFloatSpec.heldScale : 1.0;
      floater._grip += (grip - floater._grip) * math.min(1, dt * 12);
    }
  }

  /// 오래 아무 일이 없으면 졸다가, 잠깐 뒤 기분 좋게 깹니다.
  void _nap(LobbyFloater floater) {
    if (floater.isGray || floater.held) {
      floater
        .._calmSince = _now
        .._napping = false;
    } else if (floater._napping) {
      if (_now - floater._calmSince > LobbyFloatSpec.napSeconds) {
        _react(floater, CharacterMood.happy, 1.6);
      }
    } else if (!reduceMotion &&
        _now - floater._calmSince >
            LobbyFloatSpec.calmSeconds + floater.seed % 8 * 9) {
      floater
        .._napping = true
        .._calmSince = _now;
    }
    _moods.hold(
      floater._key,
      floater.isGray || floater._napping ? CharacterMood.sleepy : null,
    );
  }

  LobbyFloatPose poseOf(LobbyFloater floater) {
    final mood = reduceMotion && !floater.isGray
        ? null
        : _moods.moodOf(floater._key, _now);
    final poke = (_now - floater._poked) / LobbyFloatSpec.pokeSeconds;
    final poked = poke >= 0 && poke < 1;
    final squash = poked && !reduceMotion
        ? math.sin(poke * math.pi * 3) *
              math.exp(-poke * 3) *
              LobbyFloatSpec.pokeSquash
        : 0.0;
    final scale = floater._grip * _popOf(floater);
    final bob = reduceMotion
        ? 0.0
        : math.sin(_now * 1.15 + floater._phase * 6) * LobbyFloatSpec.bob;
    final blinking =
        _now - floater._blinked < LobbyFloatSpec.blinkSeconds && !floater.held;
    final gaze = floater._gaze;
    final tremble = reduceMotion ? 0.0 : mood?.shake ?? 0;
    return LobbyFloatPose(
      mood: mood,
      shake: Offset(math.sin(_now * 71), math.cos(_now * 63) * .5) * tremble,
      center: floater.position + Offset(0, bob),
      rotation: floater.rotation,
      scaleX: scale * (1 + squash * .6),
      scaleY: scale * (1 - squash),
      column: ((gaze.dx + 1) / 2 * (LobbyFloatSpec.sheetColumns - 1))
          .round()
          .clamp(0, LobbyFloatSpec.sheetColumns - 1),
      row: floater.held || (poked && poke < LobbyFloatSpec.pokeArms)
          ? LobbyFloatSpec.rowArmsUp
          : blinking
          ? LobbyFloatSpec.rowBlink
          : gaze.dy < -LobbyFloatSpec.gazeRowSplit
          ? LobbyFloatSpec.rowUp
          : gaze.dy > LobbyFloatSpec.gazeRowSplit
          ? LobbyFloatSpec.rowDown
          : LobbyFloatSpec.rowFront,
      gray: floater.gray,
    );
  }

  /// 들어올 때 살짝 튕기며 커지고, 나갈 때 작아지는 크기입니다.
  double _popOf(LobbyFloater floater) {
    final left = floater._leftAt;
    if (left != null) {
      final gone = ((_now - left) / LobbyFloatSpec.leaveSeconds).clamp(
        0.0,
        1.0,
      );
      return 1 - gone * gone;
    }
    final p = (_now - floater._born) / LobbyFloatSpec.popSeconds;
    if (reduceMotion || p >= 1) return 1;
    if (p <= 0) return 0;
    return math.max(0, 1 - math.pow(2, -9 * p) * math.cos(p * 9));
  }

  /// 톡 치면 [point] 반대쪽으로 빙글 돌며 밀려납니다.
  void poke(LobbyFloater floater, Offset point) {
    var away = floater.position - point;
    if (away.distance < 6) {
      away = Offset(math.cos(_now * 7 + floater.seed), -.6);
    }
    final direction = away / away.distance;
    if (!floater.isGray) _tapped(floater);
    floater
      .._poked = _now
      ..velocity += direction * LobbyFloatSpec.tapPush
      .._spin += (direction.dx >= 0 ? -1 : 1) * LobbyFloatSpec.tapSpin;
    notifyListeners();
  }

  /// 톡톡 치면 놀라거나 웃다가, 자꾸 치면 화를 내고 어지러워합니다.
  void _tapped(LobbyFloater floater) {
    floater._taps = _now - floater._tappedAt < 3
        ? floater._taps + 1
        : _now < floater._angryUntil
        ? 5
        : 1;
    floater._tappedAt = _now;
    final n = floater._taps;
    const first = <CharacterMood>[
      CharacterMood.wow,
      CharacterMood.happy,
      CharacterMood.tease,
    ];
    final mood = floater._napping
        ? CharacterMood.wow
        : switch (n) {
            1 => first[((_now * 7).floor() + floater.seed) % first.length],
            < 4 => CharacterMood.laugh,
            4 => CharacterMood.focus,
            < 9 => CharacterMood.angry,
            < 12 => CharacterMood.dizzy,
            _ => CharacterMood.cry,
          };
    if (n >= 5) floater._angryUntil = _now + 5;
    _react(floater, mood, n >= 5 ? 4 : 1.8);
  }

  void grab(LobbyFloater floater, Offset point) {
    release();
    if (!floater.isGray) _react(floater, CharacterMood.scared, 60);
    _held = floater..held = true;
    _pointer = point;
    _pointerVelocity = Offset.zero;
    _grabOffset = floater.position - point;
    notifyListeners();
  }

  /// 잡은 손가락이 [seconds] 동안 [point]까지 움직였습니다.
  void drag(Offset point, double seconds) {
    if (_held == null) return;
    final velocity = (point - _pointer) / math.max(.008, seconds);
    _pointerVelocity += (velocity - _pointerVelocity) * .35;
    _pointer = point;
  }

  /// 놓으면 움직이던 쪽으로 던져집니다.
  void release() {
    final floater = _held;
    if (floater == null) return;
    const limit = LobbyFloatSpec.throwLimit;
    floater
      ..held = false
      ..velocity = Offset(
        _pointerVelocity.dx.clamp(-limit, limit),
        _pointerVelocity.dy.clamp(-limit, limit),
      )
      .._spin = (_pointerVelocity.dx / 260).clamp(-4, 4);
    final flung = _pointerVelocity.distance > LobbyFloatSpec.flingSpeed;
    if (!floater.isGray) {
      _react(
        floater,
        flung ? CharacterMood.dizzy : CharacterMood.happy,
        flung ? 2.6 : 1.4,
      );
    }
    _held = null;
    notifyListeners();
  }
}
