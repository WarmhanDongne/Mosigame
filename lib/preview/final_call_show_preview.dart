import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_final_call/shared/models/game_models.dart';
import 'package:game_final_call/tablet/screens/seat_geometry.dart';
import 'package:game_final_call/tablet/show/show_stage.dart';
import 'package:game_final_call/tablet/show/show_tokens.dart';
import 'package:game_final_call/tablet/tablet_board.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';

/// 파이널콜 태블릿의 새 무대 미리보기입니다. 서버 없이 장면을 골라 봅니다.
///
/// ```bash
/// flutter run -t lib/preview/final_call_show_preview.dart
/// ```
void main() => runApp(const FinalCallShowPreview());

class FinalCallShowPreview extends StatefulWidget {
  const FinalCallShowPreview({super.key});

  @override
  State<FinalCallShowPreview> createState() => _FinalCallShowPreviewState();
}

class _FinalCallShowPreviewState extends State<FinalCallShowPreview> {
  static const _scenes = [
    '시작',
    '나누기',
    '차례',
    '뽑기',
    '버리기',
    'CALL',
    '마지막 교체',
    '공개',
    '포카드',
    '승리',
  ];
  static const _cast = ['hedgehog', 'cat', 'kindbear', 'bee', 'moai', 'donut'];
  static const _names = ['지우', '하준', '민서', '서연', '도윤', '하은'];

  final _stageKey = GlobalKey();
  late final Timer _timer;
  String _scene = '시작';
  int _count = 4;
  int _turn = 0;
  int _version = 1;
  SeatLayoutMode _mode = SeatLayoutMode.corners;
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

  static FinalCallCard _c(String color, int value) =>
      FinalCallCard(id: '$color$value', color: color, value: value);

  Map<String, FinalCallPlayer> get _players => {
    for (var i = 0; i < _count; i++)
      'u$i': FinalCallPlayer(
        uid: 'u$i',
        nickname: _names[i],
        characterId: _cast[i],
        seatIndex: i,
        team: _count == 6
            ? FinalCallTeam.values[i % 3]
            : FinalCallTeam.values[i % 2],
        status: 'alive',
        lives: _scene == '공개' && i == 3 ? 2 : 3,
      ),
  };

  FinalCallRoundResult get _result => FinalCallRoundResult(
    scores: const {'u0': 17, 'u1': 16, 'u2': 18, 'u3': 4},
    lifeLosses: const {'u3': 1},
    revealedHands: {
      'u0': [_c('red', 9), _c('red', 8), _c('blue', 3), _c('green', 1)],
      'u1': [_c('blue', 10), _c('blue', 6), _c('yellow', 2), _c('red', 5)],
      'u2': [_c('yellow', 9), _c('green', 9), _c('red', 1), _c('blue', 4)],
      'u3': [_c('green', 4), _c('blue', 1), _c('red', 2), _c('yellow', 3)],
    },
    automaticCall: false,
    callerUid: 'u1',
  );

  FinalCallShowModel get _model {
    final ms = DateTime.now().difference(_from).inMilliseconds;
    final players = _players;
    final called = _scene == 'CALL' || _scene == '마지막 교체';
    if (_scene == '공개') {
      final plan = FinalCallRevealPlan(players, _result);
      final at = ms.toDouble().clamp(0.0, plan.total.toDouble());
      return FinalCallShowModel(
        seats: plan.seats(at),
        round: 1,
        mode: _mode,
        deckCount: 20,
        publicCard: _c('green', 7),
        banner: plan.banner(at),
        bannerTone: at >= plan.heartStart
            ? FinalCallBannerTone.alarm
            : FinalCallBannerTone.plain,
      );
    }
    if (_scene == '포카드') {
      return finalCallFourCardModel(
        players: players,
        result: FinalCallRoundResult(
          scores: const {'u1': 28},
          lifeLosses: const {'u0': 1, 'u2': 1},
          revealedHands: {
            'u1': [
              _c('blue', 7),
              _c('red', 7),
              _c('green', 7),
              _c('yellow', 7),
            ],
          },
          automaticCall: false,
          callerUid: 'u1',
          callerFourOfAKind: true,
        ),
        round: 2,
        deckCount: 12,
        mode: _mode,
        elapsed: ms.toDouble().clamp(0, 5600),
      );
    }
    return FinalCallShowModel(
      seats: [
        for (final p in players.values)
          FinalCallShowSeat(player: p, called: called && p.uid == 'u1'),
      ],
      round: 1,
      mode: _mode,
      introMs: _scene == '시작' ? ms.clamp(0, FinalCallShowTiming.introMs) : null,
      dealing: _scene == '나누기' ? (ms / 2800).clamp(0.0, 1.0) : null,
      turnUid: const {'차례', '뽑기', '버리기', '마지막 교체'}.contains(_scene)
          ? 'u$_turn'
          : null,
      callerUid: called ? 'u1' : null,
      shout: called ? 'CALL!' : null,
      deckCount: 24,
      publicCard: _version.isOdd ? _c('yellow', 6) : _c('red', 10),
      pendingUid: _scene == '뽑기' ? 'u$_turn' : null,
      pendingSource: 'deck',
      discard: _version == 1
          ? null
          : FinalCallDiscardEvent(
              version: _version,
              playerUid: 'u$_turn',
              card: _version.isOdd ? _c('yellow', 6) : _c('red', 10),
              previousCard: _version.isOdd ? _c('red', 10) : _c('yellow', 6),
              drawSource: 'deck',
            ),
      banner: _scene == 'CALL'
          ? '하준 CALL!'
          : _scene == '마지막 교체'
          ? '마지막 교체'
          : '',
      bannerTone: _scene == 'CALL'
          ? FinalCallBannerTone.alarm
          : FinalCallBannerTone.last,
      winners: _scene == '승리' ? [players['u0']!, players['u2']!] : null,
      winText: '승리!',
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: Column(
        children: [
          Expanded(
            child: FinalCallShowStage(
              key: _stageKey,
              model: _model,
              seatCenters: finalCallNormalizedSeatCenters(_count, mode: _mode),
              onHome: () {},
              onRestart: () {},
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final scene in _scenes)
                  TextButton(
                    onPressed: () => setState(() {
                      if (scene == '차례') _turn = (_turn + 1) % _count;
                      if (scene == '버리기') _version += 1;
                      _scene = scene;
                      _from = DateTime.now();
                    }),
                    child: Text(scene),
                  ),
                for (final n in [4, 6])
                  TextButton(
                    onPressed: () => setState(() => _count = n),
                    child: Text('$n명'),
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
