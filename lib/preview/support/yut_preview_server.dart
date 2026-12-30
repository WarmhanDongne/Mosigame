import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:game_yut/preview.dart';

/// 윷놀이 미리보기용 가짜 서버입니다. `functions/src/yut/game.ts`의 규칙을 작게 옮겨
/// 한 판을 끝까지 해 볼 수 있게 합니다. 실제 게임은 언제나 서버 규칙을 씁니다.
class YutPreviewServer extends ChangeNotifier {
  YutPreviewServer({required this.gameId, required this.players, int? seed})
    : _random = math.Random(seed) {
    restart();
  }

  final String gameId;
  final int players;
  final math.Random _random;

  static const uids = ['a', 'b', 'c', 'd'];
  static const _names = ['지우', '하준', '민서', '서연'];
  static const _faces = ['kindbear', 'cat', 'hedgehog', 'owl'];

  late Map<String, dynamic> state;
  final Map<String, bool> _choices = {};
  int _clock = 0;

  bool get strategy => gameId != 'yut';
  String get turnUid => '${state['turnUid'] ?? ''}';
  String get _owner => strategy ? '${state['turnTeam']}' : turnUid;
  List<Map<String, dynamic>> get _pool =>
      state['pool'] as List<Map<String, dynamic>>;
  Map<String, List<Map<String, dynamic>>> get _pieces =>
      state['pieces'] as Map<String, List<Map<String, dynamic>>>;
  List<String> get _finish => state['finishOrder'] as List<String>;

  /// 휴대폰마다 다른 비공개 상태입니다.
  Map<String, dynamic> privateFor(String uid) => {
    'choiceSubmitted': _choices.containsKey(uid),
  };

  /// 같은 밀리초에 두 일이 일어나도 새 장면으로 알아보게 늘 커지는 시각입니다.
  int get _now =>
      _clock = math.max(_clock + 1, DateTime.now().millisecondsSinceEpoch);

  void restart() {
    final now = _now;
    _choices.clear();
    final owners = strategy ? ['blue', 'white'] : uids.take(players).toList();
    state = {
      'status': 'playing',
      'phase': strategy ? 'selecting' : 'rolling',
      'round': 1,
      'startedAt': now,
      'turnUid': strategy ? 'a' : uids[_random.nextInt(players)],
      'turnTeam': strategy ? 'blue' : null,
      'players': {
        for (var i = 0; i < players; i++)
          uids[i]: {
            'nickname': _names[i],
            'characterId': _faces[i],
            'seatIndex': i,
            'status': 'alive',
            'team': strategy
                ? ['blue', 'white'][i % 2]
                : ['east', 'south', 'west', 'north'][i],
          },
      },
      'pieces': {
        for (final owner in owners)
          owner: [
            for (var id = 0; id < (strategy ? 4 : 2); id++)
              <String, dynamic>{
                'id': id,
                'position': -1,
                'path': <int>[],
                'status': 'ready',
              },
          ],
      },
      'pool': <Map<String, dynamic>>[],
      'finishOrder': <String>[],
      'choiceUids': <String>[],
    };
    _deadline(0);
    notifyListeners();
  }

  /// 한 명이 나가 팀전이 끝난 상태로 만듭니다.
  void leaveOne() {
    final people = state['players'] as Map<String, Map<String, dynamic>>;
    people['b']!['status'] = 'eliminated';
    state
      ..['status'] = 'finished'
      ..['phase'] = 'finished'
      ..['finishReason'] = 'insufficientPlayers';
    notifyListeners();
  }

  /// 말이 겹치거나 옆 칸에 붙은 판을 바로 봅니다.
  void crowd() {
    final spots = strategy
        ? const [5, 5, 6, -1, 12, 12, 12, 13]
        : const [7, 7, 8, -1, 16, 17, -1, -1];
    var i = 0;
    for (final list in _pieces.values) {
      for (final piece in list) {
        final at = spots[i++ % spots.length];
        piece
          ..['position'] = at
          ..['path'] = [for (var n = 1; n <= at; n++) n]
          ..['status'] = at < 0 ? 'ready' : 'onBoard';
      }
    }
    state['turnUid'] = 'a';
    if (strategy) state['turnTeam'] = 'blue';
    _pool
      ..clear()
      ..add({'index': 0, 'name': 'do', 'steps': 1})
      ..add({'index': 1, 'name': 'geol', 'steps': 3});
    _enterMoving(0);
    notifyListeners();
  }

  void beginThrow() {
    state['throwStartedAt'] = _now;
    notifyListeners();
  }

  /// [force]를 주면 그 결과가 나옵니다(장면 확인용).
  void roll({int heldMs = 0, List<bool>? force}) {
    if (heldMs > YutTiming.fall.inMilliseconds) {
      state['lastFall'] = {'actorUid': turnUid, 'createdAt': _now};
      _endTurn(5000);
    } else {
      _addRoll(
        force ?? [for (var i = 0; i < 4; i++) _random.nextBool()],
        actor: turnUid,
      );
    }
    notifyListeners();
  }

