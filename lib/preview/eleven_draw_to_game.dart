// #316 ELEVEN 태블릿 선공 뽑기 → 본 게임 연결 애니메이션 Preview.
//
// 실제 ElevenTabletBoardView와 실제 연결 시계(ElevenDrawToGameClock)를 Firebase 없이
// 그립니다. 시안: 「느와르 · T03→T04 연결 시안 2 · 카드 11장이 11라운드 칸이 됨」.
//
// - 'T03부터 재생': 숫자 공개 → '선공' 딤·문구 → 언딤(T03-F4-D, 1.83초) 뒤 연결(7.2초)
// - '연결만 재생': 서버 phase가 바뀐 시점(언딤 끝 장면)부터 연결만
// - 정지 프레임: 0 / 1.44 / 1.92 / 2.52 / 2.88 / 4.56 / 5.28 / 6.24 / 7.2초 장면
// - 선공 A(아래)/B(위), 동작 줄이기
//
// 실행: flutter run -t lib/preview/eleven_draw_to_game.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/timing.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/src/draw_to_game_clock.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenDrawToGamePreview());

Widget buildElevenDrawToGamePreview() => const MosigamePreviewApp(
  title: 'ELEVEN 선공 뽑기 → 본 게임 연결 Preview',
  home: _DrawToGamePreview(),
);

/// 정지 프레임(ms). 시안 12초 루프의 기준 시점입니다.
const _frames = [0, 1440, 1920, 2520, 2880, 4560, 5280, 6240, 7200];

/// 두 사람이 뽑은 덱 자리(시안처럼 위 줄 하나, 아래 줄 하나).
const _picks = {'a': 2, 'b': 8};

enum _Scene { revealing, transition }

class _DrawToGamePreview extends StatefulWidget {
  const _DrawToGamePreview();

  @override
  State<_DrawToGamePreview> createState() => _DrawToGamePreviewState();
}

class _DrawToGamePreviewState extends State<_DrawToGamePreview> {
  final ElevenDrawToGameClock _clock = ElevenDrawToGameClock();
  final List<Timer> _timers = [];
  bool _firstIsA = true;
  bool _reduceMotion = false;
  int? _frameMs;
  int _run = 0;

  _Scene _scene = _Scene.transition;
  bool _drawRevealed = true;
  bool _drawFirstVisible = false;
  bool _drawFirstOut = false;

  @override
  void initState() {
    super.initState();
    _seekFrame(0);
    _clock.addListener(_onTick);
  }

  @override
  void dispose() {
    _cancel();
    _clock
      ..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  void _cancel() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _clock.reset(notify: false);
  }

  void _after(Duration time, VoidCallback change) => _timers.add(
    Timer(time, () {
      if (mounted) setState(change);
    }),
  );

  /// 실제 판처럼 T03 공개 연출(board_state `_armVisuals`)을 튼 뒤, 서버 phase 전환 시점
  /// ([ElevenTiming.drawReveal])에 연결 시계를 시작합니다.
  void _playFromReveal() {
    _cancel();
    setState(() {
      _run++;
      _frameMs = null;
      _scene = _Scene.revealing;
      _drawRevealed = _reduceMotion;
      _drawFirstVisible = false;
      _drawFirstOut = false;
    });
    if (_reduceMotion) {
      _after(ElevenTiming.drawReveal, () => _scene = _Scene.transition);
      return;
    }
    _after(ElevenV2DrawMotion.flip, () => _drawRevealed = true);
    _after(
      ElevenV2DrawMotion.flip + ElevenV2DrawMotion.firstDimIn,
      () => _drawFirstVisible = true,
    );
    _after(
      ElevenV2DrawMotion.flip +
          ElevenV2DrawMotion.firstDimIn +
          ElevenV2DrawMotion.firstPop +
          ElevenV2DrawMotion.firstHold,
      () => _drawFirstOut = true,
    );
    _timers.add(
      Timer(ElevenTiming.drawReveal, () {
        if (!mounted) return;
        _scene = _Scene.transition;
        _clock.start(_picks.values.toSet());
        setState(() {});
      }),
    );
  }

  void _playTransition() {
    _cancel();
    setState(() {
      _run++;
      _frameMs = null;
      _scene = _Scene.transition;
      if (!_reduceMotion) _clock.start(_picks.values.toSet());
    });
  }

  void _seekFrame(int ms) {
    _cancel();
    _frameMs = ms;
    _scene = _Scene.transition;
    _clock.seek(_picks.values.toSet(), Duration(milliseconds: ms));
  }

