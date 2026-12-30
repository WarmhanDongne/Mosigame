import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/view.dart';

/// 판 위의 말 하나가 지금 있는 곳과 가려는 곳입니다.
class YardPiece {
  YardPiece(this.owner, this.id, this.position) : target = position;
  final String owner;
  final int id;
  V3 position;
  V3 target;
  _Flight? _flight;

  /// 지금 크기와 가려는 크기입니다. 업히거나 기다리거나 옆 말과 닿으면 줄어듭니다.
  double size = 1;
  double targetSize = 1;

  /// 시작 장면에서 아직 나오지 않았거나, 판을 다 돌아 나간 말은 그리지 않습니다.
  bool hidden = false;
  bool gone = false;

  /// 판을 다 돈 말이 사라지기 시작하는 때입니다. 아니면 -1입니다.
  double leaveAt = -1;
  double joyAt = -9;
  int joys = 0;

  /// 제자리에서 뛴 높이(0~1)입니다.
  double jump(double clock) {
    final t = clock - joyAt;
    if (t <= 0 || t >= joys * .42) return 0;
    final f = t % .42 / .42;
    return 4 * f * (1 - f);
  }

  String get key => '$owner:$id';

  bool get _settled =>
      (target - position).length < .004 && (targetSize - size).abs() < .004;
}

class _Flight {
  _Flight(this.from, this.delay, {this.arc = 3.4});
  final V3 from;

  /// 날아가며 솟는 높이입니다. 0이면 위에서 그대로 내려앉습니다.
  final double arc;
  double delay;
  double u = 0;
}

class _Walk {
  _Walk(this.pieces, this.points);
  final List<YardPiece> pieces;
  final List<(double, double)> points;
  double t = 0;
}

/// 천국·지옥 칸에 닿은 말의 장면입니다.
///
/// 천국은 빛이 내려와 말을 하늘로 데려가고, 지옥은 발판이 열려 불 속으로 떨어집니다.
class YardFate {
  YardFate(this.kind, this.pieces);
  final YutFate kind;
  final List<YardPiece> pieces;
  double time = 0;

  bool get heaven => kind == YutFate.heaven;
  double get length => heaven ? 3.5 : 2.9;
  (double, double) get at => YardMap.node(kind.node);

  static double _span(double t, double a, double rise, double b, double fall) =>
      smooth((t - a) / rise) * (1 - smooth((t - b) / fall));

  /// 칸으로 다가간 정도(0~1)와 그때의 확대입니다.
  double get focus => _span(time, 0, .55, length - .55, .55);
  double get zoom => heaven ? 1.55 : 2;

  /// 빛기둥의 세기, 또는 발판이 열린 정도입니다.
  double get open =>
      heaven ? _span(time, .2, .4, 2.85, .4) : _span(time, .68, .13, 2.2, .28);

  /// 불길의 세기입니다.
  double get fire => heaven ? 0 : _span(time, .7, .35, 1.9, .4);

  /// 말 [index]의 자리·크기·기울기입니다. 크기가 0이면 보이지 않습니다.
  ({V3 position, double scale, double tilt}) pose(int index) {
    final (x, z) = at;
    final (dx, dz) = YardPieceSpec.stackAt(index, pieces.length);
    final size = YardPieceSpec.stacked(pieces.length);
    if (heaven) {
      final q = clamp01((time - .95) / 1.75);
      final y = q > 0 ? .35 * smooth(q * 4) + 3.7 * math.pow(q, 2.3) : 0.0;
      return (
        position: V3(x + dx * (1 - q), y.toDouble(), z + dz * (1 - q)),
        scale: size * (q > .8 ? math.max(0, 1 - (q - .8) * 5) : 1),
        tilt: q > 0 ? math.sin(time * 5) * .12 * (1 - q) : 0,
      );
    }
    final d = math.max(0.0, time - .98);
    final y = -4.6 * d * d;
    return (
      position: V3(x + dx, y, z + dz),
      scale: y < -1.75
          ? 0
          : size * (y < -.7 ? math.max(.05, 1 - (-.7 - y) * 1.1) : 1),
      tilt: time > .68 && d == 0 ? math.sin(time * 62) * .1 : d * 2.4,
    );
  }
}

/// 시작 장면입니다.
///
/// 나무 윷판: 어두운 마당의 등불 → 윷이 떨어질 때마다 불빛이 번짐 → 자리마다 불이
/// 켜지며 캐릭터가 뛰어듦 → 온 마당이 밝아짐. 연못: 두 팀 소개 → 물속에서 칸이 차례로
/// 솟고 다리가 이어짐 → 말이 내려앉음
class YardOpening {
  YardOpening({required this.teams, required this.seats});
  final bool teams;
  final int seats;

