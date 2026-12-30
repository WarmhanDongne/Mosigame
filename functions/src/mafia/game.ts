/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {HttpsError} from "firebase-functions/v2/https";
import {isSafeRecordKey} from "../common/own-entry.js";
import {StartPlayer} from "../common/room-game-callables.js";
import {gameRandomInt} from "../common/transaction-random.js";
import {MafiaGameState, MafiaPhase, MafiaRole, MafiaSide, MafiaVerdict} from "./types.js";

export const MAFIA_MIN_PLAYERS = 5;
export const MAFIA_MAX_PLAYERS = 8;

// 단계별 제한 시간입니다. 앱 `MafiaTiming`과 같은 값입니다.
export const MAFIA_ROLE_MS = 20_000;
/** 밤은 모두 일찍 골라도 끝까지 기다립니다. 길이로 누가 특수 역할인지 알 수 없게 합니다. */
export const MAFIA_NIGHT_MS = 20_000;
export const MAFIA_MEET_MS = 60_000;
export const MAFIA_VOTE_MS = 20_000;
/** 밤이 될 때 휴대폰을 가려 주는 시간입니다. */
export const MAFIA_COVER_MS = 2_000;
/** 덮개가 내려오고 아침이 밝아 소식을 알리는 시간입니다. */
export const MAFIA_DAWN_SAFE_MS = 6_300;
export const MAFIA_DAWN_DEATH_MS = 7_600;
/** 표를 하나씩 공개하는 간격입니다. */
export const MAFIA_BALLOT_MS = 380;
export const MAFIA_TIE_MS = 3_800;
export const MAFIA_VERDICT_MS = 7_300;

/** 멈췄다 이어 할 때 되돌려 줄 수 있는 단계별 최대 시간입니다. 연출 단계는 남은 만큼만 둡니다. */
export function mafiaPhaseLimitMs(phase: string | undefined): number | undefined {
  return ({
    role: MAFIA_ROLE_MS, night: MAFIA_COVER_MS + MAFIA_NIGHT_MS, meet: MAFIA_MEET_MS, vote: MAFIA_VOTE_MS,
  } as Record<string, number>)[phase ?? ""];
}

/** 다섯 명까지는 마피아가 한 명, 여섯 명부터 두 명입니다. */
export function mafiaCountFor(players: number): number {
  return players > 5 ? 2 : 1;
}

export function dealMafiaRoles(uids: string[]): Record<string, MafiaRole> {
  const deck: MafiaRole[] = [...Array<MafiaRole>(mafiaCountFor(uids.length)).fill("mafia"), "police", "doctor"];
  while (deck.length < uids.length) deck.push("citizen");
  for (let i = deck.length - 1; i > 0; i--) {
    const j = gameRandomInt(i + 1);
    [deck[i], deck[j]] = [deck[j], deck[i]];
  }
  return Object.fromEntries(uids.map((uid, index) => [uid, deck[index]]));
}

export function createMafiaGame(players: StartPlayer[], now: number): MafiaGameState {
  if (players.length < MAFIA_MIN_PLAYERS || players.length > MAFIA_MAX_PLAYERS) {
    throw new HttpsError("failed-precondition", "마피아는 5~8명이 할 수 있습니다.");
  }
  if (new Set(players.map((player) => player.seatIndex)).size !== players.length) {
    throw new HttpsError("failed-precondition", "자리 배치를 다시 확인해주세요.");
  }
  const roles = dealMafiaRoles(players.map(({uid}) => uid));
  const game: MafiaGameState = {
    public: {
      gameType: "mafia", status: "playing", phase: "role", round: 1, revision: 0,
      turnUid: null, turnDeadlineAt: now + MAFIA_ROLE_MS,
      players: Object.fromEntries(players.map((player) => [player.uid, {...player, status: "alive" as const}])),
      mafiaCount: mafiaCountFor(players.length),
      readyUids: [], votedUids: [], dawn: null, verdict: null, revealed: {},
      winningSide: null, winnerUids: [], startedAt: now, updatedAt: now,
    },
    private: Object.fromEntries(players.map(({uid}) => [uid, {role: roles[uid], target: null, locked: false}])),
    server: {roles, votes: {}},
  };
  syncMates(game);
  return game;
}

const list = (value: unknown): string[] =>
  Object.values((value ?? {}) as object).filter((item): item is string => typeof item === "string");

