/* eslint-disable require-jsdoc, valid-jsdoc, max-len */

import {HttpsError} from "firebase-functions/v2/https";
import {gameRandomInt} from "../common/transaction-random.js";
import {
  YutFate, YutGameId, YutGameState, YutMovePreview, YutPiece, YutPlayer, YutPoolEntry, YutPrivatePlayer,
  YutPublicState, YutResultName, YutRoll, YutTeam,
} from "./types.js";
import {SECOND_MS} from "../common/time.js";

/** Time for one throw, one hidden choice round or one tablet move. */
export const YUT_TURN_MS = 30 * SECOND_MS;
/** Board node 0 is the start corner; a piece that leaves it goes home. */
export const YUT_START_NODE = 0;
export const YUT_HOME = 29;

/** 태블릿 연출(윷이 날아와 멈추고, 말이 걷는 시간)만큼 다음 제한 시간을 늘립니다. */
export const YUT_REVEAL_MS = 5 * SECOND_MS;
export const YUT_MOVE_ANIMATION_MS = 2 * SECOND_MS;
/** 이 시간을 넘게 흔들거나 누르고 있으면 낙입니다. */
export const YUT_FALL_MS = 3 * SECOND_MS;
/** 전략판의 특별한 칸: 멈추면 바로 나는 천국과, 처음부터 다시 나가는 지옥입니다. */
export const YUT_HEAVEN_NODE = 13;
export const YUT_HELL_NODE = 28;
/** 천국·지옥에 멈춘 장면을 태블릿이 다 보여 줄 시간입니다. */
export const YUT_FATE_ANIMATION_MS = 4 * SECOND_MS;
/** 휴대폰과 서버 사이의 지연을 감안한 여유입니다. */
const YUT_FALL_GRACE_MS = 2 * SECOND_MS;

/** 이만큼 말이 나면(집에 들어오면) 완주입니다. */
export const YUT_WIN_PIECES = 2;
/** 일반판은 한 사람에 2개, 전략판은 한 팀에 4개를 씁니다. */
export const YUT_CLASSIC_PIECES = 2;
export const YUT_STRATEGY_PIECES = 4;
const STRATEGY_TEAMS = ["blue", "white"] as const;
const CLASSIC_TEAMS = ["east", "south", "west", "north"] as const;

export interface YutStartPlayer {
  uid: string;
  nickname: string;
  characterId: string;
  seatIndex: number;
}

/** Classic Yut supports 2–4 players; the two strategy products require four. */
export function createYutGame(gameId: YutGameId, players: YutStartPlayer[], now: number): YutGameState {
  assertStartPlayers(gameId, players);
  const strategy = gameId !== "yut";
  const publicPlayers = Object.fromEntries(players.map((player) => [player.uid, {
    ...player,
    team: strategy ? STRATEGY_TEAMS[player.seatIndex % 2] : CLASSIC_TEAMS[player.seatIndex],
    status: "alive" as const,
  } satisfies YutPlayer]));
  const seated = [...players].sort((a, b) => a.seatIndex - b.seatIndex);
  const first = strategy ? seated[0] : seated[gameRandomInt(seated.length)];
  const pieces: YutPublicState["pieces"] = {};
  if (strategy) {
    for (const team of STRATEGY_TEAMS) pieces[team] = Array.from({length: YUT_STRATEGY_PIECES}, (_, id) => readyPiece(id));
  } else {
    for (const player of players) pieces[player.uid] = Array.from({length: YUT_CLASSIC_PIECES}, (_, id) => readyPiece(id));
  }
  const privateState: Record<string, YutPrivatePlayer> = Object.fromEntries(
    players.map(({uid}) => [uid, {choiceSubmitted: false}]),
  );
  return {
    public: {
      gameType: gameId,
      status: "playing",
      phase: strategy ? "selecting" : "rolling",
      round: 1,
      revision: 0,
      turnUid: first.uid,
      turnTeam: strategy ? publicPlayers[first.uid].team : null,
      turnDeadlineAt: now + YUT_TURN_MS,
      choiceCount: 0,
      players: publicPlayers,
      pieces,
      pool: [],
      lastRoll: null,
      lastMove: null,
      history: [],
      winnerUid: null,
      winningTeam: null,
      finishOrder: [],
      throwStartedAt: null,
      lastFall: null,
      preview: null,
      startedAt: now,
      updatedAt: now,
    },
    private: privateState,
    server: {},
  };
}

