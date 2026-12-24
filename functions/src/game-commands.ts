/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";
import * as eleven from "./eleven/callables.js";
import {game_final_call_declare} from "./final-call/call.js";
import {game_final_call_clear_game} from "./final-call/clear-game.js";
import {game_final_call_complete_dealing} from "./final-call/complete-dealing.js";
import {game_final_call_complete_result_reveal} from "./final-call/complete-result-reveal.js";
import {game_final_call_complete_turn} from "./final-call/complete-turn.js";
import {game_final_call_draw_card} from "./final-call/draw-card.js";
import {game_final_call_end_game} from "./final-call/end-game.js";
import {game_final_call_leave_game} from "./final-call/leave-game.js";
import {game_final_call_start_next_round} from "./final-call/next-round.js";
import {game_final_call_start_game} from "./final-call/start-game.js";
import {game_final_call_submit_hand} from "./final-call/submit-final-hand.js";
import {game_final_call_timeout_turn} from "./final-call/timeout-turn.js";
import {
  game_common_interruption_exclude_player,
  game_common_interruption_expire,
  game_common_interruption_report_stale_controller,
  game_common_interruption_report_stale_player,
  game_common_interruption_wait_more,
  game_common_recovery_report,
} from "./game-interruption/functions.js";
import {game_holdem_act} from "./holdem/act.js";
import {game_holdem_complete_dealing} from "./holdem/complete-dealing.js";
import {game_holdem_complete_result} from "./holdem/complete-result.js";
import {game_holdem_end_game} from "./holdem/end-game.js";
import {game_holdem_leave_game} from "./holdem/leave-game.js";
import {game_holdem_start_game} from "./holdem/start-game.js";
import {game_holdem_timeout_turn} from "./holdem/timeout-turn.js";
import {game_liars_poker_call_liar} from "./liars-poker/call-liar.js";
import {game_liars_poker_complete_dealing} from "./liars-poker/complete-dealing.js";
import {game_liars_poker_end_game} from "./liars-poker/end-game.js";
import {game_liars_poker_prepare_penalty, game_liars_poker_resolve_penalty} from "./liars-poker/finish-penalty.js";
import {game_liars_poker_force_timeout} from "./liars-poker/force-timeout.js";
import {game_liars_poker_leave_game} from "./liars-poker/leave-game.js";
import {game_liars_poker_pass_challenge} from "./liars-poker/pass-challenge.js";
import {game_liars_poker_ready_turn} from "./liars-poker/ready-turn.js";
import {game_liars_poker_start_game} from "./liars-poker/start-game.js";
import {game_liars_poker_submit_cards} from "./liars-poker/submit-card.js";
import {game_mafia_end_discussion, game_mafia_timeout_day} from "./mafia/day.js";
import {game_mafia_end_game, game_mafia_leave_game} from "./mafia/end-game.js";
import {game_mafia_complete_morning} from "./mafia/morning.js";
import {game_mafia_submit_night_action, game_mafia_timeout_night} from "./mafia/night.js";
import {game_mafia_complete_role_reveal, game_mafia_confirm_role} from "./mafia/role-reveal.js";
import {game_mafia_start_game} from "./mafia/start-game.js";
import {game_mafia_complete_vote_result, game_mafia_submit_vote, game_mafia_timeout_vote} from "./mafia/vote.js";
import {game_common_operation_status} from "./room/session-functions.js";
import * as roulette from "./russian-roulette/callables.js";
import * as yut from "./yut/callables.js";

// =========================================================================
// 게임마다 하나씩 두는 묶음 함수입니다.
//
// Realtime Database가 싱가포르에 있어, 서울 함수는 명령 하나에 DB를 여러 번
// 오가며 기다립니다. 2026-12-25 TEST에서 같은 일을 재니 서울 342ms, 싱가포르
// 180ms(중앙값)였습니다. 그래서 묶음 함수는 DB 옆에 둡니다.
//
// 규칙과 검사는 옮기지 않았습니다. 요청의 `command`에 적힌 옛 함수를 그대로
// 실행합니다. 옛 함수는 예전 앱이 계속 부르므로 index.ts에 남겨 둡니다.
// 새 명령을 만들면 여기와 index.ts 양쪽에 넣습니다.
// =========================================================================
export const GAME_COMMAND_REGION = "asia-southeast1";