/** RTDB는 빈 배열과 null을 지우므로, 읽은 상태를 바꾸기 전에 늘 먼저 부릅니다. */
export function normalizeMafia(game: MafiaGameState): MafiaGameState {
  const pub = game.public;
  pub.turnUid = pub.turnUid ?? null;
  pub.readyUids = list(pub.readyUids);
  pub.votedUids = list(pub.votedUids);
  pub.winnerUids = list(pub.winnerUids);
  pub.dawn = pub.dawn ? {...pub.dawn, uid: pub.dawn.uid ?? null} : null;
  pub.verdict = pub.verdict ? {tally: pub.verdict.tally ?? {}, uid: pub.verdict.uid ?? null, role: pub.verdict.role ?? null} : null;
  pub.revealed = pub.revealed ?? {};
  pub.winningSide = pub.winningSide ?? null;
  game.private = game.private ?? {};
  for (const entry of Object.values(game.private)) {
    entry.target = entry.target ?? null;
    entry.locked = entry.locked === true;
  }
  game.server.votes = game.server.votes ?? {};
  return game;
}

export function alivePlayers(game: MafiaGameState, role?: MafiaRole): string[] {
  return Object.values(game.public.players)
    .filter((player) => player.status === "alive" && (!role || game.server.roles[player.uid] === role))
    .sort((a, b) => a.seatIndex - b.seatIndex)
    .map((player) => player.uid);
}

function touch(game: MafiaGameState, now: number): void {
  game.public.revision += 1;
  game.public.updatedAt = now;
}

function open(game: MafiaGameState, phase: MafiaPhase, now: number, duration: number): void {
  game.public.phase = phase;
  game.public.turnDeadlineAt = now + duration;
}

/** 살아 있는 마피아끼리 서로의 의견을 볼 수 있게 맞춰 둡니다. */
function syncMates(game: MafiaGameState): void {
  const mafia = alivePlayers(game, "mafia");
  for (const uid of mafia) {
    const entry = game.private[uid];
    if (!entry) continue;
    const mates = mafia.filter((other) => other !== uid);
    if (mates.length === 0) delete entry.mates;
    else entry.mates = Object.fromEntries(mates.map((other) => [other, game.private[other]?.target ?? ""]));
  }
}

function requirePhase(game: MafiaGameState, uid: string, phase: MafiaPhase): void {
  const pub = game.public;
  if (pub.status !== "playing" || pub.phase !== phase || pub.players[uid]?.status !== "alive") {
    throw new HttpsError("failed-precondition", "지금은 할 수 없는 행동입니다.");
  }
}

function requireTarget(game: MafiaGameState, value: unknown): string {
  if (typeof value !== "string" || !isSafeRecordKey(value) || game.public.players[value]?.status !== "alive") {
    throw new HttpsError("invalid-argument", "사람을 다시 골라주세요.");
  }
  return value;
}

/** 신분을 확인했습니다. 모두 확인하면 바로 첫 번째 밤이 됩니다. */
export function confirmMafiaRole(game: MafiaGameState, uid: string, now: number): void {
  requirePhase(game, uid, "role");
  const pub = game.public;
  if (pub.readyUids.includes(uid)) return;
  pub.readyUids.push(uid);
  if (alivePlayers(game).every((other) => pub.readyUids.includes(other))) startNight(game, now);
  touch(game, now);
}

function startNight(game: MafiaGameState, now: number): void {
  const pub = game.public;
  pub.readyUids = [];
  pub.votedUids = [];
  pub.dawn = null;
  pub.verdict = null;
  game.server.votes = {};
  for (const entry of Object.values(game.private)) {
    entry.target = null;
    entry.locked = false;
  }
  syncMates(game);
  open(game, "night", now, MAFIA_COVER_MS + MAFIA_NIGHT_MS);
}

/**
 * 밤에 한 사람을 고릅니다. [confirm]이면 확정합니다.
 *
 * 마피아가 둘이면 확정 전 의견이 서로에게 보이고, 의견이 같을 때만 확정됩니다.
 * 한 사람이 확정하면 동료도 함께 확정됩니다. 경찰은 확정하는 순간 결과를 압니다.
 */