  static const clash = .39;
  static const versusOut = 1.9;
  static const versusEnd = 2.45;
  static const secondDrum = .5;
  static const throwDelay = .8;
  static const seatGap = .36;
  static const widen = 6.0;

  /// 연못에서 칸·자리·말이 나타나는 때입니다([rise] 기준).
  static const _nodeOrder = {
    20: .62,
    21: .86,
    22: 1.35,
    23: 1.5,
    24: 1.62,
    25: .95,
    26: 1.12,
    27: 1.5,
    28: 1.62,
  };
  static double nodeAt(int node) =>
      .45 + (_nodeOrder[node] ?? node * .075) + (node == 13 ? .35 : 0);
  static double homeAt(int seat) => 2.05 + seat * .1;

  /// 다리와 정자가 물 위로 올라오는 때입니다.
  static const bridgesAt = 1.0;
  static double dropAt(int piece) => 3.35 + piece * .09;
  static const riseEnd = 4.6;

  /// 연못의 등장이 시작되고 흐른 시간입니다. 나무 윷판에서는 쓰지 않습니다.
  double get rise => time - nightAt;

  double time = 0;
  double reach = 2.1;
  double radius = 0;

  /// 어두운 정도입니다.
  double night = 1;
  double? enterAt;
  final List<double> lit = [0, 0, 0, 0];
  int _hits = 0;

  double get nightAt => teams ? versusOut : 0;
  bool get versus => teams && time < versusEnd;

  void spread() => reach = math.min(9, 4 + ++_hits * .7);
}

/// 판 가운데 크게 찍는 글자입니다.
@immutable
class YardWord {
  const YardWord(this.kind, {this.result, this.uid, this.rank = 0});
  final YardWordKind kind;
  final YutResult? result;
  final String? uid;
  final int rank;
}

/// 소리를 낼 순간입니다.
enum YardCue {
  whoosh,
  stick,
  drum,
  start,
  turn,
  result,
  again,
  back,
  step,
  stack,
  place,
  capture,
  fall,
  goal,
  win,
}

enum YardWordKind { result, fall, capture, rank }

enum _Kind { sync, roll, fall, move }

class _Step {
  const _Step(this.kind, this.after);
  final _Kind kind;

  /// 이 장면이 끝난 뒤 보여 줄 상태입니다.
  final YutGameView after;
}

/// 서버 상태를 한 장면씩 이어서 보여 주는 판입니다.
///
/// 서버는 던지기·이동 결과를 바로 알려 주지만, 화면은 윷이 멈추고 말이 다 걸은 뒤에
/// 다음 상태로 넘어갑니다. [shown]이 지금 화면에 보여도 되는 상태입니다.
class YardStage extends ChangeNotifier {
  YardStage({
    this.onCue,
    this.reduceMotion = false,
    this.corners = false,
    this.look = YutLook.wood,
  });
  final YutLook look;

  /// 장면마다 알맞은 소리를 낼 때를 알립니다.
  final void Function(YardCue cue, {int index, double force})? onCue;
  bool reduceMotion;

  /// 모서리에 앉으면 true, 변에 앉으면 false입니다.
  final bool corners;

  static const _hop = .24;
  static const _clearTime = .42;
  static const _flyTime = .6;
  static const _maxDt = .05;

  YutGameView? shown;
  YutGameView? _latest;
  final _queue = Queue<_Step>();
  _Step? _step;

  YutThrow? motion;
  double throwTime = 0;
  int _hitIndex = 0;

  /// 결과를 읽은 윷이 판 밖으로 물러나는 정도(0~1)입니다.
  double clearing = 0;
  YardWord? word;
  double _hold = 0;
  VoidCallback? _afterHold;

  final Map<String, YardPiece> pieces = {};

  /// 말마다 짓는 표정입니다.
  final _moods = CharacterMoods();
  CharacterMood? moodOf(YardPiece piece) => reduceMotion
      ? null
      : _moods.moodOf(piece.key, clock, idle: !playing && opening == null);

  /// 천국·지옥 장면입니다. 아니면 null입니다.
  YardFate? fate;
  _Walk? _walk;

  /// 자리 번호마다 차례 표시가 켜진 정도(0~1)입니다.
  final List<double> glow = [0, 0, 0, 0];