/**
 * RTDB drops empty arrays, so a state read back from the database may miss
 * `pool`, `history` or a ready piece's `path`. Every mutation calls this first.
 */
export function normalizeYutGame(game: YutGameState): YutGameState {
  const pub = game.public;
  pub.pool = Array.isArray(pub.pool) ? pub.pool.filter(Boolean) : [];
  pub.history = Array.isArray(pub.history) ? pub.history.filter(Boolean) : [];
  pub.lastMove = pub.lastMove ?? null;
  pub.lastRoll = pub.lastRoll ?? null;
  pub.finishOrder = Array.isArray(pub.finishOrder) ? pub.finishOrder.filter(Boolean) : [];
  pub.throwStartedAt = pub.throwStartedAt ?? null;
  pub.lastFall = pub.lastFall ?? null;
  pub.preview = pub.preview ?? null;
  pub.pieces = pub.pieces ?? {};
  for (const [owner, pieces] of Object.entries(pub.pieces)) {
    const list: YutPiece[] = Array.isArray(pieces) ? pieces : Object.values(pieces ?? {}) as YutPiece[];
    pub.pieces[owner] = list
      .filter(Boolean)
      .map((piece) => ({...piece, path: Array.isArray(piece.path) ? [...piece.path] : []}));
  }
  game.private = game.private ?? {};
  game.server = game.server ?? {};
  return game;
}

export function makeClassicRoll(actorUid: string, now: number): YutRoll {
  const stickUps = Array.from({length: 4}, () => gameRandomInt(2) === 1);
  return makeRoll(stickUps, now, actorUid, false);
}

export function makeStrategyRoll(
  choices: Record<string, boolean>,
  now: number,
): YutRoll {
  const stickUps = Object.keys(choices).sort().map((uid) => choices[uid]);
  return makeRoll(stickUps, now, null, true, choices);
}

function makeRoll(
  stickUps: boolean[], now: number, actorUid: string | null,
  strategy: boolean, choices?: Record<string, boolean>,
): YutRoll {
  // stickUps[i] === true → 둥근 앞면(× 세 개)이 위, false → 평평한 뒷면(배)이 위.
  // 전통 규칙대로 결과는 위로 나온 '평평한 뒷면' 개수로 셉니다.
  //   배 1 = 도, 2 = 개, 3 = 걸, 4 = 윷, 0(둥근 앞면 4개) = 모
  const upCount = stickUps.filter(Boolean).length;
  const flatCount = stickUps.length - upCount;
  // 빽도: 배가 하나만 나왔고, 일반판은 그게 로고가 찍힌 첫 번째 윷일 때입니다.
  const backDo = flatCount === 1 && (strategy || stickUps[0] === false);
  const name: YutResultName = backDo ? "backDo" : resultForFlatCount(flatCount);
  return {
    name,
    steps: stepsFor(name),
    upCount,
    stickUps,
    backDo,
    createdAt: now,
    actorUid,
    ...(choices ? {revealedChoices: choices} : {}),
  };
}

function stepsFor(name: YutResultName): number {
  return name === "backDo" ? -1 : name === "mo" ? 5 : name === "yut" ? 4 :
    name === "geol" ? 3 : name === "gae" ? 2 : 1;
}

function resultForFlatCount(count: number): YutResultName {
  return count === 0 ? "mo" : count === 1 ? "do" : count === 2 ? "gae" :
    count === 3 ? "geol" : "yut";
}

function assertThrower(pub: YutPublicState, uid: string): void {
  if (pub.gameType !== "yut" || pub.status !== "playing" || pub.phase !== "rolling" || pub.turnUid !== uid) {
    throw new HttpsError("failed-precondition", "현재 윷을 던질 차례가 아닙니다.");
  }
}

/** Classic: the phone started shaking (or pressing). Three seconds later it is 낙. */
export function beginClassicThrow(game: YutGameState, uid: string, now: number): void {
  const pub = game.public;
  assertThrower(pub, uid);
  if (isShaking(pub)) return;
  pub.throwStartedAt = now;
  pub.turnDeadlineAt = now + YUT_FALL_MS + YUT_FALL_GRACE_MS;
  touch(game, now);
}