export function chooseMafiaTarget(
  game: MafiaGameState, uid: string, target: unknown, confirm: boolean, now: number,
): void {
  requirePhase(game, uid, "night");
  const chosen = requireTarget(game, target); const entry = game.private[uid]; const role = game.server.roles[uid];
  if (role === "citizen") throw new HttpsError("failed-precondition", "시민은 밤에 고를 수 없습니다.");
  if (entry.locked) throw new HttpsError("failed-precondition", "이미 정했습니다.");
  if (role !== "doctor" && chosen === uid || role === "mafia" && game.server.roles[chosen] === "mafia") {
    throw new HttpsError("failed-precondition", "고를 수 없는 사람입니다.");
  }
  entry.target = chosen;
  if (role === "mafia") {
    const mafia = alivePlayers(game, "mafia");
    if (confirm) {
      if (mafia.some((other) => game.private[other]?.target !== chosen)) {
        throw new HttpsError("failed-precondition", "동료와 의견이 같아야 정할 수 있습니다.");
      }
      for (const other of mafia) game.private[other].locked = true;
    }
    syncMates(game);
  } else if (confirm) {
    lockSoloChoice(game, uid);
  }
  touch(game, now);
}

function lockSoloChoice(game: MafiaGameState, uid: string): void {
  const entry = game.private[uid];
  entry.locked = true;
  if (entry.role === "police" && entry.target) {
    entry.checked = {...entry.checked, [entry.target]: game.server.roles[entry.target] === "mafia"};
  }
}

/** 밤이 끝나면 고르던 것까지 확정하고 아침 소식을 만듭니다. */
function resolveNight(game: MafiaGameState, now: number): void {
  const pub = game.public;
  for (const uid of [...alivePlayers(game, "police"), ...alivePlayers(game, "doctor")]) {
    if (!game.private[uid].locked) lockSoloChoice(game, uid);
  }
  const choices = alivePlayers(game, "mafia").map((uid) => game.private[uid].target);
  const kill = choices.length > 0 && choices.every((choice) => choice === choices[0]) ? choices[0] : null;
  const saved = alivePlayers(game, "doctor").some((uid) => kill && game.private[uid].target === kill);
  if (!kill || saved || pub.players[kill]?.status !== "alive") {
    pub.dawn = {kind: saved ? "safe" : "split", uid: null};
    open(game, "dawn", now, MAFIA_DAWN_SAFE_MS);
    return;
  }
  pub.players[kill].status = "eliminated";
  pub.dawn = {kind: "death", uid: kill};
  syncMates(game);
  open(game, "dawn", now, MAFIA_DAWN_DEATH_MS);
}

function startMeeting(game: MafiaGameState, now: number): void {
  game.public.readyUids = [];
  open(game, "meet", now, MAFIA_MEET_MS);
}

/** 회의를 일찍 끝내자고 합니다. 살아 있는 사람의 절반이 넘으면 바로 투표합니다. */
export function requestMafiaVote(game: MafiaGameState, uid: string, now: number): void {
  requirePhase(game, uid, "meet");
  const pub = game.public;
  if (pub.readyUids.includes(uid)) return;
  pub.readyUids.push(uid);
  if (pub.readyUids.length * 2 > alivePlayers(game).length) startVote(game, now);
  touch(game, now);
}

function startVote(game: MafiaGameState, now: number): void {
  game.public.readyUids = [];
  game.public.votedUids = [];
  game.server.votes = {};
  open(game, "vote", now, MAFIA_VOTE_MS);
}

/** 한 사람에게 투표합니다. [target]이 null이면 기권입니다. 모두 마치면 바로 공개합니다. */
export function castMafiaVote(game: MafiaGameState, uid: string, target: unknown, now: number): void {
  requirePhase(game, uid, "vote");
  const pub = game.public;
  if (pub.votedUids.includes(uid)) throw new HttpsError("failed-precondition", "이미 투표했습니다.");
  if (target !== null && target !== undefined) {
    const chosen = requireTarget(game, target);
    if (chosen === uid) throw new HttpsError("failed-precondition", "나에게는 투표할 수 없습니다.");
    game.server.votes[uid] = chosen;
  }
  pub.votedUids.push(uid);
  countWhenReady(game, now);
  touch(game, now);
}

function countWhenReady(game: MafiaGameState, now: number): void {
  if (alivePlayers(game).every((uid) => game.public.votedUids.includes(uid))) countVotes(game, now);
}

