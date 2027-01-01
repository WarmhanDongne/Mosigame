import 'package:game_kit/session/game_play_session.dart';

/// 무거운 13이 서버에 보내는 명령입니다(`functions/src/heavy-thirteen`).
class HeavyCommands extends GamePlayCommands {
  const HeavyCommands()
    : super(gameId: id, start: _start, end: _end, timeout: _timeout);

  static const id = 'heavy_thirteen';
  static const leave = 'game_heavy_thirteen_leave_game';
  static const submitPick = 'game_heavy_thirteen_submit_pick';
  static const placeStone = 'game_heavy_thirteen_place_stone';
  static const passTurn = 'game_heavy_thirteen_pass_turn';
  static const _start = 'game_heavy_thirteen_start_game';
  static const _end = 'game_heavy_thirteen_end_game';
  static const _timeout = 'game_heavy_thirteen_timeout_turn';
}
