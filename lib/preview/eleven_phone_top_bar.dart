// #292 ELEVEN 휴대폰 상단 줄 Preview.
// 실제 게임 화면 위젯(ElevenPhoneNoirView)을 Firebase 없이 고정 snapshot으로 그립니다.
// 캐릭터 있음/없음, 점수(나:상대) 0:0·5:3·3:5, 내 차례/상대 차례, 4개 언어,
// P02~P07·G6·G7 상태를 바꿔 가며 점수 칩 두 프로필과 상태 문구 맞춤을 확인합니다.
// 남은 시간(42/10/5초)을 바꿔 타이머 칩(#291)의 10초 경고가 상단 줄 안에 맞는지도 봅니다.
//
// 실행: flutter run -t lib/preview/eleven_phone_top_bar.dart
import 'package:flutter/material.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/services/private_state_mapper.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenPhoneTopBarPreview());

Widget buildElevenPhoneTopBarPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 휴대폰 상단 줄 Preview',
  home: _TopBarPreview(),
);

/// 화면 상태. [turnHolder]는 “내 차례”를 고를 때 보는 사람이고, “상대 차례”는 반대편 uid로
/// 같은 서버 상태를 봅니다(P02↔P03, P05↔P04처럼 화면이 실제 규칙대로 바뀝니다).
enum _Scenario {
  p02('P02 선공 고르는 중', 'a'),
  p03('P03 후공 미리 고르기', 'b'),
  p04('P04 선공 제출 후 대기', 'a'),
  p05('P05 후공 고르는 중', 'b'),
  p06('P06 자동 제출', 'b'),
  p07('P07 마지막 타일', 'a'),
  g6('G6 결과 확인 대기', 'a'),
  g7('G7 조기 종료', 'a');

  const _Scenario(this.label, this.defaultViewer);
  final String label;
  final String defaultViewer;
}

enum _Score {
  zero('0 : 0', 0, 0),
  ahead('5 : 3', 5, 3),
  behind('3 : 5', 3, 5);

  const _Score(this.label, this.mine, this.theirs);
  final String label;
  final int mine;
  final int theirs;
}

const _locales = <(String, Locale)>[
  ('한국어', Locale('ko')),
  ('English', Locale('en')),
  ('简体', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
  ('繁體', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')),
];

class _TopBarPreview extends StatefulWidget {
  const _TopBarPreview();

  @override
  State<_TopBarPreview> createState() => _TopBarPreviewState();
}

class _TopBarPreviewState extends State<_TopBarPreview> {
  _Scenario _scenario = _Scenario.p05;
  _Score _score = _Score.ahead;
  bool _characters = true;
  bool _myTurn = true;
  int _locale = 0;
  int? _selected = 7;
  int _remainingSeconds = 42;

  String get _viewer => _myTurn
      ? _scenario.defaultViewer
      : (_scenario.defaultViewer == 'a' ? 'b' : 'a');

  ElevenGameState get _game {
    final viewer = _viewer;
    final other = viewer == 'a' ? 'b' : 'a';
    final deadline = ServerClock.nowMillis() + _remainingSeconds * 1000;
    final public = <String, Object?>{
      'status': 'playing',
      'round': 5,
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
      'scores': {viewer: _score.mine, other: _score.theirs},
      ...switch (_scenario) {
        _Scenario.p02 || _Scenario.p03 => {
          'phase': 'firstSubmit',
          'turnUid': 'a',
          'turnDeadlineAt': deadline,
        },
        _Scenario.p04 || _Scenario.p05 => {
          'phase': 'secondSubmit',
          'turnUid': 'b',
          'turnDeadlineAt': deadline,
          'currentRound': {'round': 5, 'firstColor': 'black'},
        },
        _Scenario.p06 => {'phase': 'secondSubmit'},
        _Scenario.p07 => {
          'phase': 'firstSubmit',
          'turnUid': 'a',
          'round': 11,
          'turnDeadlineAt': deadline,
        },
        _Scenario.g6 => {
          'phase': 'roundResult',
          'currentRound': {
            'round': 5,
            'firstColor': 'black',
            'secondColor': 'white',
          },
          'lastRoundResult': {'round': 5, 'winnerUid': 'a'},
        },
        _Scenario.g7 => {
          'status': 'finished',
          'phase': 'finished',
          'winnerUid': 'a',
          'finishReason': 'winner',
          'finishDetail': 'earlyEnd',
        },
      },
    };
    final private = switch (_scenario) {
      _Scenario.p04 when viewer == 'a' => {
        'tiles': [0, 2, 11, 5, 7, 9],
        'played': [1, 4, 3, 8, 6],
        'submission': {'round': 5, 'value': 6, 'auto': false},
      },
      _Scenario.p06 => {
        'tiles': [4, 6, 8, 11, 3, 7],
        'played': [9, 5, 1, 2, 0],
        'submission': {'round': 5, 'value': 0, 'auto': true},
      },
      _Scenario.p07 => {
        'tiles': [11],
        'played': [9, 5, 1, 2, 0, 4, 3, 6, 7, 8],
      },
      _ => {
        'tiles': [0, 4, 6, 8, 11, 3, 7],
        'played': [9, 5, 1, 2],
      },
    };
    return ElevenGameState.initial().copyWith(
      loading: false,
      public: ElevenPublicSnapshot.fromValue(public),
      private: ElevenPrivateSnapshot.fromValue(private),
    );
  }

  void _set(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) {
    GameLocale.current = _locales[_locale].$2;
    final game = _game;
    final viewer = _viewer;
    final screen = resolveElevenPhoneScreen(
      game,
      uid: viewer,
      gameEndRevealed: _scenario != _Scenario.g7,
    );
    final stage = resolveElevenPhoneStage(game, uid: viewer);
    return Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: '휴대폰 상단 줄 · ${screen.id ?? screen.name}',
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
                  DropdownButton<_Scenario>(
                    value: _scenario,
                    items: [
                      for (final item in _Scenario.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) => _set(() {
                      _scenario = value!;
                      _myTurn = true;
                    }),
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('내 차례')),
                      ButtonSegment(value: false, label: Text('상대 차례')),
                    ],
                    selected: {_myTurn},
                    onSelectionChanged: (value) =>
                        _set(() => _myTurn = value.single),
                  ),
                  SegmentedButton<_Score>(
                    segments: [
                      for (final item in _Score.values)
                        ButtonSegment(value: item, label: Text(item.label)),
                    ],
                    selected: {_score},
                    onSelectionChanged: (value) =>
                        _set(() => _score = value.single),
                  ),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 42, label: Text('42초')),
                      ButtonSegment(value: 10, label: Text('10초')),
                      ButtonSegment(value: 5, label: Text('5초')),
                    ],
                    selected: {_remainingSeconds},
                    onSelectionChanged: (value) =>
                        _set(() => _remainingSeconds = value.single),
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
              key: ValueKey(
                '$_scenario-$viewer-$_score-$_characters-$_locale-$_remainingSeconds',
              ),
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
