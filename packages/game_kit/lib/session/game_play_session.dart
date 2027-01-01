// [game_play_session.dart] 는 공개·개인 상태를 그대로 받아 그리는 게임이 함께 쓰는 세션 파일이다.
//
// - [Package] : 공용(무거운 13·마피아·윷놀이·러시안 룰렛)
// - [Command] : 함수 이름([GamePlayCommands])과 보내기([GamePlayCommandService])
// - [State]   : 서버에서 받은 공개·개인 상태([GamePlayState])
// - [Provider] : 방·사용자·기기마다 하나인 세션([gamePlaySessionProvider])
//
// 즉, 새 게임이 구독·재전송·중단 처리를 다시 쓰지 않고 화면과 규칙만 채우게 하는 파일이다.
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/recovery/models/game_interruption.dart';
import 'package:game_kit/recovery/models/game_session_state.dart';
import 'package:game_kit/recovery/providers/game_session_controller.dart';
import 'package:game_kit/recovery/services/game_interruption_command_service.dart';
import 'package:game_kit/services/game_command_service.dart';
import 'package:game_kit/services/game_query_service.dart';

/// 게임이 쓰는 서버 함수 이름입니다. 게임마다 `<Game>Commands`에 상수로 적습니다.
@immutable
class GamePlayCommands {
  const GamePlayCommands({
    required this.gameId,
    required this.start,
    required this.end,
    required this.timeout,
  });

  final String gameId;
  final String start;
  final String end;

  /// 제한 시간이 지났음을 태블릿이 알리는 명령입니다.
  final String timeout;
}

/// [GamePlayCommands]의 이름으로 서버에 명령을 보냅니다.
class GamePlayCommandService extends GameCommandService {
  GamePlayCommandService({super.functions});

  Future<Map<String, dynamic>> startGame(
    GamePlayCommands commands,
    String roomCode, {
    bool restart = false,
  }) => invoke(commands.start, {
    'roomCode': roomCode,
    'commandId': commandId('start'),
    if (restart) 'restart': true,
  });

  /// 서버가 `commandId`로 한 번만 처리하므로 일시적인 오류에는 다시 보냅니다.
  Future<Map<String, dynamic>> send(
    String roomCode,
    String command, [
    Map<String, Object?> data = const {},
  ]) => invoke(command, {
    ...data,
    'roomCode': roomCode,
    'commandId': commandId('play'),
  }, retryTransientFailure: true);
}

class GamePlayQueries extends GameQueryService {}

/// 방·사용자·기기 역할을 구분하는 열쇠입니다. 휴대폰만 개인 상태를 받습니다.
@immutable
class GamePlayArgs {
  const GamePlayArgs({
    required this.commands,
    required this.roomCode,
    required this.uid,
    required this.watchPrivate,
  });

  final GamePlayCommands commands;
  final String roomCode;
  final String uid;
  final bool watchPrivate;

  @override
  bool operator ==(Object other) =>
      other is GamePlayArgs &&
      commands.gameId == other.commands.gameId &&
      roomCode == other.roomCode &&
      uid == other.uid &&
      watchPrivate == other.watchPrivate;

  @override
  int get hashCode => Object.hash(commands.gameId, roomCode, uid, watchPrivate);
}

@immutable
class GamePlayState implements GameSessionState<GamePlayState> {
  const GamePlayState({
    this.loading = true,
    this.commandInFlight = false,
    this.errorMessage,
    this.publicState = const {},
    this.privateState = const {},
  });

  final bool loading;
  @override
  final bool commandInFlight;
  @override
  final String? errorMessage;
  final Map<String, dynamic> publicState;
  final Map<String, dynamic> privateState;

  static const _unset = Object();

  GamePlayState copyWith({
    bool? loading,
    bool? commandInFlight,
    Object? errorMessage = _unset,
    Map<String, dynamic>? publicState,
    Map<String, dynamic>? privateState,
  }) => GamePlayState(
    loading: loading ?? this.loading,
    commandInFlight: commandInFlight ?? this.commandInFlight,
    errorMessage: identical(errorMessage, _unset)
        ? this.errorMessage
        : errorMessage as String?,
    publicState: publicState ?? this.publicState,
    privateState: privateState ?? this.privateState,
  );

  @override
  GamePlayState markCommandStarted() =>
      copyWith(commandInFlight: true, errorMessage: null);
  @override
  GamePlayState markCommandFinished() => copyWith(commandInFlight: false);
  @override
  GamePlayState withError(String? message) => copyWith(errorMessage: message);
  @override
  GamePlayState asRemovedGame() => copyWith(
    loading: false,
    publicState: const {'status': 'finished', 'phase': 'finished'},
  );
}

/// 지금 로그인한 사용자 UID입니다. 테스트·미리보기에서 바꿔 끼울 수 있습니다.
final gamePlayUidProvider = Provider<String>(
  (ref) => FirebaseBackend.auth.currentUser?.uid ?? '',
);

final gamePlaySessionProvider = NotifierProvider.autoDispose
    .family<GamePlayController, GamePlayState, GamePlayArgs>(
      GamePlayController.new,
    );

class GamePlayController extends GameSessionController<GamePlayState> {
  GamePlayController(this.args);
  final GamePlayArgs args;

  @override
  late final GameQueryService query = GamePlayQueries();
  @override
  late final GameInterruptionCommandService interruptionCommands =
      GameInterruptionCommandService();

  @override
  String get roomCode => args.roomCode;
  @override
  String get uid => args.uid;
  @override
  String get commandCrashReason => '${args.commands.gameId} 서버 명령';

  late final _service = GamePlayCommandService();

  Future<bool> send(String command, [Map<String, Object?> data = const {}]) =>
      run(() => _service.send(roomCode, command, data));
  Future<bool> restart() =>
      run(() => _service.startGame(args.commands, roomCode, restart: true));
  Future<bool> endGame() => send(args.commands.end);
  Future<bool> timeout() => send(args.commands.timeout);

  @override
  GameInterruption? get interruption {
    final value = state.publicState['recovery'];
    return value is Map
        ? GameInterruption.fromMap(Map<Object?, Object?>.from(value))
        : null;
  }

  @override
  GamePlayState build() {
    startSession(watchPrivate: args.watchPrivate);
    return const GamePlayState();
  }

  @override
  void applyPublicValue(Object? value) {
    if (value is! Map) return;
    state = state.copyWith(
      loading: false,
      errorMessage: null,
      publicState: Map<String, dynamic>.from(value),
    );
  }

  @override
  void handlePrivateEvent(DatabaseEvent event) {
    final value = event.snapshot.value;
    state = state.copyWith(
      privateState: value is Map ? Map<String, dynamic>.from(value) : const {},
    );
  }
}
