// ELEVEN 휴대폰 방 화면과 모든 연출 Preview.
//
// 실제 ElevenPhoneNoirView를 Firebase 없이 그립니다. 손패 정렬·끌기, 제출하기 버튼은 화면에서 바로
// 해 볼 수 있고, 제출하면 0.3초 뒤 서버가 받은 것처럼 다음 화면으로 넘어갑니다.
// '시작 인트로'는 새 판이 막 열린 것처럼 손전등 수색부터 틉니다.
// '제출 거절'을 켜면 캐릭터가 카드를 들고 돌아오는 모습을 봅니다.
//
// 실행: flutter run -t lib/preview/eleven_phone_show.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/private_state_mapper.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/preview/support/eleven_sample.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenPhoneShowPreview());

Widget buildElevenPhoneShowPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 휴대폰 연출 Preview',
  home: _PhoneShowPreview(),
);

enum _Scene {
  intro('시작 인트로'),
  drawMine('뽑기 · 내 차례'),
  drawOther('뽑기 · 상대 먼저'),
  drawFirst('내가 선공'),
  drawSecond('상대가 선공'),
  choose('선공 고르기'),
  submitted('제출 완료'),
  preselect('후공 미리 고르기'),
  chooseSecond('후공 고르기'),
  hurry('10초 경고'),
  timeout('시간 초과'),
  result('라운드 결과'),
  early('조기 종료 → 승리'),
  win('승리'),
  lose('패배'),
  draw('무승부');

  const _Scene(this.label);
  final String label;
}

class _PhoneShowPreview extends StatefulWidget {
  const _PhoneShowPreview();

  @override
  State<_PhoneShowPreview> createState() => _PhoneShowPreviewState();
}

class _PhoneShowPreviewState extends State<_PhoneShowPreview> {
  _Scene _scene = _Scene.choose;
  int? _selected = 7;
  bool _submitting = false;
  bool _reject = false;
  bool _still = false;
  bool _revealed = true;

  /// 새 판이 열리기 전(연결 중) 화면인지.
  bool _connecting = false;
  int _character = 0;
  int _replay = 0;
  Timer? _timer;

  /// 마감 시각을 장면이 바뀔 때만 새로 정해 다시 그려도 시간이 되돌아가지 않습니다.
  late int _deadline = _deadlineAfter(47);

  static int _deadlineAfter(int seconds) =>
      DateTime.now().millisecondsSinceEpoch + seconds * 1000;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  ElevenGameState get _game {
    ElevenGameState sample(
      String phase, {
      String first = 'a',
      Map<String, int> picks = const {},
      Map<String, int> revealed = const {},
      String? drawWinner,
      String? a,
      String? b,
      String? winner,
      Map<String, int> scores = const {'a': 2, 'b': 1},
      bool early = false,
    }) => elevenSample(
      phase: phase,
      first: first,
      picks: picks,
      revealed: revealed,
      drawWinner: drawWinner,
      colorA: a,
      colorB: b,
      winner: winner,
      scores: scores,
      early: early,
      deadline: _deadline,
      characterA: roomCharacters[_character].id,
    );
    const picks = {'a': 7, 'b': 2};
    if (_connecting) return ElevenGameState.initial();
    final public = switch (_scene) {
      _Scene.intro || _Scene.drawMine => sample('drawPick'),
      _Scene.drawOther => sample('drawPick', picks: {'a': 7}),
      _Scene.drawFirst => sample(
        'drawReveal',
        picks: picks,
        revealed: {'a': 7, 'b': 4},
        drawWinner: 'a',
      ),
      _Scene.drawSecond => sample(
        'drawReveal',
        picks: picks,
        revealed: {'a': 3, 'b': 9},
        drawWinner: 'b',
      ),
      _Scene.choose || _Scene.hurry => sample('firstSubmit'),
      _Scene.submitted || _Scene.timeout => sample('secondSubmit', a: 'black'),
      _Scene.preselect => sample('firstSubmit', first: 'b'),
      _Scene.chooseSecond => sample('secondSubmit', first: 'b', b: 'black'),
      _Scene.result => sample(
        'roundResult',
        a: 'black',
        b: 'white',
        winner: 'a',
        scores: {'a': 3, 'b': 1},
      ),
      _Scene.early || _Scene.win => sample(
        'finished',
        winner: 'a',
        scores: {'a': 6, 'b': 2},
        early: _scene == _Scene.early,
      ),
      _Scene.lose => sample('finished', winner: 'b', scores: {'a': 4, 'b': 6}),
      _Scene.draw => sample('finished', scores: {'a': 5, 'b': 5}),
    };
    final sent = switch (_scene) {
      _Scene.submitted || _Scene.result => 7,
      _Scene.timeout => 6,
      _ => null,
    };
    return public.copyWith(
      private: ElevenPrivateSnapshot.fromValue({
        'tiles': [
          for (final tile in const [0, 4, 6, 8, 11, 3, 7])
            if (tile != sent) tile,
        ],
        'played': [9, 5, 1, 2, ?sent],
        if (sent != null)
          'submission': {
            'round': 5,
            'value': sent,
            'auto': _scene == _Scene.timeout,
          },
      }),
    );
  }

