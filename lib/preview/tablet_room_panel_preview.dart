import 'dart:async';

import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'support/palette_preview_app.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildTabletRoomPanelPreview());

Widget buildTabletRoomPanelPreview() => PalettePreviewApp(
  title: '태블릿 방 패널 Preview',
  builder: (_) => const _TabletRoomPanelPreview(),
);

class _TabletRoomPanelPreview extends StatefulWidget {
  const _TabletRoomPanelPreview();

  @override
  State<_TabletRoomPanelPreview> createState() =>
      _TabletRoomPanelPreviewState();
}

class _TabletRoomPanelPreviewState extends State<_TabletRoomPanelPreview> {
  late final _PreviewRoomProvider _room = _PreviewRoomProvider()
    ..roomCode = 'ABCDE'
    ..players = _players.take(3).toList();
  int _feedback = 0;
  bool _detailOpen = false;

  static final _players = [
    _player('p1', '물안경', 'kindbear'),
    _player('p2', '아주긴닉네임', 'bee'),
    _player('p3', '용접공', 'hedgehog', connected: false),
    _player('p4', '양동이', 'whale', joinedNow: true),
  ];

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: 'tablet_room_panel.dart',
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(_detailOpen ? '설명 보기 · 오른쪽 UI 유지' : '로비 · 오른쪽 UI'),
              FilledButton.tonal(
                onPressed: () {
                  final opening = !_detailOpen;
                  setState(() => _detailOpen = opening);
                  unawaited(
                    opening
                        ? _room.selectGame('russian_roulette')
                        : _room.clearSelectedGame(),
                  );
                },
                child: Text(_detailOpen ? '로비로 돌아가기' : '설명 보기'),
              ),
              FilledButton.tonal(
                onPressed: () => _room.showEmpty(),
                child: const Text('빈 방'),
              ),
              FilledButton.tonal(
                onPressed: () => _room.showPlayers(_players.take(3)),
                child: const Text('참가자 3명'),
              ),
              FilledButton.tonal(
                onPressed: () => _room.addNew(_players.last),
                child: const Text('NEW 추가'),
              ),
              FilledButton.tonal(
                onPressed: _room.toggleThirdConnection,
                child: const Text('연결 상태 전환'),
              ),
              FilledButton.tonal(
                onPressed: () => setState(() => _feedback++),
                child: const Text('인원 부족 효과'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: context.mosiColor(MosiColors.violet),
            child: Center(
              child: SizedBox(
                width: 380,
                child: TabletRoomPanel(
                  provider: _room,
                  onStart: () => setState(() => _feedback++),
                  insufficientPlayersFeedback: _feedback,
                  deep: context.mosiColor(MosiColors.navy),
                  coverGemColor: context.mosiColor(MosiColors.sun),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

RoomPlayer _player(
  String uid,
  String nickname,
  String characterId, {
  bool connected = true,
  bool joinedNow = false,
}) => RoomPlayer(
  uid: uid,
  nickname: nickname,
  characterId: characterId,
  isConnected: connected,
  seatIndex: -1,
  role: 'player',
  status: 'active',
  joinedAt: joinedNow ? DateTime.now() : null,
  penaltyAttemptCount: 0,
);

class _PreviewRoomProvider extends RoomProvider {
  // Preview는 Firebase Auth 대신 고정된 진행자 UID를 사용합니다.
  _PreviewRoomProvider()
    : super(
        service: _PreviewRoomService(),
        gameService: _PreviewGameService(),
        // ignore: invalid_use_of_visible_for_testing_member
        currentUidReader: () => 'preview-controller',
      );

  void showEmpty() {
    roomCode = null;
    players = [];
    notifyListeners();
  }

  void showPlayers(Iterable<RoomPlayer> value) {
    roomCode = 'ABCDE';
    players = value.toList();
    notifyListeners();
  }

  void addNew(RoomPlayer player) {
    roomCode = 'ABCDE';
    if (players.any((item) => item.uid == player.uid)) return;
    players = [...players, player];
    notifyListeners();
  }

  void toggleThirdConnection() {
    if (players.length < 3) return;
    players = [
      for (var index = 0; index < players.length; index++)
        if (index == 2)
          RoomPlayer(
            uid: players[index].uid,
            nickname: players[index].nickname,
            characterId: players[index].characterId,
            isConnected: !players[index].isConnected,
            seatIndex: players[index].seatIndex,
            role: players[index].role,
            status: players[index].status,
            penaltyAttemptCount: players[index].penaltyAttemptCount,
          )
        else
          players[index],
    ];
    notifyListeners();
  }

  @override
  Future<void> createRoom() async {
    roomCode = 'ABCDE';
    notifyListeners();
  }

  @override
  Future<void> closeRoom() async => showEmpty();

  @override
  Future<bool> removePlayer(String uid) async {
    players = players.where((player) => player.uid != uid).toList();
    notifyListeners();
    return true;
  }
}

class _PreviewRoomService implements RoomService {
  @override
  Future<void> selectGame({required String roomCode, String? gameId}) =>
      Future<void>.delayed(const Duration(milliseconds: 900));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PreviewGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
