import 'package:project00/preview/support/yut_preview_server.dart';
import 'package:project00/preview/yut_hanok_preview.dart';

import 'layout_sweep.dart';

/// 시작 장면이 끝난 판을 만듭니다.
YutPreviewServer _game(
  String id,
  int players, [
  void Function(YutPreviewServer server)? prepare,
]) {
  final server = YutPreviewServer(gameId: id, players: players, seed: 3);
  final people = server.state['players'] as Map<String, Map<String, dynamic>>;
  for (final (i, person) in people.values.indexed) {
    person['nickname'] = sweepNames[i];
  }
  server.state['startedAt'] =
      DateTime.now().millisecondsSinceEpoch -
      const Duration(minutes: 1).inMilliseconds;
  if (!server.strategy) server.state['turnUid'] = 'a';
  prepare?.call(server);
  return server;
}

void _finish(YutPreviewServer server) {
  for (var i = 0; i < 600 && server.state['status'] == 'playing'; i++) {
    server.auto();
  }
}

Map<String, LayoutScene> _scenes({required bool phone}) => {
  for (final (id, count) in const [('yut', 2), ('yut', 4), ('strategy_yut', 4)])
    for (final (name, prepare) in <(String, void Function(YutPreviewServer)?)>[
      ('던지기', null),
      ('던진 뒤', (server) => server.auto()),
      ('말 겹침', (server) => server.crowd()),
      ('끝', _finish),
      if (id == 'strategy_yut') ('한 명 나감', (server) => server.leaveOne()),
    ])
      for (final uid in phone ? const ['a', 'b'] : const [null])
        for (final corners in phone ? const [true] : const [true, false])
          '$id $count명 $name ${uid ?? (corners ? '모서리' : '면')}': LayoutScene(
            () => YutPreviewDevice(
              server: _game(id, count, prepare),
              uid: uid,
              corners: corners,
            ),
            settle: const [100, 900, 900, 900, 900, 900],
          ),
};

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '윷놀이 휴대폰',
    devices: sweepPhones,
    scenes: () => {..._scenes(phone: true)},
  );
  sweepLayouts(
    '윷놀이 태블릿',
    devices: sweepTablets,
    scenes: () => {..._scenes(phone: false)},
  );
}
