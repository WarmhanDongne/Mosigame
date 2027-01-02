import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/phone/phone_board.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';
import 'package:game_mafia/tablet/tablet_board.dart';
import 'package:project00/preview/support/game_play_preview.dart';
import 'package:project00/preview/support/mafia_preview_server.dart';
import 'package:project00/preview/support/preview_chrome.dart';

/// 마피아를 서버 없이 태블릿과 휴대폰으로 함께 확인합니다.
///
/// ```bash
/// flutter run -t lib/preview/mafia_preview.dart
/// ```
void main() {
  // 가짜 서버는 이 기기의 시계를 쓰므로 보정이 끝난 것으로 둡니다.
  ServerClock.debugSetOffset(0);
  runApp(const MafiaPreview());
}

class MafiaPreview extends StatefulWidget {
  const MafiaPreview({super.key});

  @override
  State<MafiaPreview> createState() => _MafiaPreviewState();
}

class _MafiaPreviewState extends State<MafiaPreview> {
  static const _commands = MafiaCommands();
  static const _phone = 'p0';
  var _server = MafiaPreviewServer(players: 7);
  Timer? _others;
  bool _corners = true;
  bool _auto = true;
  bool _tv = false;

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

  void _open(int players, MafiaRole role) => setState(
    () => _server = MafiaPreviewServer(players: players, myRole: role),
  );

  @override
  Widget build(BuildContext context) => MosigamePreviewApp(
    title: '마피아 Preview',
    home: Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: '마피아',
            child: Wrap(
              spacing: 8,
              children: [
                for (final count in MafiaTiming.players)
                  ChoiceChip(
                    label: Text('$count명'),
                    selected: _server.players == count,
                    onSelected: (_) => _open(count, _server.myRole),
                  ),
                for (final role in MafiaRole.values)
                  ChoiceChip(
                    label: Text(MafiaCopy.role(role)),
                    selected: _server.myRole == role,
                    onSelected: (_) => _open(_server.players, role),
                  ),
                ChoiceChip(
                  label: Text(_corners ? '모서리에 앉기' : '면에 앉기'),
                  selected: _corners,
                  onSelected: (value) => setState(() => _corners = value),
                ),
                ChoiceChip(
                  label: const Text('TV로 보기'),
                  selected: _tv,
                  onSelected: (value) => setState(() => _tv = value),
                ),
                ChoiceChip(
                  label: const Text('나머지 자동'),
                  selected: _auto,
                  onSelected: (value) => setState(() => _auto = value),
                ),
                ActionChip(
                  label: const Text('다음 단계'),
                  onPressed: () => _server.advance(),
                ),
                ActionChip(
                  label: const Text('시민 승리'),
                  onPressed: () => _server.finish(mafiaWon: false),
                ),
                ActionChip(
                  label: const Text('마피아 승리'),
                  onPressed: () => _server.finish(mafiaWon: true),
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
                    child: MafiaTabletGame(
                      commands: _commands,
                      roomCode: GamePlayPreviewServer.roomCode,
                      provider: PreviewRoom(),
                      corners: _corners,
                      sameSide: _tv,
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
                    child: MafiaPhoneGame(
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
