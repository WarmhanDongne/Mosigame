/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {HttpsError} from "firebase-functions/v2/https";
import {gameRandomInt} from "../common/transaction-random.js";
import {StartPlayer} from "../common/room-game-callables.js";
import {Chip, HeavyPick, HeavyPrivatePlayer, HeavyThirteenState, Porter} from "./types.js";

export const HEAVY_THIRTEEN_MIN_PLAYERS = 4;
export const HEAVY_THIRTEEN_MAX_PLAYERS = 7;
export const HEAVY_THIRTEEN_ROUNDS = 14;
/** 짐꾼이 버티지 못하는 합입니다. */
export const HEAVY_LIMIT = 13;
/** 이 라운드를 시작할 때 돌과 칩을 모두 새로 받습니다. */
export const HEAVY_REFILL_ROUND = 8;
export const HEAVY_PICK_MS = 40_000;
export const HEAVY_TURN_MS = 20_000;

// 태블릿 연출만큼 다음 제한 시간을 늦춥니다. 앱 `HeavyTiming`과 같은 값입니다.
// 화면은 남은 시간이 제한 시간보다 길면 아직 연출 중으로 보고 기다립니다.
/** 짐꾼 셋이 솟아오른 뒤 뗏목이 하나씩 떠오르므로 인원만큼 길어집니다. */
export const heavyIntroMs = (players: number) => 6_200 + players * 230;
export const HEAVY_REVEAL_MS = 2_900;
export const HEAVY_PLACE_MS = 1_500;
/** 가라앉았다 떠오르는 시간입니다. 튀어나오는 돌이 많을수록 길어집니다. */
export const heavySinkMs = (stones: number) => 5_900 + stones * 240;
export const HEAVY_PASS_MS = 1_200;
export const HEAVY_ROUND_MS = 300;

export const PORTERS: readonly Porter[] = ["crab", "turtle", "whale"];
export const CHIPS: readonly Chip[] = ["red", "green", "blue", "rainbow"];
const PORTER_OF: Record<Exclude<Chip, "rainbow">, Porter> = {red: "crab", green: "turtle", blue: "whale"};

/** 첫 라운드는 시작 연출이 끝난 뒤에 고르는 시간이 흐릅니다. */
export function heavyFirstPickMs(players: number): number {
  return heavyIntroMs(players) + HEAVY_PICK_MS;
}

const sumOf = (stones: number[]) => stones.reduce((total, stone) => total + stone, 0);

function newHand(): HeavyPrivatePlayer {
  return {stones: [0, 1, 2, 3, 4, 5, 6], chips: {red: 2, green: 2, blue: 2, rainbow: 1}, pick: null};
}

export function createHeavyThirteenGame(players: StartPlayer[], now: number): HeavyThirteenState {
  if (players.length < HEAVY_THIRTEEN_MIN_PLAYERS || players.length > HEAVY_THIRTEEN_MAX_PLAYERS) {
    throw new HttpsError("failed-precondition", "무거운 13은 4~7명이 할 수 있습니다.");
  }
  if (new Set(players.map((player) => player.seatIndex)).size !== players.length) {
    throw new HttpsError("failed-precondition", "자리 배치를 다시 확인해주세요.");
  }
  return {
    public: {
      gameType: "heavy_thirteen", status: "playing", phase: "picking", round: 1, revision: 0,
      turnUid: null, turnDeadlineAt: now + heavyFirstPickMs(players.length), canPass: false,
      players: Object.fromEntries(players.map((player) => [player.uid, {...player, status: "alive" as const}])),
      loads: {crab: [], turtle: [], whale: []},
      penalties: Object.fromEntries(players.map(({uid}) => [uid, 0])),
      pickedUids: [], picks: {}, order: [], placedUids: [], passedUids: [],
      lastPlacement: null, lastPass: null, ranking: [], winnerUid: null,
      startedAt: now, updatedAt: now,
    },
    private: Object.fromEntries(players.map(({uid}) => [uid, newHand()])),
    server: {firstUid: players[gameRandomInt(players.length)].uid, penaltySeq: {}},
  };
}