  void choose(String uid, bool front) {
    _choices[uid] = front;
    state['choiceUids'] = _choices.keys.toList();
    state['choiceCount'] = _choices.length;
    if (_choices.length == 4) {
      final revealed = Map<String, bool>.of(_choices);
      _addRoll([for (final uid in uids) revealed[uid]!], revealed: revealed);
    }
    notifyListeners();
  }

  void preview(int? pieceId, int? poolIndex) {
    state['preview'] = pieceId == null
        ? null
        : {'pieceId': pieceId, 'poolIndex': poolIndex};
    notifyListeners();
  }

  void move(int pieceId, int poolIndex) {
    final owner = _owner, mine = _pieces[owner]!;
    final entry = _pool.removeAt(poolIndex);
    final steps = entry['steps'] as int;
    final piece = mine.firstWhere((p) => p['id'] == pieceId);
    final from = piece['position'] as int;
    final carried = piece['status'] == 'onBoard'
        ? mine
              .where((p) => p['status'] == 'onBoard' && p['position'] == from)
              .toList()
        : [piece];
    final before = (piece['path'] as List<int>).length;
    final path = YutBoard.advance(piece['path'] as List<int>, steps);
    final end = path.last;
    for (final p in carried) {
      p
        ..['path'] = [...path]
        ..['position'] = end
        ..['status'] = end == YutBoard.home ? 'finished' : 'onBoard';
    }
    final captured = <Map<String, dynamic>>[];
    if (end != YutBoard.home) {
      _pieces.forEach((other, list) {
        if (other == owner) return;
        final hits = list
            .where((p) => p['status'] == 'onBoard' && p['position'] == end)
            .toList();
        if (hits.isEmpty) return;
        for (final p in hits) {
          p
            ..['path'] = <int>[]
            ..['position'] = -1
            ..['status'] = 'ready';
        }
        captured.add({
          'owner': other,
          'pieceIds': [for (final p in hits) p['id']],
        });
      });
    }
    final fate = strategy
        ? YutFate.values.where((fate) => fate.node == end).firstOrNull
        : null;
    if (fate != null) {
      for (final p in carried) {
        p
          ..['path'] = <int>[]
          ..['position'] = fate == YutFate.heaven ? YutBoard.home : -1
          ..['status'] = fate == YutFate.heaven ? 'finished' : 'ready';
      }
    }
    final animation = fate == null ? 2000 : 6000;
    state['preview'] = null;
    state['lastMove'] = {
      'fate': ?fate?.name,
      'owner': owner,
      'pieceIds': [for (final p in carried) p['id']],
      'path': steps < 0 ? [from, end] : [from, ...path.skip(before)],
      'result': entry['name'],
      'captured': captured,
      'extraThrow': captured.isNotEmpty,
      'createdAt': _now,
    };
    if (mine.where((p) => p['status'] == 'finished').length >= 2) {
      if (strategy) {
        _finishGame(team: owner);
      } else {
        _finish.add(owner);
        final racing = uids.take(players).where((u) => !_finish.contains(u));
        if (racing.length <= 1) {
          _finish.addAll(racing.toList());
          _finishGame(winner: _finish.first);
        } else {
          _endTurn(animation);
        }
      }
    } else if (captured.isNotEmpty) {
      _again(animation);
    } else {
      _enterMoving(animation);
    }
    notifyListeners();
  }

  /// 지금 차례인 팀의 말이 '도' 한 번이면 [fate] 칸에 닿게 합니다.
  void near(YutFate fate) {
    if (state['status'] != 'playing' || !strategy) return;
    final before = fate.node - 1;
    final path = fate == YutFate.heaven
        ? [for (var n = 0; n <= before; n++) n]
        : [for (var n = 0; n <= 10; n++) n, 25, 26, 22, 27];
    for (final p in _pieces[_owner]!.take(1)) {
      p
        ..['path'] = [...path]
        ..['position'] = path.last
        ..['status'] = 'onBoard';
    }
    _pool
      ..clear()
      ..add({'name': 'do', 'steps': 1});
    state
      ..['phase'] = 'moving'
      ..['choiceUids'] = <String>[];
    _deadline(0);
    notifyListeners();
  }

