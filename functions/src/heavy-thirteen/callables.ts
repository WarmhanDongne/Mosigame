import {defineRoomGame} from "../common/room-game-callables.js";
import {
  createHeavyThirteenGame, finishHeavyThirteen, normalizeHeavyThirteen,
  parseHeavyPick, passHeavyTurn, placeHeavyStone, submitHeavyPick,
  timeoutHeavyThirteen,
} from "./game.js";

const game = defineRoomGame({
  gameId: "heavy_thirteen",
  prefix: "game_heavy_thirteen",
  create: createHeavyThirteenGame,
  normalize: normalizeHeavyThirteen,
  finish: finishHeavyThirteen,
});

export const game_heavy_thirteen_start_game = game.start;
export const game_heavy_thirteen_end_game = game.end;
export const game_heavy_thirteen_leave_game = game.leave;

/** 돌 하나와 칩 하나를 몰래 냅니다. */
export const game_heavy_thirteen_submit_pick = game.player(
  "submit_pick", (state, uid, now, data) =>
    submitHeavyPick(state, uid, parseHeavyPick(data.stone, data.chip), now),
);

/** 차례인 사람이 돌을 놓습니다. */
export const game_heavy_thirteen_place_stone = game.player(
  "place_stone", (state, uid, now, data) =>
    placeHeavyStone(state, uid, data.porter, now),
);

/** 이번에는 넘기고 모두 놓은 뒤에 놓습니다. */
export const game_heavy_thirteen_pass_turn = game.player(
  "pass_turn", (state, uid, now) => passHeavyTurn(state, uid, now),
);

export const game_heavy_thirteen_timeout_turn = game.controller(
  "timeout_turn", (state, now) => timeoutHeavyThirteen(state, now),
);