const list = <T>(value: unknown): T[] =>
  (Array.isArray(value) ? value : Object.values((value ?? {}) as object)).filter((item) => item !== null && item !== undefined) as T[];

/** RTDB는 빈 배열과 null을 지우므로, 읽은 상태를 바꾸기 전에 늘 먼저 부릅니다. */
export function normalizeHeavyThirteen(game: HeavyThirteenState): HeavyThirteenState {
  const pub = game.public;
  pub.loads = Object.fromEntries(PORTERS.map((porter) => [porter, list<number>(pub.loads?.[porter])])) as Record<Porter, number[]>;
  pub.penalties = pub.penalties ?? {};
  pub.pickedUids = list(pub.pickedUids);
  pub.picks = pub.picks ?? {};
  pub.order = list(pub.order);
  pub.placedUids = list(pub.placedUids);
  pub.passedUids = list(pub.passedUids);
  pub.ranking = list(pub.ranking);
  pub.lastPlacement = pub.lastPlacement ?? null;
  pub.lastPass = pub.lastPass ?? null;
  pub.turnUid = pub.turnUid ?? null;
  pub.winnerUid = pub.winnerUid ?? null;
  game.private = game.private ?? {};
  for (const entry of Object.values(game.private)) {
    entry.stones = list(entry.stones);
    entry.pick = entry.pick ?? null;
  }
  game.server = game.server ?? {firstUid: "", penaltySeq: {}};
  game.server.penaltySeq = game.server.penaltySeq ?? {};
  return game;
}

/** 아직 함께하는 사람을 자리 순서로 돌려줍니다. */
export function alivePlayers(game: HeavyThirteenState): string[] {
  return Object.values(game.public.players)
    .filter((player) => player.status === "alive")
    .sort((a, b) => a.seatIndex - b.seatIndex)
    .map((player) => player.uid);
}

function touch(game: HeavyThirteenState, now: number): void {
  game.public.revision += 1;
  game.public.updatedAt = now;
}

export function parseHeavyPick(stone: unknown, chip: unknown): HeavyPick {
  if (typeof stone !== "number" || !Number.isInteger(stone) || stone < 0 || stone > 6 || !CHIPS.includes(chip as Chip)) {
    throw new HttpsError("invalid-argument", "돌과 칩을 다시 골라주세요.");
  }
  return {stone, chip: chip as Chip};
}

/** 돌 하나와 칩 하나를 몰래 냅니다. 모두 내면 바로 공개하고 순서를 정합니다. */
export function submitHeavyPick(game: HeavyThirteenState, uid: string, pick: HeavyPick, now: number): void {
  const pub = game.public; const hand = game.private[uid];
  if (pub.status !== "playing" || pub.phase !== "picking" || pub.players[uid]?.status !== "alive" || !hand) {
    throw new HttpsError("failed-precondition", "지금은 돌을 고를 수 없습니다.");
  }
  if (hand.pick) throw new HttpsError("failed-precondition", "이미 골랐습니다.");
  if (!hand.stones.includes(pick.stone) || !(hand.chips[pick.chip] > 0)) {
    throw new HttpsError("failed-precondition", "가지고 있지 않은 돌이나 칩입니다.");
  }
  takePick(game, uid, pick);
  revealWhenReady(game, now);
  touch(game, now);
}

function takePick(game: HeavyThirteenState, uid: string, pick: HeavyPick): void {
  const hand = game.private[uid];
  hand.pick = pick;
  hand.stones = hand.stones.filter((stone) => stone !== pick.stone);
  hand.chips[pick.chip] -= 1;
  game.public.pickedUids.push(uid);
}

function revealWhenReady(game: HeavyThirteenState, now: number): void {
  const pub = game.public; const alive = alivePlayers(game);
  if (pub.phase !== "picking" || alive.some((uid) => !game.private[uid]?.pick)) return;
  pub.picks = Object.fromEntries(alive.map((uid) => [uid, game.private[uid].pick as HeavyPick]));
  pub.order = placementOrder(game);
  pub.phase = "placing";
  pub.placedUids = [];
  pub.passedUids = [];
  nextTurn(game, now, HEAVY_REVEAL_MS);
}