/** 일시정지 뒤에 다시 이어지면 제한 시간이 새로 잡히므로 옛 흔들기로 보지 않습니다. */
function isShaking(pub: YutPublicState): boolean {
  return typeof pub.throwStartedAt === "number" && typeof pub.turnDeadlineAt === "number" &&
    pub.turnDeadlineAt - pub.throwStartedAt <= YUT_FALL_MS + YUT_FALL_GRACE_MS;
}

/** 휴대폰이 잰 시간이나 서버가 본 시간 중 하나라도 한계를 넘으면 낙입니다. */
export function isFallenThrow(pub: YutPublicState, heldMs: number, now: number): boolean {
  if (Number.isFinite(heldMs) && heldMs > YUT_FALL_MS) return true;
  return isShaking(pub) && now > Number(pub.turnDeadlineAt);
}

/** 낙: 모아 둔 결과까지 모두 잃고 차례가 끝납니다. */
export function applyClassicFall(game: YutGameState, uid: string, now: number): void {
  const pub = game.public;
  assertThrower(pub, uid);
  pub.lastFall = {actorUid: uid, createdAt: now};
  endTurn(game, now, YUT_REVEAL_MS);
  touch(game, now);
}

/** Classic: the current player throws all four sticks. */
export function applyClassicRoll(game: YutGameState, uid: string, now: number): YutRoll {
  assertThrower(game.public, uid);
  const roll = makeClassicRoll(uid, now);
  addRoll(game, roll, now);
  return roll;
}

/** Strategy: records one hidden side and reveals when everyone has chosen. */
export function submitStrategyChoice(game: YutGameState, uid: string, front: boolean, now: number): void {
  const pub = game.public;
  if (pub.gameType === "yut" || pub.status !== "playing" || pub.phase !== "selecting") {
    throw new HttpsError("failed-precondition", "앞면 또는 뒷면을 선택할 수 없습니다.");
  }
  const entry = game.private[uid];
  if (!entry) throw new HttpsError("permission-denied", "이번 차례 참가자가 아닙니다.");
  if (entry.choiceSubmitted) throw new HttpsError("already-exists", "이번 차례 선택을 이미 제출했습니다.");
  entry.choice = front;
  entry.choiceSubmitted = true;
  pub.choiceCount = Object.values(game.private).filter((player) => player.choiceSubmitted).length;
  pub.choiceUids = submittedUids(game);
  if (pub.choiceCount >= Object.keys(game.private).length) resolveStrategyChoices(game, now);
  else touch(game, now);
}

/** Reveals all submitted sides only after every connected player has chosen. */
export function resolveStrategyChoices(game: YutGameState, now: number): void {
  const alive = alivePlayers(game);
  const choices: Record<string, boolean> = {};
  for (const player of alive) {
    const choice = game.private[player.uid]?.choice;
    if (typeof choice !== "boolean") return;
    choices[player.uid] = choice;
  }
  game.public.choiceCount = alive.length;
  addRoll(game, makeStrategyRoll(choices, now), now);
}

/**
 * Adds a throw to this turn's pool. Yut and mo throw again before moving;
 * everything else hands the pool to the tablet.
 */
function addRoll(game: YutGameState, roll: YutRoll, now: number): void {
  const pub = game.public;
  pub.lastRoll = roll;
  pub.history = [roll, ...pub.history].slice(0, 8);
  pub.pool = [...pub.pool, {name: roll.name, steps: roll.steps}];
  if (roll.name === "yut" || roll.name === "mo") {
    beginThrow(game, now, YUT_REVEAL_MS);
  } else {
    enterMoving(game, now, YUT_REVEAL_MS);
  }
  touch(game, now);
}

/** Starts another throw for the same side, keeping the unused pool. */
function beginThrow(game: YutGameState, now: number, animationMs = 0): void {
  const pub = game.public;
  pub.throwStartedAt = null;
  pub.preview = null;
  pub.phase = pub.gameType === "yut" ? "rolling" : "selecting";
  pub.choiceCount = 0;
  pub.choiceUids = [];
  pub.turnDeadlineAt = now + YUT_TURN_MS + animationMs;
  if (pub.gameType !== "yut") resetChoices(game);
}

