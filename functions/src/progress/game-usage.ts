/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {onValueWritten} from "firebase-functions/v2/database";
import {SETTLED_REASONS} from "./play-record.js";
import {DATABASE_REGION} from "../common/regions.js";
import {KST_OFFSET_MS, SECOND_MS} from "../common/time.js";

// =========================================================================
// 서버가 직접 세는 하루 판 수입니다. 통계 동의와 상관없이 모든 판을 셉니다.
//
//   rooms/{code}/gameUsage     지금 판의 상태. 게임 상태를 바꾸는 트랜잭션이 함께 씁니다.
//   gameStatsDaily/{날짜}       한국 날짜마다 게임별 합계. 운영자만 읽습니다.
//   gameStatsRecent/events     두 번 세지 않으려고 남기는 최근 판 번호. 서버만 씁니다.
//
// 사람·방 코드·닉네임은 남기지 않습니다.
// =========================================================================
export interface GameUsage {
  gameInstanceId: string;
  gameId: string;
  state: "playing" | "completed" | "abandoned";
  players: number;
  startedAt: number;
  endedAt?: number;
}

export interface GameUsageChange {
  key: string;
  date: string;
  gameId: string;
  counts: Partial<Record<"starts" | "completed" | "abandoned" | "players" |
    "durationSeconds" | "completedSeconds", number>>;
}

type UsageRoom = {
  gameUsage?: GameUsage;
  game?: {public?: {gameInstanceId?: string; gameType?: string; finishReason?: unknown;
    startedAt?: number; players?: object}};
};

const RECENT_EVENTS = 500;
const RECENT_PATH = "events";

/** 게임을 시작하거나 끝낸 트랜잭션 안에서 부릅니다. */
export function markGameUsage(room: UsageRoom, now: number, finished: boolean): void {
  const pub = room.game?.public;
  if (!pub?.gameInstanceId || !pub.gameType) return;
  const same = room.gameUsage?.gameInstanceId === pub.gameInstanceId ? room.gameUsage : undefined;
  const base = {
    gameInstanceId: pub.gameInstanceId, gameId: pub.gameType,
    players: same?.players ?? Object.keys(pub.players ?? {}).length,
  };
  room.gameUsage = finished ? {
    ...base, state: SETTLED_REASONS.has(String(pub.finishReason)) ? "completed" : "abandoned",
    startedAt: same?.startedAt ?? pub.startedAt ?? now, endedAt: now,
  } : {...base, state: "playing", startedAt: now};
}

export function koreanDate(at: number): string {
  return new Date(at + KST_OFFSET_MS).toISOString().slice(0, 10);
}

function ended(usage: GameUsage, state: "completed" | "abandoned", at: number): GameUsageChange {
  const seconds = Math.max(0, Math.round((at - usage.startedAt) / SECOND_MS));
  return {key: `${usage.gameInstanceId}/end`, date: koreanDate(at), gameId: usage.gameId, counts: {
    [state]: 1, durationSeconds: seconds,
    // 중도 종료에는 켜 둔 채 비운 시간이 섞이므로, 끝까지 한 판의 시간을 따로 더합니다.
    ...(state === "completed" ? {completedSeconds: seconds} : {}),
  }};
}

/** 한 번의 상태 변화에서 셀 것을 고릅니다. */
export function gameUsageChanges(before: GameUsage | null, after: GameUsage | null, at: number): GameUsageChange[] {
  const changes: GameUsageChange[] = [];
  // 끝나기 전에 방이 사라지거나 새 판으로 바뀌었으면 중도 종료입니다.
  if (before?.state === "playing" && before.gameInstanceId !== after?.gameInstanceId) {
    changes.push(ended(before, "abandoned", at));
  }
  if (!after) return changes;
  const known = before?.gameInstanceId === after.gameInstanceId ? before : null;
  if (after.state === "playing") {
    if (!known) {
      changes.push({key: `${after.gameInstanceId}/start`, date: koreanDate(after.startedAt), gameId: after.gameId,
        counts: {starts: 1, players: after.players}});
    }
  } else if (!known || known.state === "playing") {
    changes.push(ended(after, after.state, after.endedAt ?? at));
  }
  return changes;
}

/** 트리거가 다시 실행돼도 한 번만 더합니다. */
export async function addGameUsage(
  db: Pick<Firestore, "collection" | "runTransaction">, changes: GameUsageChange[],
): Promise<number> {
  if (changes.length === 0) return 0;
  const recentRef = db.collection("gameStatsRecent").doc(RECENT_PATH);
  return db.runTransaction(async (transaction) => {
    const saved = (await transaction.get(recentRef)).data()?.keys;
    const recent = Array.isArray(saved) ? saved as string[] : [];
    const fresh = changes.filter((change) => !recent.includes(change.key));
    if (fresh.length === 0) return 0;
    for (const change of fresh) {
      transaction.set(db.collection("gameStatsDaily").doc(change.date), {
        date: change.date, updatedAt: FieldValue.serverTimestamp(),
        games: {[change.gameId]: Object.fromEntries(Object.entries(change.counts)
          .map(([name, value]) => [name, FieldValue.increment(value)]))},
      }, {merge: true});
    }
    transaction.set(recentRef, {keys: [...recent, ...fresh.map((change) => change.key)].slice(-RECENT_EVENTS)});
    return fresh.length;
  });
}

export const recordGameUsage = onValueWritten({
  ref: "/rooms/{roomCode}/gameUsage", region: DATABASE_REGION, retry: true,
}, async (event) => {
  const at = Date.parse(event.time);
  await addGameUsage(getFirestore(), gameUsageChanges(
    event.data.before.val(), event.data.after.val(), Number.isFinite(at) ? at : Date.now(),
  ));
});
