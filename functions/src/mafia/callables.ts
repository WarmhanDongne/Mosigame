import {defineRoomGame} from "../common/room-game-callables.js";
import {
  advanceMafia, castMafiaVote, chooseMafiaTarget, confirmMafiaRole,
  createMafiaGame, finishMafia, normalizeMafia, requestMafiaVote,
} from "./game.js";

const game = defineRoomGame({
  gameId: "mafia",
  prefix: "game_mafia",
  create: createMafiaGame,
  normalize: normalizeMafia,
  finish: finishMafia,
});

export const game_mafia_start_game = game.start;
export const game_mafia_end_game = game.end;
export const game_mafia_leave_game = game.leave;

export const game_mafia_confirm_role = game.player(
  "confirm_role", (state, uid, now) => confirmMafiaRole(state, uid, now),
);

/** 밤에 한 사람을 고릅니다. confirm이 true면 확정합니다. */
export const game_mafia_choose_target = game.player(
  "choose_target", (state, uid, now, data) =>
    chooseMafiaTarget(state, uid, data.target, data.confirm === true, now),
);

/** 회의를 일찍 끝내고 투표하자고 합니다. */
export const game_mafia_request_vote = game.player(
  "request_vote", (state, uid, now) => requestMafiaVote(state, uid, now),
);

/** target이 없으면 기권입니다. */
export const game_mafia_cast_vote = game.player(
  "cast_vote", (state, uid, now, data) =>
    castMafiaVote(state, uid, data.target, now),
);

/** 제한 시간이나 연출이 끝나면 태블릿이 다음 단계로 넘깁니다. */
export const game_mafia_advance_phase = game.controller(
  "advance_phase", (state, now) => advanceMafia(state, now),
);