/** Drops results no piece can use; an empty pool ends the turn. */
function enterMoving(game: YutGameState, now: number, animationMs = 0): void {
  const pub = game.public;
  pub.throwStartedAt = null;
  pub.preview = null;
  const owner = turnOwnerKey(pub);
  pub.pool = pub.pool.filter((entry) => isPoolEntryUsable(pub.pieces[owner] ?? [], entry));
  if (pub.pool.length === 0) {
    endTurn(game, now, animationMs);
    return;
  }
  pub.phase = "moving";
  pub.choiceCount = 0;
  pub.choiceUids = [];
  pub.turnDeadlineAt = now + YUT_TURN_MS + animationMs;
}

export function isPoolEntryUsable(pieces: YutPiece[], entry: YutPoolEntry): boolean {
  return pieces.some((piece) => canPieceUse(piece, entry));
}

export function canPieceUse(piece: YutPiece, entry: YutPoolEntry): boolean {
  if (piece.status === "finished") return false;
  return entry.steps >= 0 || piece.status === "onBoard";
}

/** 지금 말을 고를 수 있는 사람인지 확인합니다. 전략판은 팀에서 이번에 옮길 한 명입니다. */
export function assertYutMover(game: YutGameState, uid: string): void {
  const pub = game.public;
  if (pub.status !== "playing" || pub.phase !== "moving" || pub.turnUid !== uid) {
    throw new HttpsError("failed-precondition", "지금은 말을 옮길 차례가 아닙니다.");
  }
}

/** 고르는 중인 말을 태블릿에 미리 보여 줍니다. 말이나 결과를 바꾸지는 않습니다. */
export function previewYutMove(
  game: YutGameState, uid: string, preview: YutMovePreview | null, now: number,
): void {
  const pub = game.public;
  assertYutMover(game, uid);
  if (preview) {
    const piece = (pub.pieces[turnOwnerKey(pub)] ?? []).find((entry) => entry.id === preview.pieceId);
    const result = pub.pool[preview.poolIndex];
    if (!piece || !result || !canPieceUse(piece, result)) {
      throw new HttpsError("invalid-argument", "움직일 말을 골라주세요.");
    }
  }
  pub.preview = preview;
  touch(game, now);
}

