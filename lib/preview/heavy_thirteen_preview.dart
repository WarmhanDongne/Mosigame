import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_heavy_thirteen/phone/phone_board.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:game_heavy_thirteen/tablet/tablet_board.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:project00/preview/support/game_play_preview.dart';
import 'package:project00/preview/support/heavy_preview_server.dart';
import 'package:project00/preview/support/preview_chrome.dart';

/// 무거운 13을 서버 없이 태블릿과 휴대폰으로 함께 확인합니다.
///
/// ```bash
/// flutter run -t lib/preview/heavy_thirteen_preview.dart
/// ```
void main() {
  // 가짜 서버는 이 기기의 시계를 쓰므로 보정이 끝난 것으로 둡니다.
  ServerClock.debugSetOffset(0);
  runApp(const HeavyThirteenPreview());
}

class HeavyThirteenPreview extends StatefulWidget {
  const HeavyThirteenPreview({super.key});

  @override
  State<HeavyThirteenPreview> createState() => _HeavyThirteenPreviewState();
}

class _HeavyThirteenPreviewState extends State<HeavyThirteenPreview> {
  static const _commands = HeavyCommands();
  late HeavyPreviewServer _server = HeavyPreviewServer(players: 6);
  Timer? _others;
  static const _phone = 'p0';
  bool _corners = true;
  bool _auto = true;

  @override
  void initState() {
    super.initState();
    _others = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (_auto) _server.auto(_phone);
    });
  }

  @override
  void dispose() {
    _others?.cancel();
    super.dispose();
  }

  void _stage(List<List<int>> loads, {int round = 4}) => _server.stage(
    loads,
    round: round,
    pen: {for (final (i, uid) in _server.uids.indexed) uid: (i * 3) % 7},
  );

  @override
  Widget build(BuildContext context) => MosigamePreviewApp(
    title: '무거운 13 Preview',
    home: Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: '무거운 13',
            child: Wrap(
              spacing: 8,
              children: [
                for (final count in HeavyRules.players)
                  ChoiceChip(
                    label: Text('$count명'),
                    selected: _server.players == count,
                    onSelected: (_) => setState(
                      () => _server = HeavyPreviewServer(players: count),
                    ),
                  ),
                ChoiceChip(
                  label: Text(_corners ? '모서리에 앉기' : '면에 앉기'),
                  selected: _corners,
                  onSelected: (value) => setState(() => _corners = value),
                ),
                ChoiceChip(
                  label: const Text('나머지 자동'),
                  selected: _auto,
                  onSelected: (value) => setState(() => _auto = value),
                ),
                ActionChip(
                  label: const Text('거의 가득'),
                  onPressed: () => _stage(const [
                    [5, 3, 4],
                    [6, 5],
                    [4, 2, 6],
                  ]),
                ),
                ActionChip(
                  label: const Text('마지막 라운드'),
                  onPressed: () => _stage(const [
                    [3, 1],
                    [2],
                    [4, 0],
                  ], round: 14),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: GamePlayPreviewDevice(
                    key: ValueKey(
                      'tablet-$_corners-${identityHashCode(_server)}',
                    ),
                    server: _server,
                    commands: _commands,
                    uid: null,
                    child: HeavyTabletGame(
                      commands: _commands,
                      roomCode: GamePlayPreviewServer.roomCode,
                      provider: PreviewRoom(),
                      corners: _corners,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 390,
                  child: GamePlayPreviewDevice(
                    key: ValueKey('$_phone-${identityHashCode(_server)}'),
                    server: _server,
                    commands: _commands,
                    uid: _phone,
                    child: HeavyPhoneGame(
                      commands: _commands,
                      roomCode: GamePlayPreviewServer.roomCode,
                      onExitRoom: () async => false,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
