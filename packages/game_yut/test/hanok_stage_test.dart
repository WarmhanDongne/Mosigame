import 'package:flutter_test/flutter_test.dart';
import 'package:game_yut/src/hanok/board_art.dart';
import 'package:game_yut/src/hanok/motion.dart';
import 'package:game_yut/src/hanok/stage.dart';
import 'package:game_yut/src/rules.dart';
import 'package:game_yut/src/view.dart';

const _teams = ['east', 'south', 'west', 'north'];

Map<String, dynamic> _state({
  int players = 3,
  List<int> a = const [-1, -1],
  List<int> b = const [-1, -1],
  Map<String, dynamic> more = const {},
}) {
  Map<String, dynamic> piece(int id, int at) => {
    'id': id,
    'position': at,
    'path': [for (var n = 1; n <= at && at < 29; n++) n],
    'status': at < 0
        ? 'ready'
        : at == 29
        ? 'finished'
        : 'onBoard',
  };
  final spots = [
    a,
    b,
    const [-1, -1],
    const [-1, -1],
  ];
  return {
    'status': 'playing',
    'phase': 'rolling',
    'startedAt': 1,
    'round': 2,
    'turnUid': 'a',
    'players': {
      for (var i = 0; i < players; i++)
        'abcd'[i]: {
          'nickname': 'abcd'[i],
          'characterId': 'frog',
          'seatIndex': i,
          'team': _teams[i],
        },
    },
    'pieces': {
      for (var i = 0; i < players; i++)
        'abcd'[i]: [piece(0, spots[i][0]), piece(1, spots[i][1])],
    },
    ...more,
  };
}

YutGameView _view(Map<String, dynamic> state) =>
    YutGameView.fromPublic('yut', state);

/// 멈출 때까지 시간을 흘리고, 그동안 찍힌 큰 글자를 모읍니다.
List<YardWordKind> _run(YardStage stage) {
  final words = <YardWordKind>[];
  YardWord? last;
  for (var i = 0; i < 60 * 20; i++) {
    final moving = stage.tick(1 / 60);
    final word = stage.word;
    if (word != null && !identical(word, last)) words.add(word.kind);
    last = word;
    if (!moving) return words;
  }
  fail('연출이 끝나지 않았습니다.');
}