  void _play(_Scene scene, {bool fresh = false}) {
    _timer?.cancel();
    setState(() {
      if (fresh) _replay++;
      _scene = scene;
      _submitting = false;
      _connecting = scene == _Scene.intro;
      _revealed = scene != _Scene.early;
      _deadline = _deadlineAfter(scene == _Scene.hurry ? 12 : 47);
      if (scene == _Scene.choose || scene == _Scene.chooseSecond) _selected = 7;
    });
    if (_connecting) {
      if (!fresh) setState(() => _replay++);
      _timer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _connecting = false);
      });
    }
    if (scene == _Scene.early) {
      _timer = Timer(const Duration(milliseconds: 2350), () {
        if (mounted) setState(() => _revealed = true);
      });
    }
  }

  /// 앞 화면을 먼저 그린 뒤 장면을 이어 붙여, 실제 게임처럼 넘어가는 연출을 봅니다.
  void _replayScene() {
    final scene = _scene;
    if (scene == _Scene.intro) return _play(scene);
    final before = switch (scene) {
      _Scene.choose || _Scene.hurry => _Scene.drawFirst,
      _Scene.submitted || _Scene.timeout => _Scene.choose,
      _Scene.chooseSecond => _Scene.preselect,
      _Scene.early || _Scene.win || _Scene.lose || _Scene.draw => _Scene.result,
      _ => _Scene.drawMine,
    };
    _play(before, fresh: true);
    _timer = Timer(const Duration(milliseconds: 500), () => _play(scene));
  }

  void _submit() {
    setState(() => _submitting = true);
    _timer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (_reject) {
        setState(() => _submitting = false);
      } else {
        _play(_Scene.submitted);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: 'ELEVEN 휴대폰',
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
                  onPressed: _replayScene,
                  child: const Text('앞 화면부터 재생'),
                ),
                DropdownButton<int>(
                  value: _character,
                  items: [
                    for (final (index, character) in roomCharacters.indexed)
                      DropdownMenuItem(
                        value: index,
                        child: Text(character.label),
                      ),
                  ],
                  onChanged: (value) => setState(() => _character = value!),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('제출 거절'),
                  selected: _reject,
                  onSelected: (value) => setState(() => _reject = value),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('동작 줄이기'),
                  selected: _still,
                  onSelected: (value) => setState(() => _still = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: _still),
              child: ElevenPhoneNoirView(
                key: ValueKey((_replay, _still)),
                game: game,
                uid: 'a',
                screen: resolveElevenPhoneScreen(
                  game,
                  uid: 'a',
                  gameEndRevealed: _revealed,
                ),
                stage: resolveElevenPhoneStage(game, uid: 'a'),
                selected: _selected,
                submitting: _submitting,
                onSelect: (value) => setState(() => _selected = value),
                onSubmit: _submit,
                onExit: () {},
                rules: (_) => const SizedBox(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