/** Applies one pooled result to one piece (and every piece stacked with it). */
export function moveYutPiece(
  game: YutGameState,
  pieceId: number,
  poolIndex: number,
  now: number,
): Record<string, unknown> {
  const pub = game.public;
  if (pub.status !== "playing" || pub.phase !== "moving") {
    throw new HttpsError("failed-precondition", "지금은 말을 옮길 수 없습니다.");
  }
  const entry = pub.pool[poolIndex];
  if (!entry) throw new HttpsError("invalid-argument", "사용할 윷을 골라주세요.");
  const ownerKey = turnOwnerKey(pub);
  const ownPieces = pub.pieces[ownerKey] ?? [];
  const selected = ownPieces.find((piece) => piece.id === pieceId);
  if (!selected || !canPieceUse(selected, entry)) {
    throw new HttpsError("invalid-argument", entry.steps < 0 ?
      "백도는 판 위의 말만 움직일 수 있습니다." : "움직일 말을 골라주세요.");
  }

  const carried = selected.status === "onBoard" ?
    ownPieces.filter((piece) => piece.status === "onBoard" && piece.position === selected.position) :
    [selected];
  const origin = selected.status === "onBoard" ? selected.position : -1;
  const before = selected.path.length;
  const movedPath = advancePath(selected.path, entry.steps);
  const destination = movedPath[movedPath.length - 1] ?? -1;
  for (const piece of carried) {
    piece.path = [...movedPath];
    piece.position = destination === YUT_HOME ? YUT_HOME : destination;
    piece.status = destination === YUT_HOME ? "finished" : destination < 0 ? "ready" : "onBoard";
  }
  const visited = entry.steps < 0 ?
    [origin, destination] :
    [origin, ...movedPath.slice(Math.max(0, before))];

  const captured: {owner: string; pieceIds: number[]}[] = [];
  if (destination >= 0 && destination < YUT_HOME) {
    for (const [owner, pieces] of Object.entries(pub.pieces)) {
      if (owner === ownerKey) continue;
      const hits = pieces.filter((piece) => piece.status === "onBoard" && piece.position === destination);
      if (hits.length === 0) continue;
      for (const piece of hits) {
        piece.position = -1;
        piece.path = [];
        piece.status = "ready";
      }
      captured.push({owner, pieceIds: hits.map((piece) => piece.id)});
    }
  }

  const fate = applyYutFate(pub, carried, destination);
  const animationMs = YUT_MOVE_ANIMATION_MS + (fate ? YUT_FATE_ANIMATION_MS : 0);

  pub.preview = null;
  pub.pool.splice(poolIndex, 1);
  const extraThrow = captured.length > 0;
  pub.lastMove = {
    owner: ownerKey,
    pieceIds: carried.map((piece) => piece.id),
    path: visited,
    result: entry.name,
    captured,
    extraThrow,
    ...(fate ? {fate} : {}),
    createdAt: now,
  };
  touch(game, now);

  if (ownPieces.filter((piece) => piece.status === "finished").length >= YUT_WIN_PIECES) {
    if (pub.gameType !== "yut") {
      const team = ownerKey as YutTeam;
      finishYutGame(game, now, "winner", null, team);
      return {success: true, type: "winner", winnerUid: null, winningTeam: team, revision: pub.revision};
    }
    // 일반판은 1등이 나와도 이어집니다. 남은 결과는 버리고 다음 사람에게 넘깁니다.
    pub.finishOrder = [...(pub.finishOrder ?? []), ownerKey];
    const ended = finishWhenRanked(game, now);
    if (!ended) endTurn(game, now, animationMs);
    return {
      success: true, type: ended ? "winner" : "playerFinished",
      winnerUid: pub.winnerUid, winningTeam: pub.winningTeam,
      rank: pub.finishOrder.indexOf(ownerKey) + 1, revision: pub.revision,
    };
  }

  if (extraThrow) beginThrow(game, now, animationMs);
  else enterMoving(game, now, animationMs);
  return {
    success: true,
    type: "pieceMoved",
    from: origin,
    to: destination,
    movedPieceIds: carried.map((piece) => piece.id),
    captured,
    extraThrow,
    revision: pub.revision,
  };
}

/** 한 명만 남으면 그 사람이 꼴찌로 정해지고 경기가 끝납니다. */
function finishWhenRanked(game: YutGameState, now: number): boolean {
  const pub = game.public;
  const order = pub.finishOrder ?? [];
  if (order.length === 0) return false;
  const racing = racingPlayers(pub);
  if (racing.length > 1) return false;
  pub.finishOrder = [...order, ...racing.map((player) => player.uid)];
  const winnerUid = pub.finishOrder[0];
  finishYutGame(game, now, "winner", winnerUid, pub.players[winnerUid]?.team ?? null);
  return true;
}

/** 집까지 남은 칸 수입니다. 지름길에 멈춘 말은 짧은 길로 셉니다. */
function stepsToHome(piece: YutPiece): number {
  for (let steps = 1; steps <= YUT_HOME; steps += 1) {
    if (advancePath(piece.path, steps).includes(YUT_HOME)) return steps;
  }
  return YUT_HOME;
}

/** 전략판에서 천국·지옥에 멈춘 말을 바로 내보내거나 처음 자리로 돌려보냅니다. */
function applyYutFate(pub: YutPublicState, pieces: YutPiece[], destination: number): YutFate | null {
  if (pub.gameType !== "strategy_yut") return null;
  const heaven = destination === YUT_HEAVEN_NODE;
  if (!heaven && destination !== YUT_HELL_NODE) return null;
  for (const piece of pieces) {
    piece.path = [];
    piece.position = heaven ? YUT_HOME : -1;
    piece.status = heaven ? "finished" : "ready";
  }
  return heaven ? "heaven" : "hell";
}

/** The timeout move: the first usable result on the leading piece. */
export function autoMoveYut(game: YutGameState, now: number): void {
  const pub = game.public;
  const pieces = pub.pieces[turnOwnerKey(pub)] ?? [];
  const ordered = [...pieces].sort((a, b) =>
    (b.status === "onBoard" ? 1 : 0) - (a.status === "onBoard" ? 1 : 0) || stepsToHome(a) - stepsToHome(b));
  for (let index = 0; index < pub.pool.length; index += 1) {
    const piece = ordered.find((candidate) => canPieceUse(candidate, pub.pool[index]));
    if (piece) {
      moveYutPiece(game, piece.id, index, now);
      return;
    }
  }
  pub.pool = [];
  endTurn(game, now);
  touch(game, now);
}