void main() {
  const roll = {
    'name': 'geol',
    'stickUps': [true, false, false, false],
    'actorUid': 'a',
    'createdAt': 100,
  };

  test('자리 번호는 자리 배치 화면의 면·모서리 순서와 같다', () {
    expect(YardMap.spotsFor(2, corners: false), [6, 2]);
    expect(YardMap.spotsFor(3, corners: false), [0, 2, 4]);
    expect(YardMap.spotsFor(4, corners: false), [6, 0, 2, 4]);
    expect(YardMap.spotsFor(4, corners: true), [5, 7, 1, 3]);
  });

  test('첫 판은 시작 장면을 보여 주고, 던지면 바로 넘어간다', () {
    final stage = YardStage()..receive(_view(_state(more: const {'round': 1})));
    expect(stage.opening, isNotNull);
    expect(stage.pieces.values.every((piece) => piece.hidden), isTrue);
    stage.receive(_view(_state(more: const {'round': 1, 'lastRoll': roll})));
    expect(stage.opening, isNull);
    expect(stage.pieces.values.any((piece) => piece.hidden), isFalse);
    expect(stage.playing, isTrue);
  });

  test('연못은 판이 솟은 뒤 말이 내려앉고 스스로 끝난다', () {
    final cues = <YardCue>[];
    final stage = YardStage(
      look: YutLook.pond,
      onCue: (cue, {index = 0, force = 1}) => cues.add(cue),
    )..receive(_view(_state(more: const {'round': 1})));
    expect(stage.pieces.values.every((piece) => piece.hidden), isTrue);
    for (var i = 0; i < 60 * 9 && stage.opening != null; i++) {
      stage.tick(1 / 60);
    }
    expect(stage.opening, isNull);
    expect(stage.motion, isNull);
    expect(cues, contains(YardCue.start));
    for (final piece in stage.pieces.values) {
      expect(piece.hidden, isFalse);
      expect((piece.position - piece.target).length, lessThan(.05));
    }
  });

  for (final fate in YutFate.values) {
    test('${fate.name} 칸에 닿으면 장면을 보여 준 뒤 다음 상태로 넘어간다', () {
      final from = fate.node - 1;
      final stage = YardStage(look: YutLook.pond)
        ..receive(_view(_state(a: [from, -1])));
      stage.receive(
        _view(
          _state(
            a: [if (fate == YutFate.heaven) 29 else -1, -1],
            more: {
              'lastMove': {
                'owner': 'a',
                'pieceIds': const [0],
                'path': [from, fate.node],
                'result': 'do',
                'captured': const <Object>[],
                'extraThrow': false,
                'fate': fate.name,
                'createdAt': 200,
              },
            },
          ),
        ),
      );
      var seen = false;
      for (var i = 0; i < 60 * 12 && stage.playing; i++) {
        stage.tick(1 / 60);
        seen |= stage.fate != null;
      }
      expect(seen, isTrue);
      expect(stage.fate, isNull);
      expect(stage.playing, isFalse);
      final piece = stage.pieces['a:0']!;
      expect(piece.gone, fate == YutFate.heaven);
      if (fate == YutFate.hell) {
        expect((piece.position - piece.target).length, lessThan(.05));
      }
    });
  }

  test('같은 씨앗의 던지기는 언제나 같고, 결과 면이 위를 본다', () {
    const flats = [true, false, true, false];
    YutThrow make() =>
        YutThrow(flats: flats, from: const [3, 3, 3, 3], seed: 42);
    final first = make(), second = make();
    for (var i = 0; i < 4; i++) {
      for (var t = 0.0; t < first.end; t += .1) {
        final p = first.pose(i, t).position, q = second.pose(i, t).position;
        expect((p.x, p.y, p.z), (q.x, q.y, q.z));
      }
      final up = first.pose(i, first.end).rotation.y.y;
      expect(up > .99, flats[i], reason: '윷 $i');
      expect(up.abs(), greaterThan(.99));
    }
  });

  test('낙이면 윷이 모두 마당 밖으로 나간다', () {
    for (final side in [0, 1, 2, 3]) {
      final fall = YutThrow(
        flats: const [true, false, true, false],
        from: List.filled(4, side),
        seed: 9,
        fallen: true,
      );
      for (var i = 0; i < 4; i++) {
        final p = fall.pose(i, fall.end).position;
        expect(
          p.x.abs() > YardMap.edgeX || p.z.abs() > YardMap.edgeZ,
          isTrue,
          reason: '변 $side 윷 $i: ${p.x}, ${p.z}',
        );
      }
    }
  });

  test('결과는 윷이 멈춘 뒤에 찍히고, 그 전에는 이전 상태를 보여 준다', () {
    final stage = YardStage()..receive(_view(_state()));
    stage.receive(
      _view(
        _state(
          more: {
            'phase': 'moving',
            'lastRoll': roll,
            'pool': const [
              {'name': 'geol', 'steps': 3},
            ],
          },
        ),
      ),
    );
    stage.tick(1 / 60);
    expect(stage.playing, isTrue);
    expect(stage.shown!.pool, isEmpty);
    expect(_run(stage), [YardWordKind.result]);
    expect(stage.playing, isFalse);
    expect(stage.shown!.pool.single.result, YutResult.geol);
  });

  test('던지기와 이동이 한꺼번에 도착해도 차례로 보여 준다', () {
    final stage = YardStage()..receive(_view(_state(b: const [3, -1])));
    stage
      ..receive(
        _view(
          _state(b: const [3, -1], more: {'phase': 'moving', 'lastRoll': roll}),
        ),
      )
      ..receive(
        _view(
          _state(
            a: const [3, -1],
            more: {
              'lastRoll': roll,
              'lastMove': const {
                'owner': 'a',
                'pieceIds': [0],
                'path': [-1, 1, 2, 3],
                'result': 'geol',
                'captured': [
                  {
                    'owner': 'b',
                    'pieceIds': [0],
                  },
                ],
                'extraThrow': true,
                'createdAt': 200,
              },
            },
          ),
        ),
      );
    expect(_run(stage), [YardWordKind.result, YardWordKind.capture]);
    final moved = stage.pieces['a:0']!.position;
    final (x, z) = YardMap.node(3);
    expect((moved.x - x).abs() + (moved.z - z).abs(), lessThan(.05));
    final (wx, wz) = YardMap.waiting(stage.spotOf('b'), 0);
    final caught = stage.pieces['b:0']!.position;
    expect((caught.x - wx).abs() + (caught.z - wz).abs(), lessThan(.05));
  });

  test('업은 말은 작아져 나란히 서고, 옆 칸과 닿으면 더 작아진다', () {
    final stage = YardStage()
      ..receive(_view(_state(a: const [3, 3], b: const [4, -1])));
    final first = stage.pieces['a:0']!, second = stage.pieces['a:1']!;
    expect(first.size, lessThanOrEqualTo(YardPieceSpec.stacked(2)));
    expect((first.position.x - second.position.x).abs(), greaterThan(.6));
    expect(stage.pieces['b:0']!.size, lessThanOrEqualTo(1));
    expect(stage.pieces['b:1']!.size, lessThanOrEqualTo(YardPieceSpec.waiting));
  });

  test('말 두 개를 다 내보내면 등수를 알린다', () {
    final stage = YardStage()
      ..receive(_view(_state(a: const [29, 19])))
      ..receive(
        _view(
          _state(
            a: const [29, 29],
            more: const {
              'finishOrder': ['a'],
              'turnUid': 'b',
              'lastMove': {
                'owner': 'a',
                'pieceIds': [1],
                'path': [19, 0, 29],
                'result': 'gae',
                'createdAt': 300,
              },
            },
          ),
        ),
      );
    YardWord? ranked;
    for (var i = 0; i < 400 && ranked == null; i++) {
      stage.tick(1 / 60);
      if (stage.word?.kind == YardWordKind.rank) ranked = stage.word;
    }
    expect(ranked?.uid, 'a');
    expect(ranked?.rank, 1);
  });

  test('다시 접속하면 지난 던지기를 되풀이하지 않는다', () {
    final stage = YardStage()..receive(_view(_state(more: {'lastRoll': roll})));
    expect(stage.playing, isFalse);
    expect(stage.motion, isNull);
  });

  test('고를 수 있는 말: 업은 말은 한 묶음, 기다리는 말은 하나, 빽도는 판 위의 말만', () {
    final game = _view(
      _state(
        a: const [5, 5],
        b: const [8, -1],
        more: const {
          'pool': [
            {'name': 'geol', 'steps': 3},
            {'name': 'backDo', 'steps': -1},
          ],
        },
      ),
    );
    final forward = game.optionsFor('a', game.pool[0]);
    expect(forward.single.count, 2);
    expect(forward.single.path, [20, 21, 22], reason: '모서리에서는 지름길로');
    expect(game.optionsFor('b', game.pool[0]).map((o) => o.from), [8, -1]);
    expect(game.optionsFor('b', game.pool[1]).map((o) => o.from), [8]);
    expect(game.optionsFor('c', game.pool[1]), isEmpty);
  });
}
