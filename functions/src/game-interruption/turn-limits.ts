/* eslint-disable valid-jsdoc, max-len */
import {ELEVEN_TURN_MS} from "../eleven/rules.js";
import {FINAL_CALL_TURN_MS} from "../final-call/types.js";
import {HEAVY_PICK_MS, HEAVY_TURN_MS, heavyFirstPickMs} from "../heavy-thirteen/game.js";
import {LAST_CARD_CHALLENGE_DURATION_MS, TURN_DURATION_MS} from "../liars-poker/common/types.js";
import {mafiaPhaseLimitMs} from "../mafia/game.js";
import {RUSSIAN_ROULETTE_TURN_MS, russianRouletteFirstTurnMs} from "../russian-roulette/game.js";
import {YUT_TURN_MS} from "../yut/game.js";

type TimedGame = {
  gameType?: string;
  phase?: string;
  round?: number;
  players?: Record<string, {status?: string}>;
};

const aliveCount = (game: TimedGame) =>
  Object.values(game.players ?? {}).filter((player) => player.status === "alive").length;

/**
 * 게임별로 한 차례에 주는 시간입니다. **게임을 추가하면 여기에 한 줄 추가하세요.**
 *
 * [initial]은 모두 준비되기를 기다리는 첫 시작입니다. 시작 연출이 있는 게임은
 * 이때만 연출 길이를 더해, 연출이 끝난 뒤에 제한 시간이 흐르게 합니다.
 */
const TURN_LIMITS: Record<string, (game: TimedGame, initial: boolean) => number | undefined> = {
  liars_poker: ({phase}) =>
    phase === "playing" ? TURN_DURATION_MS :
      phase === "lastCardChallenge" ? LAST_CARD_CHALLENGE_DURATION_MS : undefined,
  final_call: () => FINAL_CALL_TURN_MS,
  yut: () => YUT_TURN_MS,
  strategy_yut: () => YUT_TURN_MS,
  eleven: () => ELEVEN_TURN_MS,
  russian_roulette: (game, initial) =>
    initial && game.round === 1 && game.phase === "selecting" ?
      russianRouletteFirstTurnMs(aliveCount(game)) : RUSSIAN_ROULETTE_TURN_MS,
  heavy_thirteen: (game, initial) =>
    game.phase === "placing" ? HEAVY_TURN_MS :
      initial && game.round === 1 ? heavyFirstPickMs(aliveCount(game)) : HEAVY_PICK_MS,
  mafia: ({phase}) => mafiaPhaseLimitMs(phase),
};

/** 지금 차례에 줄 수 있는 가장 긴 시간입니다. 멈춘 동안 시간이 늘어나지 않게 씁니다. */
export function turnLimitMs(game: TimedGame, initial: boolean): number | undefined {
  return TURN_LIMITS[String(game.gameType)]?.(game, initial);
}