/** 무지개 칩 → 무거운 돌 → 같으면 선부터 시계 방향입니다. */
export function placementOrder(game: HeavyThirteenState): string[] {
  const alive = alivePlayers(game); const picks = game.public.picks;
  const from = Math.max(0, alive.indexOf(game.server.firstUid));
  const turn = (uid: string) => (alive.indexOf(uid) - from + alive.length) % alive.length;
  const rainbow = (uid: string) => Number(picks[uid].chip === "rainbow");
  return [...alive].sort((a, b) => rainbow(b) - rainbow(a) || picks[b].stone - picks[a].stone || turn(a) - turn(b));
}

/** 다음 차례를 엽니다. 아직 안 놓은 사람이 먼저고, 없으면 나중에 패스한 사람부터입니다. */
function nextTurn(game: HeavyThirteenState, now: number, animation: number): void {
  const pub = game.public;
  const done = new Set([...pub.placedUids, ...pub.passedUids]);
  const waiting = pub.order.filter((uid) => !done.has(uid) && pub.players[uid]?.status === "alive");
  const again = waiting.length === 0;
  const uid = again ? pub.passedUids[pub.passedUids.length - 1] : waiting[0];
  if (!uid) return endRound(game, now, animation);
  pub.turnUid = uid;
  pub.canPass = !again && waiting.length + pub.passedUids.length > 1;
  pub.turnDeadlineAt = now + animation + HEAVY_TURN_MS;
}

function endRound(game: HeavyThirteenState, now: number, animation: number): void {
  const pub = game.public;
  pub.turnUid = null;
  pub.canPass = false;
  if (pub.round >= HEAVY_THIRTEEN_ROUNDS) return finishHeavyThirteen(game, now, "winner");
  pub.round += 1;
  pub.phase = "picking";
  pub.pickedUids = [];
  pub.picks = {};
  pub.order = [];
  pub.placedUids = [];
  pub.passedUids = [];
  for (const uid of alivePlayers(game)) {
    if (pub.round === HEAVY_REFILL_ROUND) game.private[uid] = newHand();
    else game.private[uid].pick = null;
  }
  pub.turnDeadlineAt = now + animation + HEAVY_ROUND_MS + HEAVY_PICK_MS;
}

function requireTurn(game: HeavyThirteenState, uid: string): HeavyPick {
  const pub = game.public;
  if (pub.status !== "playing" || pub.phase !== "placing" || pub.turnUid !== uid) {
    throw new HttpsError("failed-precondition", "지금은 내 차례가 아닙니다.");
  }
  return pub.picks[uid];
}

/** 돌을 놓습니다. 무지개 칩이면 [porter]를 골라야 하고, 아니면 칩 색의 짐꾼입니다. */
export function placeHeavyStone(game: HeavyThirteenState, uid: string, porter: unknown, now: number): void {
  const pick = requireTurn(game, uid);
  const target = pick.chip === "rainbow" ? porter : PORTER_OF[pick.chip];
  if (!PORTERS.includes(target as Porter)) throw new HttpsError("invalid-argument", "짐꾼을 골라주세요.");
  place(game, uid, target as Porter, now);
}

export function passHeavyTurn(game: HeavyThirteenState, uid: string, now: number): void {
  requireTurn(game, uid);
  const pub = game.public;
  if (!pub.canPass) throw new HttpsError("failed-precondition", "이제 놓아야 합니다.");
  pub.passedUids.push(uid);
  pub.lastPass = {uid, createdAt: now};
  nextTurn(game, now, HEAVY_PASS_MS);
  touch(game, now);
}

