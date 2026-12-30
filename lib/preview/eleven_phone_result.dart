// #365 ELEVEN 휴대폰 게임 종료 화면 Preview.
// 실제 게임 화면 위젯(ElevenPhoneNoirView)을 Firebase 없이 고정 snapshot으로 그립니다.
// P08 이긴 사람(A) · P09 진 사람(B) · P10 무승부(A·B 공통)를 바꿔 가며
// 상단 줄(점수 칩·?·나가기)이 없는지, 승자·무승부 표시가 시안과 같은지 확인합니다.
// 비교용으로 게임 진행 중 화면(P05)도 고를 수 있습니다. 진행 중 화면은 상단 줄이 그대로입니다.
//
// 실행: flutter run -t lib/preview/eleven_phone_result.dart
import 'package:flutter/material.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/private_state_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenPhoneResultPreview());

Widget buildElevenPhoneResultPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 휴대폰 게임 종료 화면 Preview',
  home: _ResultPreview(),
);

enum _Scenario {
  p08Winner('P08 이긴 사람 (A)', 'a'),
  p09Loser('P09 진 사람 (B)', 'b'),
  p10DrawA('P10 무승부 · A 휴대폰', 'a'),
  p10DrawB('P10 무승부 · B 휴대폰', 'b'),
  p05Playing('비교: P05 진행 중 (상단 줄 있음)', 'b');

  const _Scenario(this.label, this.viewer);
  final String label;
  final String viewer;

  bool get isDraw => this == p10DrawA || this == p10DrawB;
  bool get isPlaying => this == p05Playing;
}

const _locales = <(String, Locale)>[
  ('한국어', Locale('ko')),
  ('English', Locale('en')),
  ('简体', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
  ('繁體', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')),
];

class _ResultPreview extends StatefulWidget {
  const _ResultPreview();

  @override
  State<_ResultPreview> createState() => _ResultPreviewState();
}

class _ResultPreviewState extends State<_ResultPreview> {
  _Scenario _scenario = _Scenario.p08Winner;
  bool _characters = true;
  int _locale = 0;
  int? _selected = 7;

  ElevenGameState get _game {
    final scores = _scenario.isDraw
        ? {'a': 5, 'b': 5}
        : _scenario.isPlaying
        ? {'a': 3, 'b': 2}
        : {'a': 6, 'b': 4};
    final public = <String, Object?>{
      'round': 11,
      'firstUid': 'a',
      'secondUid': 'b',
      'players': {
        'a': {
          'uid': 'a',
          'nickname': 'A',
          'seatIndex': 0,
          if (_characters) 'characterId': 'bear',
        },
        'b': {
          'uid': 'b',
          'nickname': 'B',
          'seatIndex': 1,
          if (_characters) 'characterId': 'bee',
        },
      },
      'scores': scores,
      if (_scenario.isPlaying) ...{
        'status': 'playing',
        'round': 5,
        'phase': 'secondSubmit',
        'turnUid': 'b',
        'turnDeadlineAt': ServerClock.nowMillis() + 42000,
        'currentRound': {'round': 5, 'firstColor': 'black'},
      } else ...{
        'status': 'finished',
        'phase': 'finished',
        'finishReason': _scenario.isDraw ? 'draw' : 'winner',
        'winnerUid': _scenario.isDraw ? null : 'a',
      },
    };
    return ElevenGameState.initial().copyWith(
      loading: false,
      public: ElevenPublicSnapshot.fromValue(public),
      private: ElevenPrivateSnapshot.fromValue(const {
        'tiles': [0, 4, 6, 8, 11, 3, 7],
        'played': [9, 5, 1, 2],
      }),
    );
  }

  void _set(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _locales[_locale].$2;
    final game = _game;
    final viewer = _scenario.viewer;
    final screen = resolveElevenPhoneScreen(
      game,
      uid: viewer,
      gameEndRevealed: true,
    );
    final stage = resolveElevenPhoneStage(game, uid: viewer);
    return Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: '휴대폰 게임 종료 · ${screen.id ?? screen.name}',
            child: Text(
              _scenario.label,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<_Scenario>(
                    segments: [
                      for (final item in _Scenario.values)
                        ButtonSegment(value: item, label: Text(item.label)),
                    ],
                    selected: {_scenario},
                    onSelectionChanged: (value) =>
                        _set(() => _scenario = value.single),
                  ),
                  FilterChip(
                    label: const Text('캐릭터 얼굴'),
                    selected: _characters,
                    onSelected: (value) => _set(() => _characters = value),
                  ),
                  SegmentedButton<int>(
                    segments: [
                      for (var i = 0; i < _locales.length; i++)
                        ButtonSegment(value: i, label: Text(_locales[i].$1)),
                    ],
                    selected: {_locale},
                    onSelectionChanged: (value) =>
                        _set(() => _locale = value.single),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ElevenPhoneNoirView(
              key: ValueKey('$_scenario-$_characters-$_locale'),
              game: game,
              uid: viewer,
              screen: screen,
              stage: stage,
              selected: _selected,
              submitting: false,
              onSelect: (value) => _set(() => _selected = value),
              onSubmit: () {},
              onExit: () {},
              rules: (_) => const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}