/** Hands the turn to the other team or the next classic player. */
function endTurn(game: YutGameState, now: number, animationMs = 0): void {
  const pub = game.public;
  pub.pool = [];
  pub.throwStartedAt = null;
  pub.preview = null;
  pub.round += 1;
  if (pub.gameType === "yut") {
    pub.turnUid = nextClassicPlayer(pub, pub.turnUid ?? "");
    pub.phase = "rolling";
    pub.choiceCount = 0;
    pub.turnDeadlineAt = now + YUT_TURN_MS + animationMs;
    return;
  }
  const nextTeam: YutTeam = pub.turnTeam === "blue" ? "white" : "blue";
  const nextUid = nextTeamPlayer(pub, nextTeam);
  if (!nextUid) {
    finishYutGame(game, now, "insufficientPlayers");
    return;
  }
  pub.turnTeam = nextTeam;
  pub.turnUid = nextUid;
  beginThrow(game, now, animationMs);
}

export function finishYutGame(
  game: YutGameState,
  now: number,
  reason: "winner" | "manual" | "insufficientPlayers",
  winnerUid: string | null = null,
  winningTeam: YutTeam | null = null,
): void {
  const pub = game.public;
  pub.status = "finished";
  pub.phase = "finished";
  pub.finishReason = reason;
  pub.turnUid = null;
  pub.turnTeam = null;
  pub.turnDeadlineAt = null;
  pub.throwStartedAt = null;
  pub.preview = null;
  pub.pool = [];
  pub.winnerUid = winnerUid;
  pub.winningTeam = winningTeam;
  pub.revision += 1;
  pub.updatedAt = now;
  game.private = {};
}

/**
 * The 29-node board. Node 0 is the start corner (bottom right), the outer
 * ring runs 1–19 counter-clockwise with corners 5, 10 and 15, and the two
 * diagonals are 5→20→21→22→23→24→15 and 10→25→26→22→27→28→0.
 *
 * A piece that starts its move on corner 5 or 10 takes the diagonal, and
 * one that starts on the centre heads straight for home. Any step past node
 * 0 takes the piece home. Back-do retraces the last step.
 */
export function advancePath(path: number[], steps: number): number[] {
  const next = [...path];
  if (steps < 0) {
    if (next.length > 1) next.pop();
    else if (next[0] === YUT_START_NODE) next[0] = 19;
    else if (next.length === 1) next[0] = YUT_START_NODE;
    return next;
  }
  const startNode = next[next.length - 1];
  for (let step = 0; step < steps; step += 1) {
    const position = next[next.length - 1];
    if (position === undefined) {
      next.push(1);
      continue;
    }
    if (position === YUT_HOME) break;
    const isFirst = step === 0 && position === startNode;
    next.push(nextYutNode(position, next[next.length - 2], isFirst));
    if (next[next.length - 1] === YUT_HOME) break;
  }
  return next;
}

export function nextYutNode(position: number, previous: number | undefined, startsHere: boolean): number {
  switch (position) {
  case 0: return YUT_HOME;
  case 5: return startsHere ? 20 : 6;
  case 10: return startsHere ? 25 : 11;
  case 19: return 0;
  case 20: return 21;
  case 21: return 22;
  case 22: return startsHere || previous !== 21 ? 27 : 23;
  case 23: return 24;
  case 24: return 15;
  case 25: return 26;
  case 26: return 22;
  case 27: return 28;
  case 28: return 0;
  default: return position + 1;
  }
}