  ElevenDrawView get _draw => _revealState(_firstIsA).public.draw!;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final animate = _frameMs == null && !_reduceMotion;
    final revealing = _scene == _Scene.revealing;
    final game = revealing ? _revealState(_firstIsA) : _gameState(_firstIsA);
    final screen = revealing
        ? !_drawRevealed || !_drawFirstVisible
              ? ElevenTabletScreen.t03DrawReveal
              : ElevenTabletScreen.t03DrawFirst
        : ElevenTabletScreen.t04FirstChoosing;
    return Scaffold(
      backgroundColor: ElevenNoirColors.table,
      body: Column(
        children: [
          PreviewControlBar(
            title: 'T03→T04',
            child: Row(
              children: [
                FilledButton(
                  key: const Key('preview-draw-to-game-play-reveal'),
                  onPressed: _playFromReveal,
                  child: const Text('T03부터 재생'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('preview-draw-to-game-play'),
                  onPressed: _playTransition,
                  child: const Text('연결만 재생'),
                ),
                const SizedBox(width: 12),
                DropdownButton<int?>(
                  value: _frameMs,
                  hint: const Text('정지 프레임'),
                  items: [
                    for (final ms in _frames)
                      DropdownMenuItem(
                        value: ms,
                        child: Text('${(ms / 1000).toStringAsFixed(2)}초'),
                      ),
                  ],
                  onChanged: (ms) {
                    if (ms != null) setState(() => _seekFrame(ms));
                  },
                ),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('선공 A(아래)')),
                    ButtonSegment(value: false, label: Text('선공 B(위)')),
                  ],
                  selected: {_firstIsA},
                  onSelectionChanged: (value) => setState(() {
                    _firstIsA = value.first;
                    _seekFrame(_frameMs ?? 0);
                  }),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('동작 줄이기'),
                  selected: _reduceMotion,
                  onSelected: (value) => setState(() {
                    _reduceMotion = value;
                    _seekFrame(value ? _frames.last : 0);
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: MediaQuery(
              data: media.copyWith(disableAnimations: _reduceMotion),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1194 / 834,
                  child: ElevenTabletBoardView(
                    key: ValueKey(('draw-to-game', _run, _firstIsA)),
                    game: game,
                    screen: screen,
                    animate: animate,
                    drawRevealed: _drawRevealed,
                    drawFirstOut: _drawFirstOut,
                    showRing: !_clock.active,
                    drawTransitionStep: revealing ? -1 : _clock.step,
                    drawTransition: _clock.active ? _draw : null,
                    transitionReturned: _clock.returned,
                    flownSlots: _clock.flownSlots,
                    flattenedSlots: _clock.flattenedSlots,
                    boardOpen: _clock.boardOpen,
                    introFade: _clock.introFade,
                    onPick: (_) {},
                    rules: (_) => const SizedBox(),
                    settings: (_) => const SizedBox(),
                    onRestart: () {},
                    onHome: () {},
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Map<String, Object?> _players() => {
  'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
  'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
};

/// T03 숫자 공개 상태(drawReveal). 선공이 A면 A 7·B 3, B면 A 3·B 7.
ElevenGameState _revealState(bool firstIsA) =>
    ElevenGameState.initial().copyWith(
      loading: false,
      public: ElevenPublicSnapshot.fromValue({
        'status': 'playing',
        'phase': 'drawReveal',
        'startedAt': 1000,
        'revision': 3,
        'round': 1,
        'players': _players(),
        'scores': {'a': 0, 'b': 0},
        'currentRound': {'round': 1},
        'draw': {
          'purpose': 'firstPlayer',
          'order': ['a', 'b'],
          'picks': _picks,
          'revealed': firstIsA ? {'a': 7, 'b': 3} : {'a': 3, 'b': 7},
          'winnerUid': firstIsA ? 'a' : 'b',
        },
      }),
    );

/// T04 1라운드, 선공이 고르는 중(firstSubmit).
ElevenGameState _gameState(bool firstIsA) {
  final first = firstIsA ? 'a' : 'b';
  final second = firstIsA ? 'b' : 'a';
  return ElevenGameState.initial().copyWith(
    loading: false,
    public: ElevenPublicSnapshot.fromValue({
      'status': 'playing',
      'phase': 'firstSubmit',
      'startedAt': 1000,
      'revision': 4,
      'round': 1,
      'players': _players(),
      'scores': {'a': 0, 'b': 0},
      'firstUid': first,
      'secondUid': second,
      'turnUid': first,
      'turnDeadlineAt': DateTime.now().millisecondsSinceEpoch + 60000,
      'currentRound': {'round': 1},
    }),
  );
}
