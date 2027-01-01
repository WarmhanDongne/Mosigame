import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_game_start_gate.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/preview_room.dart';

/// 게임 시작 로딩을 게임마다, 상황마다 확인합니다. 서버 없이 준비 신호만 흉내 냅니다.
///
/// 넓은 창은 태블릿, 좁은 창은 휴대폰(가로로 넓히면 가로 게임) 모양입니다.
///
/// ```bash
/// flutter run -t lib/preview/game_start_loading_preview.dart
/// ```
void main() => runApp(buildGameStartLoadingPreview());

Widget buildGameStartLoadingPreview() => const MosigamePreviewApp(
  title: '게임 시작 로딩',
  home: _GameStartLoadingPreview(),
);

const _games = <(String, String, int)>[
  ('final_call', '파이널콜', 4),
  ('russian_roulette', '러시안 룰렛', 4),
  ('yut', '윷놀이', 4),
  ('strategy_yut', '전략 윷놀이', 4),
  ('heavy_thirteen', '무거운 13', 5),
  ('mafia', '마피아', 6),
  ('liars_poker', '라이어스', 6),
  ('eleven', '일레븐', 2),
];

const _people = <PreviewPlayer>[
  PreviewPlayer('p0', '지우', 'pawn', 0),
  PreviewPlayer('p1', '하준', 'yut', 1),
  PreviewPlayer('p2', '민서', 'chip', 2),
  PreviewPlayer('p3', '서연', 'puzzle', 3),
  PreviewPlayer('p4', '도윤', 'bell', 4),
  PreviewPlayer('p5', '유나', 'card', 5),
];

enum _Case {
  normal('보통'),
  oneLate('한 명이 늦을 때'),
  offline('인터넷이 끊겼을 때');

  const _Case(this.label);

  final String label;
}

class _GameStartLoadingPreview extends StatefulWidget {
  const _GameStartLoadingPreview();

  @override
  State<_GameStartLoadingPreview> createState() =>
      _GameStartLoadingPreviewState();
}

class _GameStartLoadingPreviewState extends State<_GameStartLoadingPreview> {
  (String, String, int) _game = _games.first;
  _Case _case = _Case.normal;
  int _run = 0;
  late GameRecoverySession _session;
  late PreviewRoom _room;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _stop() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _after(int ms, VoidCallback run) =>
      _timers.add(Timer(Duration(milliseconds: ms), run));

  List<GameRoomPlayer> _players({required bool allOnline}) => [
    for (final (i, player) in _people.take(_game.$3).indexed)
      i == 1 && !allOnline
          ? PreviewPlayer(
              player.uid,
              player.nickname,
              player.characterId,
              player.seatIndex,
              isConnected: false,
            )
          : player,
  ];

  void _start() {
    _stop();
    final session = _session = GameRecoverySession();
    final slow = _case == _Case.oneLate;
    _room = PreviewRoom(
      gameId: _game.$1,
      people: _players(allOnline: !slow),
    );
    _run++;
    session.retry = () {
      _case = _Case.normal;
      session
        ..recoveryError = null
        ..changed();
      _after(900, () => _ready(session));
    };
    if (_case == _Case.offline) {
      _after(1500, () {
        session
          ..recoveryError = 'offline'
          ..changed();
      });
      return;
    }
    _after(900, () {
      session
        ..localUsable = true
        ..changed();
    });
    if (slow) {
      _after(3600, () => _room.setPlayers(_players(allOnline: true)));
    }
    _after(slow ? 4400 : 1900, () => _ready(session));
  }

  void _ready(GameRecoverySession session) => session
    ..localUsable = true
    ..serverConfirmed = true
    ..paused = false
    ..changed();

  void _change(VoidCallback change) => setState(() {
    change();
    _start();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '게임 시작 로딩',
          child: Row(
            spacing: 8,
            children: [
              for (final game in _games)
                ChoiceChip(
                  label: Text(game.$2),
                  selected: _game == game,
                  onSelected: (_) => _change(() => _game = game),
                ),
              for (final item in _Case.values)
                ChoiceChip(
                  label: Text(item.label),
                  selected: _case == item,
                  onSelected: (_) => _change(() => _case = item),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            key: ValueKey(_run),
            builder: (_, constraints) =>
                constraints.biggest.shortestSide >= 560 ? _tablet() : _phone(),
          ),
        ),
      ],
    ),
  );

  LobbyGameView get _view =>
      LobbyGameView(id: _game.$1, name: _game.$2, players: '', playTime: 0);

  Widget get _behind => const Center(child: Text('게임 화면'));

  Widget _tablet() => TabletGameStartGate(
    session: _session,
    roomCode: _room.roomCode,
    skin: LobbySeatSkin(game: _view, people: _room),
    layout: PlayerLayoutModel(
      players: [
        for (final player in _room.players)
          PlayerLayoutPlayer(
            uid: player.uid,
            nickname: player.nickname,
            characterId: player.characterId,
            seatIndex: player.seatIndex,
          ),
      ],
    ),
    child: _behind,
  );

  Widget _phone() => GameStartGate(
    session: _session,
    limit: GameStartSpec.phoneLimit,
    loading: (_, stage) => PhoneGameStartLoading(
      game: _view,
      room: _room,
      uid: 'p0',
      stage: stage,
    ),
    child: _behind,
  );
}