  /// 던지는 동안 0이 되는, 차례가 아닌 자리를 어둡게 하는 정도입니다.
  double calm = 0;
  double clock = 0;

  /// 잡았을 때 판이 흔들리는 정도입니다.
  double jolt = 0;

  /// 자리 번호마다 앉은 방향([YardMap.spotsFor])입니다.
  List<int> spots = const [];

  /// 이름표의 위쪽이 향하는 화면 방향(라디안)입니다. 맞은편에 앉은 사람들이 바로
  /// 읽습니다. 말은 어느 자리든 판을 보는 방향([YardCamera.upright])으로 섭니다.
  static double upOf(int spot) => spot * math.pi / 4;

  /// 말을 이름표보다 위에 그려도 되는지입니다. 윷이 떠 있거나 시작·결과 장면에서는
  /// 윷과 어둠이 말을 덮어야 해서 마당과 함께 그립니다.
  bool get piecesOnTop =>
      shown != null &&
      motion == null &&
      opening == null &&
      fate == null &&
      !celebrating;

  List<int> get sides => [for (final spot in spots) YardMap.sideOfSpot(spot)];

  /// 시작 장면입니다. 끝나면 null입니다.
  YardOpening? opening;

  /// 이긴 사람이 가운데로 나온 뒤 흐른 시간입니다. 아직이면 0입니다.
  double celebration = 0;
  bool _cheered = false;
  double _joyIn = 0;

  bool get playing => _step != null || _queue.isNotEmpty;

  /// 새 서버 상태를 받습니다. 무엇이 바뀌었는지 보고 장면을 뒤에 붙입니다.
  void receive(YutGameView next) {
    if (!next.loaded) return;
    final previous = _latest;
    _latest = next;
    if (previous == null || previous.startedAt != next.startedAt) {
      // 처음 들어왔거나 다시 시작했으면 지난 장면을 되풀이하지 않습니다.
      _queue.clear();
      _step = null;
      _walk = null;
      motion = null;
      word = null;
      _afterHold = null;
      clearing = 0;
      pieces.clear();
      opening = null;
      fate = null;
      _moods.clear();
      celebration = 0;
      _cheered = false;
      _show(next, jump: true);
      if (!reduceMotion && _isFresh(next)) _open(next);
      return;
    }
    var kind = _Kind.sync;
    if (next.fallenAt > previous.fallenAt) {
      kind = _Kind.fall;
    } else if ((next.lastRoll?.createdAt ?? 0) >
        (previous.lastRoll?.createdAt ?? 0)) {
      kind = _Kind.roll;
    } else if ((next.lastMove?.createdAt ?? 0) >
        (previous.lastMove?.createdAt ?? 0)) {
      kind = _Kind.move;
    }
    if (kind == _Kind.sync && !playing) {
      _show(next);
      return;
    }
    if (kind == _Kind.sync && _queue.isNotEmpty) {
      // 장면을 기다리는 동안의 작은 변화는 마지막 장면의 결과에 합칩니다.
      final last = _queue.removeLast();
      _queue.add(_Step(last.kind, next));
      return;
    }
    _queue.add(_Step(kind, next));
    if (opening != null) _endOpening();
    _advance();
  }

  static bool _isFresh(YutGameView game) =>
      !game.finished &&
      !game.paused &&
      game.round <= 1 &&
      game.lastRoll == null &&
      game.lastMove == null &&
      game.fallenAt == 0;

  void _open(YutGameView game) {
    opening = YardOpening(teams: game.strategy, seats: spots.length);
    for (final piece in pieces.values) {
      piece.hidden = true;
    }
    notifyListeners();
  }

  void _endOpening() {
    if (opening == null) return;
    opening = null;
    motion = null;
    clearing = 0;
    for (final piece in pieces.values) {
      piece
        ..hidden = false
        .._flight = null
        ..position = piece.target;
    }
    onCue?.call(YardCue.start);
    joyAll();
    notifyListeners();
  }

  /// 시작 장면을 건너뜁니다.
  void skipOpening() => _endOpening();

  void joyAll() {
    var i = 0;
    for (final piece in pieces.values) {
      piece
        ..joyAt = clock + (i++ % 4) * .05
        ..joys = 2;
    }
  }

  int spotOf(String? uid) {
    final seat = (_latest ?? shown)?.player(uid)?.seatIndex ?? -1;
    return seat < 0 || seat >= spots.length ? 2 : spots[seat];
  }

  int sideOf(String? uid) {
    return YardMap.sideOfSpot(spotOf(uid));
  }

