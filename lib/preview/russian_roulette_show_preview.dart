import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_russian_roulette/src/show_phone.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/show_stage.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/tablet.dart'; // ignore: implementation_imports
import 'package:game_russian_roulette/src/view.dart'; // ignore: implementation_imports

/// 러시안 룰렛 태블릿의 새 무대와 휴대폰 미리보기입니다. 서버 없이 단계를 골라 봅니다.
///
/// ```bash
/// flutter run -t lib/preview/russian_roulette_show_preview.dart
/// ```
void main() => runApp(const RussianRouletteShowPreview());

class RussianRouletteShowPreview extends StatefulWidget {
  const RussianRouletteShowPreview({super.key});

  @override
  State<RussianRouletteShowPreview> createState() =>
      _RussianRouletteShowPreviewState();
}

class _RussianRouletteShowPreviewState
    extends State<RussianRouletteShowPreview> {
  static const _phases = <(String, String)>[
    ('intro', '시작'),
    ('selecting', '고르기'),
    ('revealing', '공개'),
    ('rotating', '돌리기'),
    ('firing', '조준'),
    ('outcome', '탈락'),
    ('blocked', '막기'),
    ('finished', '승리'),
  ];
  static const _cast = [
    'cat',
    'elephant',
    'kindbear',
    'hedgehog',
    'donut',
    'moai',
    'owl',
    'bee',
  ];
  static const _names = ['지우', '하준', '민서', '서연', '도윤', '하은', '시우', '유나'];

  late final Timer _timer;
  String _phase = 'intro';
  int _count = 4;
  String _me = 'u0';
  RouletteAction? _picked;
  SeatLayoutMode _mode = SeatLayoutMode.values.first;
  DateTime _from = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  RussianRouletteView get _view {
    final phase = _phase == 'blocked'
        ? 'outcome'
        : _phase == 'intro'
        ? 'selecting'
        : _phase;
    final hit = _phase == 'outcome' || _phase == 'finished';
    return RussianRouletteView.fromPublic({
      'status': _phase == 'finished' ? 'finished' : 'playing',
      'phase': phase,
      'round': 1,
      'targetUid': 'u2',
      'choiceCount': 1,
      if (phase == 'selecting' && _phase != 'intro')
        'choiceUids': ['u1', if (_picked != null) _me],
      'spinCount': 2,
      'shotBlocked': _phase == 'blocked',
      if (hit) 'eliminatedUid': 'u2',
      if (_phase == 'finished') 'winnerUid': 'u0',
      'revealedActions': {
        if (phase != 'selecting')
          for (var i = 0; i < _count; i++)
            'u$i': i == 2 && _phase == 'blocked'
                ? 'shield'
                : const ['spin', 'spin', 'none', 'shield'][i % 4],
      },
      'players': {
        for (var i = 0; i < _count; i++)
          'u$i': {
            'nickname': _names[i],
            'characterId': _cast[i],
            'seatIndex': i,
            'status': (hit && i == 2) ? 'eliminated' : 'alive',
          },
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _view;
    final elapsed = DateTime.now().difference(_from);
    final (banner, tone) = rouletteBanner(game);
    final intro = _phase == 'intro';
    final frame = intro
        ? rouletteIntroFrame(
            game,
            elapsed.inMilliseconds,
            seatLayoutMode: _mode,
          )
        : rouletteTabletFrame(game, elapsed, seatLayoutMode: _mode);
    final win = _phase == 'finished';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: RouletteShowStage(
                      key: ValueKey('$_count$_mode'),
                      model: win
                          ? rouletteShowWinnerModel(
                              game,
                              0,
                              seatLayoutMode: _mode,
                            )
                          : frame.build(frame.desiredAim),
                      names: {
                        for (final p in game.players.values) p.uid: p.nickname,
                      },
                      banner: banner,
                      bannerTone: tone,
                      introMs: intro ? elapsed.inMilliseconds : null,
                      introLightStart: rouletteIntroLightStart,
                      introLightStep: rouletteIntroLightStep(_count),
                      winnerKey: win ? 'u0' : null,
                      winMs: elapsed.inMilliseconds,
                      actions: RouletteWinActions(
                        onHome: () {},
                        onRestart: () {},
                      ),
                    ),
                  ),
                  AspectRatio(
                    aspectRatio: 390 / 844,
                    child: FittedBox(
                      child: SizedBox(
                        width: 390,
                        height: 844,
                        child: RouletteShowPhone(
                          key: ValueKey('phone-$_me'),
                          game: game,
                          meUid: _me,
                          elapsedMs: elapsed.inMilliseconds,
                          submitted: _picked != null,
                          action: _picked,
                          onChoose: (a) => setState(() => _picked = a),
                          onExit: (_) {},
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (id, name) in _phases)
                    TextButton(
                      onPressed: () => setState(() {
                        _phase = id;
                        _picked = null;
                        _from = DateTime.now();
                      }),
                      child: Text(name),
                    ),
                  for (final n in [2, 3, 4, 5, 6, 8])
                    TextButton(
                      onPressed: () => setState(() => _count = n),
                      child: Text('$n명'),
                    ),
                  TextButton(
                    onPressed: () =>
                        setState(() => _me = _me == 'u0' ? 'u2' : 'u0'),
                    child: const Text('휴대폰 주인'),
                  ),
                  for (final mode in SeatLayoutMode.values)
                    TextButton(
                      onPressed: () => setState(() => _mode = mode),
                      child: Text(mode.name),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