function place(game: HeavyThirteenState, uid: string, porter: Porter, now: number): void {
  const pub = game.public; const {stone} = pub.picks[uid];
  const before = pub.loads[porter];
  const sum = sumOf(before) + stone;
  const sank = sum >= HEAVY_LIMIT;
  if (sank) {
    // 있던 돌은 모두 벌점이 되고, 방금 놓은 돌만 남습니다. 다음 선도 이 사람입니다.
    pub.penalties[uid] = (pub.penalties[uid] ?? 0) + before.length;
    game.server.penaltySeq[uid] = Math.max(0, ...Object.values(game.server.penaltySeq)) + 1;
    game.server.firstUid = uid;
    pub.loads[porter] = [stone];
  } else {
    pub.loads[porter] = [...before, stone];
  }
  pub.lastPlacement = {uid, porter, stone, sum, sank, penalty: sank ? before.length : 0, createdAt: now};
  pub.passedUids = pub.passedUids.filter((other) => other !== uid);
  pub.placedUids.push(uid);
  nextTurn(game, now, sank ? heavySinkMs(before.length) : HEAVY_PLACE_MS);
  touch(game, now);
}

export function lightestPorter(loads: Record<Porter, number[]>): Porter {
  return PORTERS.reduce((best, porter) => sumOf(loads[porter]) < sumOf(loads[best]) ? porter : best);
}

/** 시간이 다 되면 남은 것 중 가벼운 돌을 내고, 놓을 차례면 대신 놓습니다. */
export function timeoutHeavyThirteen(game: HeavyThirteenState, now: number): void {
  const pub = game.public;
  if (pub.status !== "playing" || !pub.turnDeadlineAt || now < pub.turnDeadlineAt) return;
  if (pub.phase === "picking") {
    for (const uid of alivePlayers(game)) {
      const hand = game.private[uid];
      if (hand.pick) continue;
      const chip = CHIPS.find((candidate) => hand.chips[candidate] > 0) as Chip;
      takePick(game, uid, {stone: Math.min(...hand.stones), chip});
    }
    revealWhenReady(game, now);
    touch(game, now);
  } else if (pub.phase === "placing" && pub.turnUid) {
    const {chip} = pub.picks[pub.turnUid];
    place(game, pub.turnUid, chip === "rainbow" ? lightestPorter(pub.loads) : PORTER_OF[chip], now);
  }
}

/** 벌점이 적은 순서입니다. 같으면 벌점을 먼저 받은(또는 받지 않은) 사람이 앞섭니다. */
export function rankHeavyThirteen(game: HeavyThirteenState): string[] {
  const {penalties} = game.public; const {penaltySeq} = game.server;
  return alivePlayers(game).sort((a, b) =>
    (penalties[a] ?? 0) - (penalties[b] ?? 0) || (penaltySeq[a] ?? 0) - (penaltySeq[b] ?? 0));
}

export function finishHeavyThirteen(
  game: HeavyThirteenState, now: number, reason: "winner" | "manual" | "insufficientPlayers" = "manual",
): void {
  const pub = game.public;
  if (pub.status === "finished") return;
  pub.status = "finished";
  pub.phase = "finished";
  pub.finishReason = reason;
  pub.turnUid = null;
  pub.turnDeadlineAt = null;
  pub.canPass = false;
  pub.ranking = rankHeavyThirteen(game);
  pub.winnerUid = reason === "winner" ? pub.ranking[0] ?? null : null;
  touch(game, now);
}

/** 나간 사람을 빼고 남은 사람끼리 이어 갑니다. 둘이 안 되면 끝냅니다. */
export function excludeHeavyThirteenPlayer(game: HeavyThirteenState, uid: string, now: number): void {
  normalizeHeavyThirteen(game);
  const pub = game.public; const player = pub.players[uid];
  if (pub.status !== "playing" || !player || player.status !== "alive") return;
  player.status = "eliminated";
  delete game.private[uid];
  pub.pickedUids = pub.pickedUids.filter((other) => other !== uid);
  pub.passedUids = pub.passedUids.filter((other) => other !== uid);
  if (alivePlayers(game).length < 2) return finishHeavyThirteen(game, now, "insufficientPlayers");
  if (pub.phase === "picking") revealWhenReady(game, now);
  else if (pub.turnUid === uid) nextTurn(game, now, 0);
  touch(game, now);
}

export function finishHeavyThirteenForInsufficientPlayers(game: HeavyThirteenState, now: number): void {
  finishHeavyThirteen(normalizeHeavyThirteen(game), now, "insufficientPlayers");
}