  /// 말을 맡은 사람이 앉은 방향입니다. 말은 이 사람 앞에서 기다립니다.
  int keeperSpot(YutGameView game, String owner, int pieceId) =>
      spotOf(game.pieceKeeper(owner, pieceId)?.uid);

  void _show(YutGameView view, {bool jump = false}) {
    shown = view;
    final count = view.players.length;
    spots = YardMap.spotsFor(count, corners: corners);
    final alive = <String>{};
    final stacked = <int, int>{}, crowd = <int, int>{};
    for (final list in view.pieces.values) {
      for (final piece in list) {
        if (piece.onBoard) {
          crowd.update(piece.position, (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    final standing = <(YardPiece, int)>[];
    view.pieces.forEach((owner, list) {
      if (view.teamOfOwner(owner) == null) return;
      final waiting = <int, int>{}, total = <int, int>{};
      for (final piece in list) {
        if (!piece.ready) continue;
        final spot = keeperSpot(view, owner, piece.id);
        total[spot] = (total[spot] ?? 0) + 1;
      }
      for (final piece in list) {
        final (double, double) at;
        var size = 1.0;
        if (piece.finished) {
          at = YardMap.node(0);
        } else if (piece.ready) {
          final spot = keeperSpot(view, owner, piece.id);
          final index = waiting.update(spot, (n) => n + 1, ifAbsent: () => 0);
          at = YardMap.waiting(spot, index, total[spot]!);
          size = YardPieceSpec.waiting;
        } else {
          final k = stacked.update(
            piece.position,
            (n) => n + 1,
            ifAbsent: () => 0,
          );
          final (x, z) = YardMap.node(piece.position);
          final count = crowd[piece.position]!;
          final (dx, dz) = YardPieceSpec.stackAt(k, count);
          at = (x + dx, z + dz);
          size = YardPieceSpec.stacked(count);
        }
        final key = '$owner:${piece.id}';
        alive.add(key);
        final target = V3(at.$1, 0, at.$2);
        final actor = pieces.putIfAbsent(
          key,
          () => YardPiece(owner, piece.id, target),
        );
        actor
          ..target = target
          ..targetSize = size;
        if (!piece.finished) {
          standing.add((actor, piece.ready ? -1 : piece.position));
        }
        if (jump || reduceMotion) actor.position = target;
        if (!piece.finished) {
          actor
            ..leaveAt = -1
            ..gone = false;
        } else if (jump || reduceMotion) {
          actor.gone = true;
        } else if (!actor.gone && actor.leaveAt < 0) {
          actor.leaveAt = clock + .5 + piece.id % 2 * .1;
        }
      }
    });
    pieces.removeWhere((key, _) => !alive.contains(key));
    _makeRoom(standing);
    if (jump || reduceMotion) {
      for (final piece in pieces.values) {
        piece.size = piece.targetSize;
      }
    }
    notifyListeners();
  }

  /// 옆 칸이나 대기석의 말과 닿으면 닿는 만큼 둘 다 줄입니다.
  static void _makeRoom(List<(YardPiece, int)> standing) {
    final sizes = [
      for (final (a, node) in standing)
        standing
                .fold(1.0, (room, other) {
                  final (b, at) = other;
                  if (identical(a, b) || (node >= 0 && node == at)) return room;
                  final d = (a.target - b.target).length;
                  return math.min(
                    room,
                    d / (YardPieceSpec.reach * (a.targetSize + b.targetSize)),
                  );
                })
                .clamp(YardPieceSpec.tight, 1.0) *
            a.targetSize,
    ];
    for (final (i, (piece, _)) in standing.indexed) {
      piece.targetSize = sizes[i];
    }
  }

  void _advance() {
    if (_step != null || _queue.isEmpty) return;
    final step = _step = _queue.removeFirst();
    switch (step.kind) {
      case _Kind.sync:
        _finish();
      case _Kind.roll:
        _startThrow(step.after, step.after.lastRoll!);
      case _Kind.fall:
        _startFall(step.after);
      case _Kind.move:
        _startWalk(step.after, step.after.lastMove!);
    }
  }

  void _finish() {
    final step = _step!;
    _step = null;
    word = null;
    _show(step.after);
    _advance();
  }

  void _pause(double seconds, VoidCallback then) {
    _hold = seconds;
    _afterHold = then;
  }

  void _startThrow(YutGameView game, YutRollView roll) {
    final seats = game.seated;
    if (game.strategy) {
      bool flat(int seat) {
        final player = seats.where((p) => p.seatIndex == seat).firstOrNull;
        return !(roll.revealed[player?.uid] ?? true);
      }

      motion = YutThrow(
        flats: [for (var i = 0; i < 4; i++) flat(i)],
        from: sides,
        seed: roll.createdAt % 1000003,
        row: const [2, 0, 1, 3],
      );
    } else {
      motion = YutThrow(
        flats: [
          for (var i = 0; i < 4; i++)
            i < roll.stickUps.length && !roll.stickUps[i],
        ],
        from: List.filled(4, sideOf(roll.actorUid)),
        seed: roll.createdAt % 1000003,
      );
    }
    _beginThrow();
  }

  void _startFall(YutGameView game) {
    _feelOf(game.fallenUid, CharacterMood.dizzy, 3);
    motion = YutThrow(
      flats: const [true, false, true, false],
      from: List.filled(4, sideOf(game.fallenUid)),
      seed: game.fallenAt % 1000003,
      fallen: true,
    );
    _beginThrow();
  }

  void _beginThrow() {
    clearing = 0;
    word = null;
    _hitIndex = 0;
    throwTime = reduceMotion ? motion!.settle + .4 : 0;
    onCue?.call(YardCue.whoosh);
    notifyListeners();
  }

  void _throwEnded() {
    if (opening != null) {
      clearing = .0001;
    } else if (motion!.fallen) {
      motion = null;
      _finish();
    } else {
      clearing = .0001;
    }
  }

  void _startWalk(YutGameView game, YutMoveView move) {
    final actors = [
      for (final id in move.pieceIds) ?pieces['${move.owner}:$id'],
    ];
    if (actors.isEmpty || reduceMotion) {
      _arrive(game, move);
      return;
    }
    (double, double) at(int node) {
      if (node == YutBoard.home) return YardMap.node(0);
      return node < 0
          ? YardMap.waiting(
              keeperSpot(game, move.owner, move.pieceIds.firstOrNull ?? 0),
              0,
            )
          : YardMap.node(node);
    }

    final goal = move.path.lastOrNull == YutBoard.home;
    for (final actor in actors) {
      _feel(
        actor,
        goal ? CharacterMood.star : CharacterMood.happy,
        1 + move.path.length * .3,
      );
    }
    final from = actors.first.position;
    _walk = _Walk(actors, [
      (from.x, from.z),
      for (final node in move.path.skip(1)) at(node),
    ]);
    notifyListeners();
  }

  void _arrive(YutGameView game, YutMoveView move) {
    final before = shown;
    final caught = [
      for (final entry in move.captured.entries)
        for (final id in entry.value) ?pieces['${entry.key}:$id'],
    ];
    final movers = [
      for (final id in move.pieceIds) ?pieces['${move.owner}:$id'],
    ];
    // 새 자리를 먼저 정한 뒤 잡힌 말만 날려 보냅니다.
    final spots = {for (final actor in caught) actor: actor.position};
    _show(game);
    if (caught.isNotEmpty && !reduceMotion) {
      spots.forEach((actor, position) {
        actor.position = position;
        actor._flight = _Flight(position, caught.indexOf(actor) * .05);
        _feel(actor, CharacterMood.cry, 3.4);
      });
      jolt = 1;
      for (final (j, piece) in movers.indexed) {
        _feel(piece, CharacterMood.laugh, 2.6);
        piece
          ..joyAt = clock + .1 + j * .1
          ..joys = 2;
      }
    }
    final end = move.path.lastOrNull ?? -1;
    onCue?.call(
      caught.isNotEmpty
          ? YardCue.capture
          : end == YutBoard.home
          ? YardCue.goal
          : game
                    .piecesOf(move.owner)
                    .where((p) => p.onBoard && p.position == end)
                    .length >
                1
          ? YardCue.stack
          : YardCue.place,
    );
    final ranked =
        before != null &&
        game.finishOrder.isNotEmpty &&
        !before.finishOrder.contains(move.owner) &&
        game.finishOrder.contains(move.owner);
    final kind = move.fate;
    if (kind != null && movers.isNotEmpty && !reduceMotion) {
      _holdForFate(kind, movers);
      if (caught.isNotEmpty) word = const YardWord(YardWordKind.capture);
      _pause(caught.isEmpty ? .2 : 1.1, () => _startFate(kind, movers));
    } else if (ranked) {
      word = YardWord(
        YardWordKind.rank,
        uid: move.owner,
        rank: game.rankOf(move.owner),
      );
      _pause(1.5, _finish);
    } else if (caught.isNotEmpty) {
      word = const YardWord(YardWordKind.capture);
      _pause(1.1, _finish);
    } else {
      _pause(.25, _finish);
    }
    notifyListeners();
  }

  void _feel(YardPiece piece, CharacterMood mood, double seconds) =>
      _moods.react(piece.key, mood, clock, seconds: seconds);

  /// [uid]가 맡은 말이 모두 같은 표정을 짓습니다.
  void _feelOf(String? uid, CharacterMood mood, double seconds) {
    final game = _latest ?? shown;
    for (final piece in pieces.values) {
      if (game?.pieceKeeper(piece.owner, piece.id)?.uid == uid) {
        _feel(piece, mood, seconds);
      }
    }
  }

  /// 서버는 말을 이미 옮겼지만, 장면이 시작될 때까지 천국·지옥 칸에 세워 둡니다.
  void _holdForFate(YutFate kind, List<YardPiece> movers) {
    fate = YardFate(kind, movers);
    for (final piece in movers) {
      piece
        ..leaveAt = -1
        ..gone = false;
    }
  }

  void _startFate(YutFate kind, List<YardPiece> movers) {
    word = null;
    for (final piece in movers) {
      _feel(
        piece,
        kind == YutFate.heaven ? CharacterMood.star : CharacterMood.scared,
        3.4,
      );
    }
    if (kind == YutFate.heaven) onCue?.call(YardCue.goal);
    fate?.time = .0001;
    notifyListeners();
  }

  void _tickFate(YardFate scene, double dt) {
    if (scene.time <= 0) return;
    final from = scene.time;
    scene.time += dt;
    if (!scene.heaven && from <= .68 && scene.time > .68) {
      onCue?.call(YardCue.drum);
    }
    if (scene.time < scene.length) return;
    fate = null;
    for (final (j, piece) in scene.pieces.indexed) {
      if (scene.heaven) {
        piece.gone = true;
        continue;
      }
      // 지옥에서 떨어진 말은 제 자리 바깥에서 다시 뛰어 들어옵니다.
      final from = V3(piece.target.x * 1.3, 0, piece.target.z * 1.3);
      piece
        ..position = from
        ..size = piece.targetSize
        .._flight = _Flight(from, j * .1);
    }
    _pause(scene.heaven ? .1 : .75, _finish);
  }

  /// 시간이 [dt]초 흘렀습니다. 더 그릴 것이 없으면 false를 돌려줍니다.
  bool tick(double dt) {
    dt = dt.clamp(0, _maxDt);
    clock += dt;
    var moving = playing;
    final grow = 1 - math.exp(-dt * 14);
    final thrown = motion;
    if (thrown != null && clearing > 0) {
      clearing += dt / _clearTime;
      word = null;
      if (clearing >= 1) {
        motion = null;
        clearing = 0;
        if (opening == null) _finish();
      }
      moving = true;
    } else if (thrown != null) {
      throwTime += dt;
      while (_hitIndex < thrown.hits.length &&
          thrown.hits[_hitIndex].time <= throwTime) {
        final hit = thrown.hits[_hitIndex];
        _hitIndex++;
        if (hit.force > .05) {
          onCue?.call(YardCue.stick, index: hit.stick, force: hit.force);
          opening?.spread();
        }
      }
      if (opening == null && word == null && throwTime >= thrown.word) {
        word = thrown.fallen
            ? const YardWord(YardWordKind.fall)
            : YardWord(
                YardWordKind.result,
                result: _step?.after.lastRoll?.result,
              );
        if (thrown.fallen) {
          onCue?.call(YardCue.fall);
        } else {
          final again = word?.result?.throwsAgain ?? false;
          onCue?.call(
            again
                ? YardCue.again
                : word?.result == YutResult.backDo
                ? YardCue.back
                : YardCue.result,
          );
          _feelOf(
            _step?.after.lastRoll?.actorUid,
            again
                ? CharacterMood.laugh
                : word?.result == YutResult.backDo
                ? CharacterMood.sad
                : CharacterMood.happy,
            2,
          );
        }
      }
      if (throwTime >= thrown.end) _throwEnded();
      moving = true;
    }
    final walk = _walk;
    if (walk != null) {
      final n = walk.points.length - 1;
      final before = walk.t.floor();
      walk.t += dt / _hop;
      if (walk.t.floor() > before && walk.t < n) onCue?.call(YardCue.step);
      final u = math.min(walk.t, n.toDouble());
      final i = math.min(u.floor(), n - 1), f = u - i;
      final a = walk.points[i], b = walk.points[i + 1], e = smooth(f);
      for (final (j, piece) in walk.pieces.indexed) {
        final count = walk.pieces.length;
        final (dx, dz) = YardPieceSpec.stackAt(j, count);
        piece
          ..position = V3(
            mix(a.$1, b.$1, e) + dx,
            4 * .95 * f * (1 - f),
            mix(a.$2, b.$2, e) + dz,
          )
          ..size += (YardPieceSpec.stacked(count) - piece.size) * grow;
      }
      if (walk.t >= n) {
        _walk = null;
        final game = _step!.after;
        _arrive(game, game.lastMove!);
      }
      moving = true;
    }
    if (_afterHold != null) {
      _hold -= dt;
      if (_hold <= 0) {
        final then = _afterHold!;
        _afterHold = null;
        then();
      }
      moving = true;
    }
    if (fate case final scene?) {
      _tickFate(scene, dt);
      moving = true;
    }
    if (opening != null) {
      _tickOpening(dt);
      moving = true;
    }
    for (final piece in pieces.values) {
      if (walk?.pieces.contains(piece) ?? false) continue;
      if (fate?.pieces.contains(piece) ?? false) continue;
      if (piece.leaveAt >= 0 && clock - piece.leaveAt > .45) {
        piece
          ..gone = true
          ..leaveAt = -1;
      }
      if (piece.leaveAt >= 0 || piece.jump(clock) > 0) moving = true;
      final flight = piece._flight;
      if (flight != null) {
        flight.delay -= dt;
        if (flight.delay <= 0) flight.u += dt / _flyTime;
        final v = clamp01(flight.u), to = piece.target;
        piece.position = V3(
          mix(flight.from.x, to.x, v),
          flight.from.y * (1 - (flight.arc == 0 ? v * v : v)) +
              4 * flight.arc * v * (1 - v),
          mix(flight.from.z, to.z, v),
        );
        if (v >= 1) {
          if (flight.arc == 0) onCue?.call(YardCue.step);
          piece._flight = null;
        }
        moving = true;
      } else if (!piece._settled) {
        final k = 1 - math.exp(-dt * 16);
        piece
          ..position = piece.position + (piece.target - piece.position) * k
          ..size += (piece.targetSize - piece.size) * grow;
        moving = true;
      } else {
        piece
          ..position = piece.target
          ..size = piece.targetSize;
      }
    }
    if (jolt > 0) {
      jolt = math.max(0, jolt - dt / .4);
      moving = true;
    }
    final game = shown;
    final quiet =
        game != null && !game.finished && motion == null && opening == null;
    double toward(double value, double target) {
      if ((value - target).abs() <= .01) return target;
      moving = true;
      return value + (target - value) * (1 - math.exp(-dt * 7));
    }

    calm = toward(calm, quiet ? 1 : 0);
    final turn = quiet ? game.player(game.turnUid)?.seatIndex : null;
    for (var seat = 0; seat < glow.length; seat++) {
      glow[seat] = toward(glow[seat], seat == turn ? 1 : 0);
    }
    if (celebrating) {
      if (!_cheered) {
        _cheered = true;
        onCue?.call(YardCue.win);
        final won = {for (final player in winners) player.uid};
        for (final piece in pieces.values) {
          final uid = shown?.pieceKeeper(piece.owner, piece.id)?.uid;
          _moods.hold(
            piece.key,
            won.contains(uid) ? CharacterMood.happy : CharacterMood.sad,
          );
        }
      }
      celebration += dt;
      moving = !reduceMotion || celebration < 2;
    }
    // 차례인 사람의 말이 이따금 제자리에서 뜁니다. 캐릭터는 늘 숨을 쉽니다.
    if (idles && !game!.finished) {
      _joyIn -= dt;
      if (quiet && !playing && _joyIn <= 0) {
        _joyIn = 3;
        _joyTurn(game);
      }
    }
    notifyListeners();
    return moving;
  }

  /// 더 움직일 것이 없어도 캐릭터가 숨을 쉬는지입니다.
  bool get idles => !reduceMotion && shown != null;

  /// 결과 장면을 보여 줄 때입니다. 누군가 나가서 끝난 판은 축하하지 않습니다.
  bool get celebrating =>
      (shown?.finished ?? false) && shown?.finishReason == 'winner' && !playing;

  /// 이긴 사람입니다. 팀전은 두 사람입니다.
  List<YutPlayerView> get winners {
    final game = shown;
    if (game == null) return const [];
    if (game.strategy) {
      final team = game.winningTeam;
      return team == null ? const [] : game.teamPlayers(team);
    }
    return [?game.player(game.winnerUid ?? game.finishOrder.firstOrNull)];
  }

  void _joyTurn(YutGameView game) {
    final owner = game.turnOwner;
    if (owner == null) return;
    for (final piece in pieces.values) {
      if (piece.owner != owner) continue;
      if (game.pieceKeeper(owner, piece.id)?.uid != game.turnUid) continue;
      piece
        ..joyAt = clock + piece.id % 2 * .12
        ..joys = 2;
    }
  }

  void _tickOpening(double dt) {
    final open = opening!;
    final from = open.time;
    open.time += dt;
    open.radius +=
        (open.reach - open.radius) * (1 - math.exp(-dt * YardOpening.widen));
    // 0초에 시작하는 소리도 놓치지 않습니다.
    bool at(double t) => open.time >= t && (from < t || from == 0 && t == 0);
    if (open.teams && at(YardOpening.clash)) onCue?.call(YardCue.drum);
    if (look == YutLook.pond) {
      _tickRise(open, at);
      return;
    }
    final night = open.nightAt;
    if (at(night) || at(night + YardOpening.secondDrum)) {
      onCue?.call(YardCue.drum);
    }
    if (at(night + YardOpening.throwDelay)) {
      motion = YutThrow(
        flats: const [true, true, true, true],
        from: List.filled(4, YardMap.sideOfSpot(spots.firstOrNull ?? 2)),
        seed: 11,
      );
      _beginThrow();
      open.enterAt = open.time + motion!.end + _clearTime;
    }
    final enter = open.enterAt;
    if (enter == null) return;
    if (at(enter)) {
      final count = <int, int>{};
      for (final piece in pieces.values) {
        final seat = shown?.pieceKeeper(piece.owner, piece.id)?.seatIndex ?? 0;
        final j = count.update(seat, (n) => n + 1, ifAbsent: () => 0);
        final to = piece.target;
        final wide = to.x.abs() > 6;
        final from = V3(to.x * (wide ? 1.75 : 1), 0, to.z * (wide ? 1.2 : 2.1));
        piece
          ..hidden = false
          ..position = from
          .._flight = _Flight(from, .1 + seat * YardOpening.seatGap + j * .15);
      }
    }
    for (var seat = 0; seat < open.seats; seat++) {
      final t = enter + .55 + seat * YardOpening.seatGap;
      if (at(t)) onCue?.call(YardCue.drum);
      if (open.time > t - .3) {
        open.lit[seat] += (1 - open.lit[seat]) * (1 - math.exp(-dt * 9));
      }
    }
    final dawn = enter + .9 + open.seats * YardOpening.seatGap;
    if (at(dawn)) {
      onCue?.call(YardCue.drum);
      joyAll();
    }
    if (open.time > dawn) open.night *= math.exp(-dt * 7);
    if (open.time > dawn + .7) opening = null;
  }

  /// 연못의 시작 장면입니다. 판은 그리는 쪽이 [YardOpening.rise]로 솟게 하고, 여기서는
  /// 소리와 말을 맡습니다.
  void _tickRise(YardOpening open, bool Function(double) at) {
    if (at(open.nightAt)) onCue?.call(YardCue.start);
    var i = 0;
    for (final piece in pieces.values) {
      if (at(open.nightAt + YardOpening.dropAt(i++))) {
        final from = V3(piece.target.x, 5, piece.target.z);
        piece
          ..hidden = false
          ..position = from
          .._flight = _Flight(from, 0, arc: 0);
      }
    }
    if (open.rise > YardOpening.riseEnd) {
      opening = null;
      joyAll();
    }
  }

  /// 지금 고를 수 있는 이동입니다. 휴대폰의 번호와 같은 순서입니다.
  List<YutMoveOption> get choices {
    final game = shown, owner = game?.turnOwner;
    if (game == null || owner == null || !game.moving || playing) {
      return const [];
    }
    final preview = game.preview;
    if (preview != null) {
      final chip = game.pool
          .where((chip) => chip.index == preview.poolIndex)
          .firstOrNull;
      if (chip != null) return game.choicesFor(owner, chip);
    }
    for (final chip in game.pool) {
      final options = game.choicesFor(owner, chip);
      if (options.isNotEmpty) return options;
    }
    return const [];
  }
}