export function tallyMafiaVotes(game: MafiaGameState): MafiaVerdict {
  const tally: Record<string, number> = {};
  for (const [voter, target] of Object.entries(game.server.votes)) {
    if (game.public.players[voter]?.status !== "alive" || game.public.players[target]?.status !== "alive") continue;
    tally[target] = (tally[target] ?? 0) + 1;
  }
  const top = Math.max(0, ...Object.values(tally));
  const leaders = Object.keys(tally).filter((uid) => tally[uid] === top);
  const uid = leaders.length === 1 ? leaders[0] : null;
  return {tally, uid, role: uid ? game.server.roles[uid] : null};
}

function countVotes(game: MafiaGameState, now: number): void {
  const pub = game.public; const verdict = tallyMafiaVotes(game);
  pub.verdict = verdict;
  const ballots = Object.values(verdict.tally).reduce((total, count) => total + count, 0) * MAFIA_BALLOT_MS;
  if (verdict.uid && verdict.role) {
    pub.players[verdict.uid].status = "eliminated";
    pub.revealed[verdict.uid] = verdict.role;
    syncMates(game);
  }
  open(game, "verdict", now, ballots + (verdict.uid ? MAFIA_VERDICT_MS : MAFIA_TIE_MS));
}

/** 이긴 편입니다. 아직이면 null입니다. */
export function mafiaWinningSide(game: MafiaGameState): MafiaSide | null {
  const mafia = alivePlayers(game, "mafia").length; const others = alivePlayers(game).length - mafia;
  return mafia === 0 ? "citizen" : mafia >= others ? "mafia" : null;
}

/** 제한 시간(또는 연출)이 끝나 태블릿이 다음 단계로 넘깁니다. */
export function advanceMafia(game: MafiaGameState, now: number): void {
  const pub = game.public;
  if (pub.status !== "playing" || !pub.turnDeadlineAt || now < pub.turnDeadlineAt) return;
  switch (pub.phase) {
  case "role": startNight(game, now); break;
  case "night": resolveNight(game, now); break;
  case "meet": startVote(game, now); break;
  case "vote": countVotes(game, now); break;
  case "dawn":
  case "verdict": {
    const side = mafiaWinningSide(game);
    if (side) return finishMafia(game, now, "winner", side);
    if (pub.phase === "dawn") {
      startMeeting(game, now);
    } else {
      pub.round += 1;
      startNight(game, now);
    }
    break;
  }
  default: return;
  }
  touch(game, now);
}

export function finishMafia(
  game: MafiaGameState, now: number, reason: "winner" | "manual" | "insufficientPlayers" = "manual",
  side: MafiaSide | null = null,
): void {
  const pub = game.public;
  if (pub.status === "finished") return;
  pub.status = "finished";
  pub.phase = "finished";
  pub.finishReason = reason;
  pub.turnDeadlineAt = null;
  pub.revealed = {...game.server.roles};
  pub.winningSide = side;
  // 밤이나 투표로 탈락한 사람도 자기 편이 이기면 함께 이깁니다.
  pub.winnerUids = side ? Object.keys(pub.players)
    .filter((uid) => (game.server.roles[uid] === "mafia") === (side === "mafia")) : [];
  touch(game, now);
}

/** 나간 사람을 빼고 이어 갑니다. 남은 사람으로 승부가 나 버리면 인원 부족으로 끝냅니다. */
export function excludeMafiaPlayer(game: MafiaGameState, uid: string, now: number): void {
  normalizeMafia(game);
  const pub = game.public; const player = pub.players[uid];
  if (pub.status !== "playing" || !player) return;
  delete game.private[uid];
  if (player.status !== "alive") return;
  player.status = "eliminated";
  pub.readyUids = pub.readyUids.filter((other) => other !== uid);
  pub.votedUids = pub.votedUids.filter((other) => other !== uid);
  if (mafiaWinningSide(game)) return finishMafia(game, now, "insufficientPlayers");
  syncMates(game);
  if (pub.phase === "role" && alivePlayers(game).every((other) => pub.readyUids.includes(other))) startNight(game, now);
  if (pub.phase === "vote") countWhenReady(game, now);
  touch(game, now);
}

export function finishMafiaForInsufficientPlayers(game: MafiaGameState, now: number): void {
  finishMafia(normalizeMafia(game), now, "insufficientPlayers");
}
