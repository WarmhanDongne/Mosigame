import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/session/game_play_session.dart';

/// 미리보기용 가짜 서버입니다. 게임마다 규칙을 이어받아 채웁니다.
abstract class GamePlayPreviewServer extends ChangeNotifier {
  static const roomCode = 'PRVEW';
  static const names = ['지우', '하준', '민서', '서연', '도윤', '유나', '시우', '하린'];
  static const characters = [
    'cat',
    'bee',
    'dubaicookie',
    'kindbear',
    'eiffel',
    'owl',
    'hedgehog',
    'macaron',
  ];

  /// 모두에게 보이는 상태입니다.
  Map<String, dynamic> get publicState;

  /// 한 사람만 보는 상태입니다.
  Map<String, dynamic> privateFor(String uid);

  /// 앱이 보낸 명령입니다. 규칙에 맞지 않으면 false를 돌려줍니다.
  bool handle(String uid, String command, Map<String, Object?> data);
  void restart();

  static int get now => DateTime.now().millisecondsSinceEpoch;

  static Map<String, dynamic> seats(int count) => {
    for (var i = 0; i < count; i++)
      'p$i': {
        'uid': 'p$i',
        'nickname': names[i],
        'characterId': characters[i],
        'seatIndex': i,
        'status': 'alive',
      },
  };
}

/// 가짜 서버에 이어 붙인 기기 하나입니다. [uid]가 없으면 태블릿입니다.
class GamePlayPreviewDevice extends StatelessWidget {
  const GamePlayPreviewDevice({
    super.key,
    required this.server,
    required this.commands,
    required this.uid,
    required this.child,
  });

  final GamePlayPreviewServer server;
  final GamePlayCommands commands;
  final String? uid;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final me = uid ?? 'tablet';
    final args = GamePlayArgs(
      commands: commands,
      roomCode: GamePlayPreviewServer.roomCode,
      uid: me,
      watchPrivate: uid != null,
    );
    return ProviderScope(
      key: ValueKey('$me-${identityHashCode(server)}'),
      overrides: [
        gamePlayUidProvider.overrideWithValue(me),
        gamePlaySessionProvider(
          args,
        ).overrideWith(() => _PreviewSession(args, server)),
      ],
      child: child,
    );
  }
}

class _PreviewSession extends GamePlayController {
  _PreviewSession(super.args, this.server);
  final GamePlayPreviewServer server;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  GamePlayState build() {
    server.addListener(_pull);
    ref.onDispose(() => server.removeListener(_pull));
    return _read();
  }

  GamePlayState _read() => GamePlayState(
    loading: false,
    publicState: Map<String, dynamic>.from(server.publicState),
    privateState: server.privateFor(args.uid),
  );

  void _pull() => state = _read();

  @override
  Future<bool> send(
    String command, [
    Map<String, Object?> data = const {},
  ]) async => server.handle(args.uid, command, data);

  @override
  Future<bool> restart() async {
    server.restart();
    return true;
  }

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class PreviewRoom extends ChangeNotifier implements GameRoomContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