export function markPlayerEliminated(game: YutGameState, uid: string, now: number): void {
  normalizeYutGame(game);
  const pub = game.public;
  const player = pub.players[uid];
  if (!player || player.status !== "alive") return;
  player.status = "eliminated";
  delete game.private[uid];
  const finishedClassic = pub.gameType === "yut" && (pub.finishOrder ?? []).includes(uid);
  // 일반판에서 나간 사람의 말은 판에서 치우고 남은 사람끼리 이어 갑니다.
  if (pub.gameType === "yut" && !finishedClassic) delete pub.pieces[uid];
  if (pub.gameType === "yut" && finishWhenRanked(game, now)) return;
  const alive = alivePlayers(game);
  // 전략판은 네 명이 윷을 하나씩 맡으므로 한 명만 나가도 끝냅니다(파이널콜과 같음).
  if (alive.length < 2 || pub.gameType !== "yut") {
    finishYutGame(game, now, "insufficientPlayers");
    return;
  }
  if (pub.turnUid === uid) endTurn(game, now);
  pub.revision += 1;
  pub.updatedAt = now;
  pub.turnDeadlineAt = pub.status === "playing" ? now + YUT_TURN_MS : null;
}

export function finishForInsufficientPlayers(game: YutGameState, now: number): void {
  if (game.public.status === "playing") finishYutGame(game, now, "insufficientPlayers");
}

/** Server-side timeout: random hidden choices, an automatic throw or move. */
export function timeoutYutTurn(game: YutGameState, now: number): void {
  const pub = game.public;
  if (pub.status !== "playing" || !pub.turnDeadlineAt || now < pub.turnDeadlineAt) return;
  if (pub.phase === "selecting") {
    for (const entry of Object.values(game.private)) {
      if (entry.choiceSubmitted) continue;
      entry.choice = gameRandomInt(2) === 1;
      entry.choiceSubmitted = true;
    }
    resolveStrategyChoices(game, now);
  } else if (pub.phase === "rolling" && pub.turnUid) {
    if (isShaking(pub)) applyClassicFall(game, pub.turnUid, now);
    else applyClassicRoll(game, pub.turnUid, now);
  } else if (pub.phase === "moving") {
    autoMoveYut(game, now);
  }
}

export function turnOwnerKey(pub: YutPublicState): string {
  return pub.gameType === "yut" ? String(pub.turnUid) : String(pub.turnTeam);
}

function submittedUids(game: YutGameState): string[] {
  return Object.entries(game.private).filter(([, entry]) => entry.choiceSubmitted).map(([uid]) => uid);
}

function resetChoices(game: YutGameState): void {
  game.private = Object.fromEntries(alivePlayers(game).map(({uid}) =>
    [uid, {choiceSubmitted: false}],
  ));
}

function nextClassicPlayer(pub: YutPublicState, uid: string): string {
  const seat = pub.players[uid]?.seatIndex ?? -1;
  const players = racingPlayers(pub);
  return (players.find((player) => player.seatIndex > seat) ?? players[0])?.uid ?? uid;
}

/** 아직 완주하지 않은 참가자입니다. 완주한 사람은 구경만 합니다. */
function racingPlayers(pub: YutPublicState): YutPlayer[] {
  const done = new Set(pub.finishOrder ?? []);
  return alivePlayers({public: pub}).filter((player) => !done.has(player.uid));
}

/** Teammates take turns choosing pieces; the last mover of the team is skipped. */
function nextTeamPlayer(pub: YutPublicState, team: YutTeam): string | undefined {
  const players = alivePlayers({public: pub} as YutGameState).filter((player) => player.team === team);
  if (players.length === 0) return undefined;
  const turns = (pub.round - 1) >> 1;
  return players[turns % players.length].uid;
}

function alivePlayers(game: Pick<YutGameState, "public">): YutPlayer[] {
  return Object.values(game.public.players).filter((player) => player.status === "alive")
    .sort((a, b) => a.seatIndex - b.seatIndex);
}

function readyPiece(id: number): YutPiece {
  return {id, position: -1, path: [], status: "ready"};
}

function touch(game: YutGameState, now: number): void {
  game.public.revision += 1;
  game.public.updatedAt = now;
}

function assertStartPlayers(gameId: YutGameId, players: YutStartPlayer[]): void {
  const seats = players.map((player) => player.seatIndex).sort((a, b) => a - b);
  const strategy = gameId !== "yut";
  const validCount = strategy ? players.length === 4 : players.length >= 2 && players.length <= 4;
  if (!validCount || seats.some((seat, index) => seat !== index)) {
    const message = strategy ? "전략 윷놀이는 네 명의 자리를 먼저 정해주세요." : "윷놀이는 두 명에서 네 명까지 자리를 정해주세요.";
    throw new HttpsError("failed-precondition", message);
  }
}
