import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_russian_roulette/src/show_phone.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/show_stage.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/tablet.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/view.dart'; // ignore: implementation_imports

import 'layout_sweep.dart';

/// (이름, 단계, 흐른 시간 ms)입니다.
const _phases = [
  ('고르기', 'selecting', 2000),
  ('공개', 'revealing', 3000),
  ('돌리기', 'rotating', 900),
  ('조준', 'firing', 500),
  ('탈락', 'outcome', 1800),
  ('막기', 'blocked', 1800),
  ('승리', 'finished', 4000),
];

RussianRouletteView _view(String phase, int count) {
  final blocked = phase == 'blocked';
  final hit = phase == 'outcome' || phase == 'finished';
  return RussianRouletteView.fromPublic({
    'status': phase == 'finished' ? 'finished' : 'playing',
    'phase': blocked ? 'outcome' : phase,
    'round': 3,
    'targetUid': 'u1',
    'choiceCount': 1,
    if (phase == 'selecting') 'choiceUids': ['u1'],
    'spinCount': 2,
    'shotBlocked': blocked,
    if (hit) 'eliminatedUid': 'u1',
    if (phase == 'finished') 'winnerUid': 'u0',
    'revealedActions': {
      if (phase != 'selecting')
        for (var i = 0; i < count; i++)
          'u$i': i == 1 && blocked
              ? 'shield'
              : const ['spin', 'spin', 'none', 'shield'][i % 4],
    },
    'players': {
      for (var i = 0; i < count; i++)
        'u$i': {
          'nickname': sweepNames[i],
          'characterId': 'cat',
          'seatIndex': i,
          'status': hit && i == 1 ? 'eliminated' : 'alive',
        },
    },
  });
}

void main() {
  setUpLayoutSweep();
  sweepLayouts(
    '러시안룰렛 휴대폰',
    devices: sweepPhones,
    scenes: () => {
      for (final count in const [2, 8])
        for (final (name, phase, ms) in _phases)
          for (final uid in const ['u0', 'u1'])
            for (final sent
                in phase == 'selecting' ? const [true, false] : const [true])
              '$count명 $name $uid ${sent ? '고름' : ''}': LayoutScene(
                () => RouletteShowPhone(
                  game: _view(phase, count),
                  meUid: uid,
                  elapsedMs: ms,
                  submitted: sent,
                  action: sent ? RouletteAction.shield : null,
                  onChoose: (_) {},
                  onExit: (_) {},
                ),
              ),
    },
  );
  sweepLayouts(
    '러시안룰렛 태블릿',
    devices: sweepTablets,
    scenes: () => {
      for (final count in const [2, 8])
        for (final mode in SeatLayoutMode.values)
          for (final (name, phase, ms) in _phases)
            '$count명 ${mode.name} $name': LayoutScene(() {
              final game = _view(phase, count);
              final win = phase == 'finished';
              final frame = rouletteTabletFrame(
                game,
                Duration(milliseconds: ms),
                seatLayoutMode: mode,
              );
              return RouletteShowStage(
                model: win
                    ? rouletteShowWinnerModel(game, 0, seatLayoutMode: mode)
                    : frame.build(frame.desiredAim),
                names: {for (final p in game.players.values) p.uid: p.nickname},
                introMs: null,
                introLightStart: rouletteIntroLightStart,
                introLightStep: rouletteIntroLightStep(count),
                winnerKey: win ? 'u0' : null,
                winMs: ms,
                actions: RouletteWinActions(onHome: () {}, onRestart: () {}),
              );
            }),
    },
  );
}
