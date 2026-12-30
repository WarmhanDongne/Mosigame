import 'package:game_kit/services/game_command_service.dart';
import 'package:game_kit/services/game_query_service.dart';

class YutCommandService extends GameCommandService {
  Future<Map<String, dynamic>> startGame(
    String roomCode,
    String gameId, {
    bool restart = false,
  }) => invoke('game_yut_start_game', {
    'roomCode': roomCode,
    'gameId': gameId,
    if (restart) 'restart': true,
  });

  /// [heldMs]는 휴대폰을 흔들거나 누른 시간입니다. 6초를 넘으면 서버가 낙으로 처리합니다.
  Future<Map<String, dynamic>> roll(String roomCode, {int? heldMs}) => invoke(
    'game_yut_roll',
    {'roomCode': roomCode, 'heldMs': ?heldMs, 'commandId': commandId('roll')},
    retryTransientFailure: true,
  );

  /// 흔들기 시작을 알려 태블릿이 던지는 사람 옆에 보여 주게 합니다.
  Future<Map<String, dynamic>> beginThrow(String roomCode) => invoke(
    'game_yut_begin_throw',
    {'roomCode': roomCode, 'commandId': commandId('throw')},
  );
  Future<Map<String, dynamic>> choose(String roomCode, bool front) => invoke(
    'game_yut_submit_choice',
    {'roomCode': roomCode, 'front': front, 'commandId': commandId('choice')},
    retryTransientFailure: true,
  );

  /// 고르는 중인 말을 태블릿에 미리 보여 줍니다. [pieceId]가 없으면 지웁니다.
  Future<Map<String, dynamic>> preview(
    String roomCode, {
    int? pieceId,
    int? poolIndex,
  }) => invoke('game_yut_preview_move', {
    'roomCode': roomCode,
    'pieceId': ?pieceId,
    'poolIndex': ?poolIndex,
    'commandId': commandId('preview'),
  });

  /// [pieceId] 말에 나온 윷 [poolIndex]번을 씁니다. 차례인 휴대폰이나 진행용 태블릿이 부릅니다.
  Future<Map<String, dynamic>> move(
    String roomCode,
    int pieceId,
    int poolIndex,
  ) => invoke('game_yut_move_piece', {
    'roomCode': roomCode,
    'pieceId': pieceId,
    'poolIndex': poolIndex,
    'commandId': commandId('move'),
  }, retryTransientFailure: true);
  Future<Map<String, dynamic>> timeout(String roomCode) =>
      invoke('game_yut_timeout_turn', {'roomCode': roomCode});
  Future<Map<String, dynamic>> endGame(String roomCode) =>
      invoke('game_yut_end_game', {'roomCode': roomCode});
}

class YutQueryService extends GameQueryService {}

class YutService {
  YutService({YutCommandService? command, YutQueryService? query})
    : command = command ?? YutCommandService(),
      query = query ?? YutQueryService();
  final YutCommandService command;
  final YutQueryService query;
}
