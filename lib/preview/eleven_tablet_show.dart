// ELEVEN 태블릿 원목 책상 화면과 모든 연출 Preview.
//
// 실제 ElevenTabletBoardView와 장면 재생기(ElevenDeskShow)를 Firebase 없이 그립니다.
// - 장면: 시작 인트로(손전등 수색), 카드 깔기·뽑기, 선공 공개, 판 새기기, 끙끙 밀기,
//   시간 초과 밀기, 부딪치기(승·패·동점), 다음 라운드, 종료(승리·조기 종료·무승부), 10초 경고
// - 소리: 실제 앱과 같은 순간([elevenDeskCueSound])에 냅니다. 10초 경고에서는 초읽기도
//   들리고, 배경음악을 켜서 효과음과의 크기를 비교합니다.
// - 0.25배속·멈춤으로 자세를 확인하고, 캐릭터와 동작 줄이기를 바꿉니다.
//
// 실행: flutter run -t lib/preview/eleven_tablet_show.dart

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:game_eleven/game_sounds.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/tablet/animations/desk_show.dart';
import 'package:game_eleven/tablet/src/sound_cues.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/sound/countdown_tick_cue.dart';
import 'package:game_kit/sound/game_background_music.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:project00/preview/support/eleven_sample.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:provider/provider.dart';

/// 소리는 직접 실행할 때만 납니다. 화면만 시험하는 테스트에는 재생 장치가 없습니다.
void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => SoundProvider()..initialize(),
    child: buildElevenTabletShowPreview(),
  ),
);

Widget buildElevenTabletShowPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 태블릿 연출 Preview',
  home: _TabletShowPreview(),
);

enum _Scene {
  intro('시작 인트로'),
  deal('카드 깔기'),
  pickA('첫 사람 뽑기'),
  reveal('둘째 뽑기 → 공개'),
  toBoard('판 새기기'),
  push('끙끙 밀기'),
  auto('시간 초과 밀기'),
  bumpWin('부딪치기 · 아래 승'),
  bumpLose('부딪치기 · 위 승'),
  bumpTie('부딪치기 · 동점'),
  next('다음 라운드'),
  end('종료 · 승리'),
  early('조기 종료'),
  draw('무승부'),
  warning('10초 경고');

  const _Scene(this.label);
  final String label;
}

class _TabletShowPreview extends StatefulWidget {
  const _TabletShowPreview();

  @override
  State<_TabletShowPreview> createState() => _TabletShowPreviewState();
}