type CommandHandler = {run: (request: never) => unknown};
type Commands = Readonly<Record<string, CommandHandler>>;

export const GAME_COMMANDS = {
  game_common_command: {
    game_common_interruption_exclude_player, game_common_interruption_expire,
    game_common_interruption_report_stale_controller, game_common_interruption_report_stale_player,
    game_common_interruption_wait_more, game_common_operation_status, game_common_recovery_report,
  },
  game_eleven_command: {...eleven},
  game_final_call_command: {
    game_final_call_clear_game, game_final_call_complete_dealing, game_final_call_complete_result_reveal,
    game_final_call_complete_turn, game_final_call_declare, game_final_call_draw_card, game_final_call_end_game,
    game_final_call_leave_game, game_final_call_start_game, game_final_call_start_next_round,
    game_final_call_submit_hand, game_final_call_timeout_turn,
  },
  game_holdem_command: {
    game_holdem_act, game_holdem_complete_dealing, game_holdem_complete_result, game_holdem_end_game,
    game_holdem_leave_game, game_holdem_start_game, game_holdem_timeout_turn,
  },
  game_liars_poker_command: {
    game_liars_poker_call_liar, game_liars_poker_complete_dealing, game_liars_poker_end_game,
    game_liars_poker_force_timeout, game_liars_poker_leave_game, game_liars_poker_pass_challenge,
    game_liars_poker_prepare_penalty, game_liars_poker_ready_turn, game_liars_poker_resolve_penalty,
    game_liars_poker_start_game, game_liars_poker_submit_cards,
  },
  game_mafia_command: {
    game_mafia_complete_morning, game_mafia_complete_role_reveal, game_mafia_complete_vote_result,
    game_mafia_confirm_role, game_mafia_end_discussion, game_mafia_end_game, game_mafia_leave_game,
    game_mafia_start_game, game_mafia_submit_night_action, game_mafia_submit_vote, game_mafia_timeout_day,
    game_mafia_timeout_night, game_mafia_timeout_vote,
  },
  game_russian_roulette_command: {...roulette},
  game_yut_command: {...yut},
} satisfies Record<string, Commands>;

/** `command`를 떼어 낸 요청은 옛 함수가 받는 것과 같습니다. 그래서 옛 앱의 재전송과도 한 번만 처리됩니다. */
export async function runGameCommand(commands: Commands, request: CallableRequest<unknown>): Promise<unknown> {
  const {command, ...data} = (request.data ?? {}) as Record<string, unknown>;
  if (typeof command !== "string" || !Object.keys(commands).includes(command)) {
    throw new HttpsError("unimplemented", "지원하지 않는 게임 요청입니다.");
  }
  return commands[command].run({...request, data} as never);
}

const grouped = (commands: Commands) =>
  onCall({region: GAME_COMMAND_REGION}, (request) => runGameCommand(commands, request));

export const game_common_command = grouped(GAME_COMMANDS.game_common_command);
export const game_eleven_command = grouped(GAME_COMMANDS.game_eleven_command);
export const game_final_call_command = grouped(GAME_COMMANDS.game_final_call_command);
export const game_holdem_command = grouped(GAME_COMMANDS.game_holdem_command);
export const game_liars_poker_command = grouped(GAME_COMMANDS.game_liars_poker_command);
export const game_mafia_command = grouped(GAME_COMMANDS.game_mafia_command);
export const game_russian_roulette_command = grouped(GAME_COMMANDS.game_russian_roulette_command);
export const game_yut_command = grouped(GAME_COMMANDS.game_yut_command);