  /// 제한 시간이 지난 것처럼 다음 할 일을 대신합니다.
  void auto() {
    if (state['status'] != 'playing') return;
    switch (state['phase']) {
      case 'rolling':
        roll();
      case 'selecting':
        for (final uid in uids) {
          if (state['phase'] != 'selecting') break;
          if (!_choices.containsKey(uid)) choose(uid, _random.nextBool());
        }
      case 'moving':
        for (var i = 0; i < _pool.length; i++) {
          final steps = _pool[i]['steps'] as int;
          final usable =
              _pieces[_owner]!.where((p) => _usable(p, steps)).toList()..sort(
                (x, y) => (y['path'] as List).length.compareTo(
                  (x['path'] as List).length,
                ),
              );
          if (usable.isEmpty) continue;
          move(usable.first['id'] as int, i);
          return;
        }
    }
  }

  void _addRoll(List<bool> ups, {String? actor, Map<String, bool>? revealed}) {
    final flats = ups.where((up) => !up).length;
    final back = flats == 1 && (strategy || !ups[0]);
    final result = back
        ? YutResult.backDo
        : const [
            YutResult.mo,
            YutResult.doo,
            YutResult.gae,
            YutResult.geol,
            YutResult.yut,
          ][flats];
    state['lastRoll'] = {
      'name': result.wire,
      'steps': result.steps,
      'stickUps': ups,
      'actorUid': actor,
      'revealedChoices': ?revealed,
      'createdAt': _now,
    };
    _pool.add({'name': result.wire, 'steps': result.steps});
    if (result.throwsAgain) {
      _again(5000);
    } else {
      _enterMoving(5000);
    }
  }

  bool _usable(Map<String, dynamic> piece, int steps) =>
      piece['status'] != 'finished' &&
      (steps > 0 || piece['status'] == 'onBoard');

  void _again(int animation) {
    _choices.clear();
    state
      ..['phase'] = strategy ? 'selecting' : 'rolling'
      ..['throwStartedAt'] = null
      ..['choiceCount'] = 0
      ..['choiceUids'] = <String>[];
    _deadline(animation);
  }

  void _enterMoving(int animation) {
    _pool.removeWhere(
      (entry) =>
          !_pieces[_owner]!.any((p) => _usable(p, entry['steps'] as int)),
    );
    if (_pool.isEmpty) {
      _endTurn(animation);
      return;
    }
    state
      ..['phase'] = 'moving'
      ..['throwStartedAt'] = null
      ..['choiceUids'] = <String>[];
    _deadline(animation);
  }

  void _endTurn(int animation) {
    _pool.clear();
    final round = state['round'] = (state['round'] as int) + 1;
    if (strategy) {
      final next = state['turnTeam'] == 'blue' ? 'white' : 'blue';
      state['turnTeam'] = next;
      state['turnUid'] =
          uids[(next == 'blue' ? 0 : 1) + ((round - 1) ~/ 2 % 2) * 2];
    } else {
      var seat = uids.indexOf(turnUid);
      do {
        seat = (seat + 1) % players;
      } while (_finish.contains(uids[seat]));
      state['turnUid'] = uids[seat];
    }
    _again(animation);
  }

  void _finishGame({String? winner, String? team}) {
    _pool.clear();
    state
      ..['status'] = 'finished'
      ..['phase'] = 'finished'
      ..['finishReason'] = 'winner'
      ..['winnerUid'] = winner
      ..['winningTeam'] = team
      ..['turnUid'] = null
      ..['turnTeam'] = null
      ..['turnDeadlineAt'] = null;
  }

  void _deadline(int animation) =>
      state['turnDeadlineAt'] = _now + 30000 + animation;
}

/// 화면이 부르는 서버 명령을 [YutPreviewServer]로 돌립니다.
class YutPreviewCommands implements YutCommandService {
  YutPreviewCommands(this.server, this.uid);
  final YutPreviewServer server;
  final String uid;

  Future<Map<String, dynamic>> _do(VoidCallback action) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    action();
    return const {'success': true};
  }

  @override
  Future<Map<String, dynamic>> startGame(
    String roomCode,
    String gameId, {
    bool restart = false,
  }) => _do(server.restart);
  @override
  Future<Map<String, dynamic>> roll(String roomCode, {int? heldMs}) =>
      _do(() => server.roll(heldMs: heldMs ?? 0));
  @override
  Future<Map<String, dynamic>> beginThrow(String roomCode) =>
      _do(server.beginThrow);
  @override
  Future<Map<String, dynamic>> choose(String roomCode, bool front) =>
      _do(() => server.choose(uid, front));
  @override
  Future<Map<String, dynamic>> preview(
    String roomCode, {
    int? pieceId,
    int? poolIndex,
  }) => _do(() => server.preview(pieceId, poolIndex));
  @override
  Future<Map<String, dynamic>> move(
    String roomCode,
    int pieceId,
    int poolIndex,
  ) => _do(() => server.move(pieceId, poolIndex));
  @override
  Future<Map<String, dynamic>> timeout(String roomCode) => _do(server.auto);
  @override
  Future<Map<String, dynamic>> endGame(String roomCode) => _do(server.restart);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class YutPreviewQueries implements YutQueryService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