class _TabletShowPreviewState extends State<_TabletShowPreview>
    with SingleTickerProviderStateMixin {
  ElevenDeskShow _show = ElevenDeskShow();
  final CountdownTickCue _tickCue = CountdownTickCue(asset: ElevenSounds.timer);
  final GameBackgroundMusic _music = GameBackgroundMusic();
  bool _musicOn = false;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  _Scene _scene = _Scene.push;
  late ElevenGameState _game;
  double _speed = 1;
  bool _still = false;
  int _character = 0;

  @override
  void initState() {
    super.initState();
    // 선언부에서 만들면 처음 쓰일 때까지 만들어지지 않아 시간이 흐르지 않는다.
    _ticker = createTicker(_tick)..start();
    _play(_scene);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickCue.attach(context);
    _music.attach(context);
    SoundEffects.of(context)?.preloadEffects(
      ElevenSounds.preloadTargets,
      solo: true,
      scope: ElevenSounds.preloadScope,
    );
  }

  @override
  void dispose() {
    _tickCue.stop();
    _music.dispose();
    _ticker.dispose();
    _show.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final step = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (!_still) _show.advance(step * _speed);
  }

  ElevenGameState _sample(
    String phase, {
    int round = 5,
    Map<String, int> picks = const {},
    Map<String, int> revealed = const {},
    String? drawWinner,
    String? a,
    String? b,
    Set<String> auto = const {},
    String? winner,
    bool tie = false,
    Map<String, int> scores = const {'a': 6, 'b': 4},
    bool early = false,
    int? deadline,
  }) => elevenSample(
    phase: phase,
    round: round,
    picks: picks,
    revealed: revealed,
    drawWinner: drawWinner,
    colorA: a,
    colorB: b,
    auto: auto,
    winner: winner,
    tie: tie,
    scores: scores,
    early: early,
    deadline: deadline,
    characterA: roomCharacters[_character].id,
    characterB: roomCharacters[(_character + 3) % roomCharacters.length].id,
  );

  /// 장면 앞뒤의 서버 상태입니다.
  (ElevenGameState?, ElevenGameState) _states(_Scene scene) {
    const picks = {'a': 7, 'b': 2};
    final revealed = _sample(
      'drawReveal',
      picks: picks,
      revealed: {'a': 7, 'b': 4},
      drawWinner: 'a',
    );
    final placed = _sample('secondSubmit', a: 'black');
    ElevenGameState result(String? winner) => _sample(
      'roundResult',
      a: 'black',
      b: 'white',
      winner: winner,
      tie: winner == null,
    );
    final last = _sample(
      'roundResult',
      round: 11,
      a: 'black',
      b: 'white',
      winner: 'a',
    );
    return switch (scene) {
      _Scene.intro || _Scene.deal => (null, _sample('drawPick')),
      _Scene.pickA => (
        _sample('drawPick'),
        _sample('drawPick', picks: {'a': 7}),
      ),
      _Scene.reveal => (_sample('drawPick', picks: {'a': 7}), revealed),
      _Scene.toBoard => (revealed, _sample('firstSubmit', round: 1)),
      _Scene.push => (_sample('firstSubmit'), placed),
      _Scene.auto => (
        _sample('firstSubmit'),
        _sample('secondSubmit', a: 'black', auto: {'a'}),
      ),
      _Scene.bumpWin => (placed, result('a')),
      _Scene.bumpLose => (placed, result('b')),
      _Scene.bumpTie => (placed, result(null)),
      _Scene.next => (result('a'), _sample('firstSubmit', round: 6)),
      _Scene.end => (last, _sample('finished', round: 11, winner: 'a')),
      _Scene.early => (
        last,
        _sample(
          'finished',
          round: 11,
          winner: 'a',
          early: true,
          scores: {'a': 6, 'b': 2},
        ),
      ),
      _Scene.draw => (
        last,
        _sample('finished', round: 11, scores: {'a': 5, 'b': 5}),
      ),
      _Scene.warning => (
        null,
        _sample(
          'firstSubmit',
          deadline: DateTime.now().millisecondsSinceEpoch + 12000,
        ),
      ),
    };
  }

  void _play(_Scene scene) {
    final old = _show;
    final (before, after) = _states(scene);
    _show = ElevenDeskShow()
      ..onCue = (cue) => SoundEffects.play(context, elevenDeskCueSound(cue));
    _tickCue.schedule(after.public.turnDeadlineAt);
    if (before != null) _show.sync(before, animate: false);
    _show.sync(after, animate: !_still);
    // 새 판은 인트로부터 시작하므로, 카드 깔기만 볼 때는 인트로를 흘려보낸다.
    if (scene == _Scene.deal) _show.advance(ElevenIntroMotion.length);
    setState(() {
      _scene = scene;
      _game = after;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: 'ELEVEN 태블릿',
          child: Row(
            children: [
              DropdownButton<_Scene>(
                value: _scene,
                items: [
                  for (final scene in _Scene.values)
                    DropdownMenuItem(value: scene, child: Text(scene.label)),
                ],
                onChanged: (scene) => _play(scene!),
              ),
              TextButton(
                onPressed: () => _play(_scene),
                child: const Text('다시 재생'),
              ),
              const SizedBox(width: 8),
              SegmentedButton<double>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('멈춤')),
                  ButtonSegment(value: .25, label: Text('¼배')),
                  ButtonSegment(value: 1, label: Text('1배')),
                ],
                selected: {_speed},
                onSelectionChanged: (value) =>
                    setState(() => _speed = value.first),
              ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _character,
                items: [
                  for (final (index, character) in roomCharacters.indexed)
                    DropdownMenuItem(
                      value: index,
                      child: Text(character.label),
                    ),
                ],
                onChanged: (value) {
                  _character = value!;
                  _play(_scene);
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('배경음악'),
                selected: _musicOn,
                onSelected: (value) {
                  setState(() => _musicOn = value);
                  value ? _music.start(ElevenSounds.background) : _music.stop();
                },
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('동작 줄이기'),
                selected: _still,
                onSelected: (value) {
                  _still = value;
                  _play(_scene);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: _still),
            child: ElevenTabletBoardView(
              key: ValueKey((_scene, _still)),
              game: _game,
              show: _show,
              onPick: (_) => _play(_Scene.pickA),
              rules: (_) => const SizedBox(),
              settings: (_) => const SizedBox(),
              onRestart: () => _play(_Scene.intro),
              onHome: () {},
            ),
          ),
        ),
      ],
    ),
  );
}
