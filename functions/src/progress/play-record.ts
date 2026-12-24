/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {createHash} from "node:crypto";

// =========================================================================
// 플레이 기록 계산입니다. 저장소를 모르는 순수 함수만 둡니다.
//
//   users/{uid}.playStats   앱이 읽는 누적 기록
//   users/{uid}.lastPlay    정산 화면이 읽는 마지막 한 판의 전·후 기록
//   playHistory/{uid}       서버만 쓰는 중복 방지·집계 재료
// =========================================================================

export type PlayOutcome = "win" | "lose" | "draw";

/** 게임이 끝나는 트랜잭션 안에서 방에 남기는 결과입니다. */
export interface GameResult {
  gameInstanceId: string;
  gameId: string;
  draw: boolean;
  /** 참가자 uid마다 이겼는지입니다. */
  players: Record<string, boolean>;
  finishedAt: number;
}

export interface PlayStats {
  plays: number;
  wins: number;
  bestStreak: number;
  /** 지금 이어지는 연승입니다. */
  streak: number;
  /** 함께 플레이한 서로 다른 사람 수입니다. */
  friends: number;
  /** 1등을 해 본 게임의 가짓수입니다. */
  gamesWon: number;
}

export interface PlayHistory {
  /** 이미 반영한 판입니다. 트리거가 다시 실행돼도 두 번 세지 않습니다. */
  recentGames: string[];
  /** 함께 한 사람의 uid 해시입니다. 다른 사람의 uid를 그대로 남기지 않습니다. */
  coPlayers: string[];
  wonGames: string[];
}

type FinishedRoom = {
  players?: Record<string, {role?: string; status?: string} | null>;
  game?: {public?: Record<string, unknown>};
};

/** 규칙대로 승부가 난 판만 기록합니다. 진행자 종료·인원 부족은 세지 않습니다. */
export const SETTLED_REASONS = new Set([
  "winner", "draw", "citizenWin", "mafiaWin", "neutralWin",
]);
const RECENT_GAMES = 40;
/** 도전과제 목표(30명)보다 넉넉한 상한입니다. 문서가 끝없이 커지지 않게 합니다. */
const MAX_CO_PLAYERS = 500;

function uids(value: unknown): string[] {
  return value && typeof value === "object" ?
    Object.values(value).filter((uid): uid is string => typeof uid === "string" && uid.length > 0) : [];
}

function winnerUids(pub: Record<string, unknown>): Set<string> {
  const players = (pub.players ?? {}) as Record<string, {team?: unknown} | null>;
  // 팀전은 이긴 팀 모두가 승자입니다.
  if (typeof pub.winningTeam === "string" && Object.values(players).some((player) => player?.team === pub.winningTeam)) {
    const team = Object.entries(players).filter(([, player]) => player?.team === pub.winningTeam);
    // 일반 윷놀이도 말 색을 team으로 두므로 대표 승자 한 명만 승자입니다.
    if (pub.gameType !== "yut") return new Set(team.map(([uid]) => uid));
  }
  const many = uids(pub.winnerUids);
  if (many.length > 0) return new Set(many);
  return new Set(typeof pub.winnerUid === "string" ? [pub.winnerUid] : []);
}

/** 끝난 게임에서 기록할 결과를 만듭니다. 기록하지 않는 판이면 null입니다. */
export function buildGameResult(room: FinishedRoom, now: number): GameResult | null {
  const pub = room.game?.public;
  if (!pub || pub.status !== "finished" || !SETTLED_REASONS.has(String(pub.finishReason))) return null;
  const {gameInstanceId, gameType} = pub;
  if (typeof gameInstanceId !== "string" || !gameInstanceId || typeof gameType !== "string") return null;
  const winners = winnerUids(pub);
  const players = Object.fromEntries(Object.keys((pub.players ?? {}) as object)
    .filter((uid) => {
      const member = room.players?.[uid];
      return member && (member.role ?? "player") === "player" && (member.status ?? "active") === "active";
    })
    .map((uid) => [uid, winners.has(uid)]));
  if (Object.keys(players).length === 0) return null;
  return {gameInstanceId, gameId: gameType, draw: winners.size === 0, players, finishedAt: now};
}

function count(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) && value > 0 ? Math.floor(value) : 0;
}

export function parsePlayStats(raw: unknown): PlayStats {
  const value = (raw && typeof raw === "object" ? raw : {}) as Record<string, unknown>;
  return {
    plays: count(value.plays), wins: count(value.wins),
    bestStreak: count(value.bestStreak), streak: count(value.streak),
    friends: count(value.friends), gamesWon: count(value.gamesWon),
  };
}

export function parsePlayHistory(raw: unknown): PlayHistory {
  const value = (raw && typeof raw === "object" ? raw : {}) as Record<string, unknown>;
  return {recentGames: uids(value.recentGames), coPlayers: uids(value.coPlayers), wonGames: uids(value.wonGames)};
}

export function coPlayerKey(uid: string): string {
  return createHash("sha256").update(uid).digest("hex").slice(0, 16);
}

export function outcomeOf(result: GameResult, uid: string): PlayOutcome {
  return result.players[uid] ? "win" : result.draw ? "draw" : "lose";
}

/** 한 판을 더한 기록입니다. 이미 반영한 판이면 null입니다. */
export function applyGameResult(
  result: GameResult, uid: string, before: PlayStats, history: PlayHistory,
): {stats: PlayStats; history: PlayHistory; outcome: PlayOutcome} | null {
  if (!(uid in result.players) || history.recentGames.includes(result.gameInstanceId)) return null;
  const outcome = outcomeOf(result, uid);
  const others = Object.keys(result.players).filter((other) => other !== uid).map(coPlayerKey);
  const coPlayers = [...new Set([...history.coPlayers, ...others])].slice(0, MAX_CO_PLAYERS);
  const wonGames = outcome === "win" ? [...new Set([...history.wonGames, result.gameId])] : history.wonGames;
  // 무승부는 이긴 판이 아니므로 연승이 끊깁니다.
  const streak = outcome === "win" ? before.streak + 1 : 0;
  return {
    outcome,
    stats: {
      plays: before.plays + 1,
      wins: before.wins + (outcome === "win" ? 1 : 0),
      streak,
      bestStreak: Math.max(before.bestStreak, streak),
      friends: Math.max(before.friends, coPlayers.length),
      gamesWon: Math.max(before.gamesWon, wonGames.length),
    },
    history: {
      recentGames: [...history.recentGames, result.gameInstanceId].slice(-RECENT_GAMES),
      coPlayers, wonGames,
    },
  };
}
