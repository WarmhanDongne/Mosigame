import 'package:game_kit/session/game_play_session.dart';

/// 마피아가 서버에 보내는 명령입니다(`functions/src/mafia`).
class MafiaCommands extends GamePlayCommands {
  const MafiaCommands()
    : super(gameId: id, start: _start, end: _end, timeout: _advance);

  static const id = 'mafia';
  static const leave = 'game_mafia_leave_game';
  static const confirmRole = 'game_mafia_confirm_role';
  static const chooseTarget = 'game_mafia_choose_target';
  static const requestVote = 'game_mafia_request_vote';
  static const castVote = 'game_mafia_cast_vote';
  static const _start = 'game_mafia_start_game';
  static const _end = 'game_mafia_end_game';
  static const _advance = 'game_mafia_advance_phase';
}
