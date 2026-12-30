import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_yut/preview.dart';
import 'package:project00/preview/support/preview_chrome.dart';
import 'package:project00/preview/support/yut_preview_server.dart';

/// 윷놀이·전략 윷놀이를 서버 없이 태블릿과 휴대폰으로 함께 확인합니다.
///
/// ```bash
/// flutter run -t lib/preview/yut_hanok_preview.dart
/// ```
void main() {
  // 가짜 서버는 이 기기의 시계를 씁니다. 보정이 끝난 것으로 두어야 마감이 지났을 때
  // 실제 앱처럼 시간 초과가 돕니다.
  ServerClock.debugSetOffset(0);
  runApp(const YutHanokPreview());
}

class YutHanokPreview extends StatefulWidget {
  const YutHanokPreview({super.key});

  @override
  State<YutHanokPreview> createState() => _YutHanokPreviewState();
}

class _YutHanokPreviewState extends State<YutHanokPreview> {
  late YutPreviewServer _server = YutPreviewServer(gameId: 'yut', players: 4);
  String _phone = 'a';
  bool _corners = true;
  Timer? _others;

  @override
  void initState() {
    super.initState();
    // 내 휴대폰이 아닌 사람들은 스스로 진행합니다.
    _others = Timer.periodic(const Duration(milliseconds: 6500), (_) {
      final state = _server.state;
      if (state['status'] != 'playing') return;
      // 시작 장면이 끝난 뒤부터 둡니다.
      final age =
          DateTime.now().millisecondsSinceEpoch - (state['startedAt'] as int);
      if (age < 12000) return;
      if (state['phase'] == 'selecting') {
        for (final uid in YutPreviewServer.uids) {
          if (uid != _phone &&
              _server.privateFor(uid)['choiceSubmitted'] != true) {
            _server.choose(uid, DateTime.now().microsecond.isEven);
          }
        }
      } else if (_server.turnUid != _phone) {
        _server.auto();
      }
    });
  }

  @override
  void dispose() {
    _others?.cancel();
    super.dispose();
  }

  void _change(String gameId, int players) => setState(() {
    _server = YutPreviewServer(gameId: gameId, players: players);
    _phone = 'a';
  });

  @override
  Widget build(BuildContext context) => MosigamePreviewApp(
    title: '윷놀이 Preview',
    home: Scaffold(
      body: Column(
        children: [
          PreviewControlBar(
            title: '윷놀이',
            child: Wrap(
              spacing: 8,
              children: [
                for (final count in const [2, 3, 4])
                  ChoiceChip(
                    label: Text('일반 $count명'),
                    selected: !_server.strategy && _server.players == count,
                    onSelected: (_) => _change('yut', count),
                  ),
                ChoiceChip(
                  label: const Text('전략 4명'),
                  selected: _server.strategy,
                  onSelected: (_) => _change('strategy_yut', 4),
                ),
                ChoiceChip(
                  label: Text(_corners ? '모서리에 앉기' : '면에 앉기'),
                  selected: _corners,
                  onSelected: (value) => setState(() => _corners = value),
                ),
                ActionChip(
                  label: const Text('말 겹치기'),
                  onPressed: () => _server.crowd(),
                ),
                if (_server.strategy) ...[
                  ActionChip(
                    label: const Text('천국 한 칸 앞'),
                    onPressed: () => _server.near(YutFate.heaven),
                  ),
                  ActionChip(
                    label: const Text('지옥 한 칸 앞'),
                    onPressed: () => _server.near(YutFate.hell),
                  ),
                  ActionChip(
                    label: const Text('한 명 나감'),
                    onPressed: () => _server.leaveOne(),
                  ),
                ],
                for (final uid in YutPreviewServer.uids.take(_server.players))
                  ChoiceChip(
                    label: Text('휴대폰 ${uid.toUpperCase()}'),
                    selected: _phone == uid,
                    onSelected: (_) => setState(() => _phone = uid),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: YutPreviewDevice(
                    key: ValueKey(
                      'tablet-$_corners-${identityHashCode(_server)}',
                    ),
                    server: _server,
                    uid: null,
                    corners: _corners,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 390,
                  child: YutPreviewDevice(
                    key: ValueKey('$_phone-${identityHashCode(_server)}'),
                    server: _server,
                    uid: _phone,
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

/// 가짜 서버에 이어 붙인 기기 하나입니다. [uid]가 없으면 태블릿입니다.
class YutPreviewDevice extends StatelessWidget {
  const YutPreviewDevice({
    super.key,
    required this.server,
    required this.uid,
    this.corners = true,
  });
  final YutPreviewServer server;
  final bool corners;
  final String? uid;

  @override
  Widget build(BuildContext context) {
    final me = uid ?? 'tablet';
    final args = YutSessionArgs(
      roomCode: 'YUTYU',
      uid: me,
      watchPrivate: uid != null,
    );
    return ProviderScope(
      key: ValueKey('$me-${identityHashCode(server)}'),
      overrides: [
        yutUidProvider.overrideWithValue(me),
        yutServiceProvider.overrideWithValue(
          YutService(
            command: YutPreviewCommands(server, me),
            query: YutPreviewQueries(),
          ),
        ),
        yutSessionProvider(
          args,
        ).overrideWith(() => _PreviewSession(args, server)),
      ],
      child: uid == null
          ? HanokTabletScreen(
              roomCode: 'YUTYU',
              provider: _PreviewRoom(),
              gameId: server.gameId,
              seatLayoutMode: corners
                  ? SeatLayoutMode.corners
                  : SeatLayoutMode.sides,
            )
          : HanokPhoneScreen(
              roomCode: 'YUTYU',
              provider: _PreviewRoom(),
              gameId: server.gameId,
              onExitRoom: () async => false,
            ),
    );
  }
}

class _PreviewSession extends YutSessionController {
  _PreviewSession(super.args, this.server);
  final YutPreviewServer server;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  YutSessionState build() {
    server.addListener(_pull);
    ref.onDispose(() => server.removeListener(_pull));
    return _read();
  }

  YutSessionState _read() => YutSessionState(
    loading: false,
    publicState: Map<String, dynamic>.from(server.state),
    privateState: server.privateFor(args.uid),
  );

  void _pull() => state = _read();

  @override
  Future<bool> execute(Future<Object?> Function() command) async {
    await command();
    return true;
  }

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _PreviewRoom extends ChangeNotifier implements GameRoomContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
