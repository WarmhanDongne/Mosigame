/* eslint-disable max-len, valid-jsdoc, require-jsdoc */
import {getDatabase} from "firebase-admin/database";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {logger} from "firebase-functions";
import {findGhostPlayers} from "../room/ghost-player-policy.js";
import {advanceCleanupCursor, cleanupScanPage} from "../room/room-cleanup.js";
import {runPrimedTransaction} from "../room/room-transaction.js";
import {expireRecoveryCauses, RecoveryRoom} from "./recovery-state.js";
import {isRoomShowingResult, returnFinishedRoomIfInsufficient} from "../room/finished-room-return.js";
import {FUNCTIONS_REGION} from "../common/regions.js";

/**
 * Reuse the existing scan; never exclude players or manufacture game progress.
 *
 * 중단 원인은 멈춘 게임에만 있으므로 멈춘 방만 내려받습니다. 진행 중인 방을 모두 읽으면
 * 쌓인 명령 기록까지 1분마다 전부 받게 됩니다. 색인 규칙이 아직 없으면 `get()`은 실패하고
 * `once("value")`는 모든 방을 받아 걸러 냅니다. 만료 처리가 멈추지 않도록 뒤쪽을 쓰되,
 * 읽는 양이 줄어들려면 `rooms/.indexOn` 규칙을 이 함수보다 먼저 배포해야 합니다.
 */
export const cleanupExpiredGameInterruptions = onSchedule({region: FUNCTIONS_REGION,
  schedule: "every 1 minutes", timeZone: "Asia/Seoul"}, async () => {
  const database = getDatabase();
  const now = Date.now();
  const snapshot = await database.ref("rooms").orderByChild("game/public/recovery/paused")
    .equalTo(true).once("value");
  const jobs: Array<() => Promise<unknown>> = [];
  snapshot.forEach((child) => {
    const preview = child.val() as RecoveryRoom;
    if (preview.status !== "playing") return;
    if (!Object.values(preview.game?.public.recovery?.causes ?? {}).some((c) =>
      c.deadlineAt !== undefined && c.deadlineAt <= now && !c.awaitingDecision)) return;
    jobs.push(async () => {
      await runPrimedTransaction(child.ref, (raw) => {
        if (!raw) return;
        const room = raw as RecoveryRoom;
        return expireRecoveryCauses(room, now) ? room : undefined;
      });
    });
  });
  // Limit transaction concurrency; do not add another room query or schedule.
  let failed = 0;
  for (let offset = 0; offset < jobs.length; offset += 10) {
    const results = await Promise.allSettled(jobs.slice(offset, offset + 10).map((job) => job()));
    failed += results.filter((result) => result.status === "rejected").length;
  }
  if (failed) throw new Error(`Game recovery transactions failed: ${failed}`);
});
export const cleanupGhostRoomPlayers = onSchedule(
  {
    region: FUNCTIONS_REGION,
    schedule: "every 5 minutes",
    timeZone: "Asia/Seoul",
  },
  async () => {
    const database = getDatabase();
    const now = Date.now();
    const cursorRef = database.ref("roomCleanupScan/ghostCursor");
    const cursor = (await cursorRef.get()).val() as string | null;
    const query = database.ref("rooms").orderByKey();
    const snapshot = await (cursor ? query.startAt(cursor) : query).limitToFirst(501).get();
    const entries: Array<{code: string; room: GhostRoom}> = [];
    snapshot.forEach((child) => {
      if (child.key) entries.push({code: child.key, room: child.val()});
    });
    const page = cleanupScanPage(entries, cursor, 500);
    let checked = 0; let removed = 0; let failed = 0;
    const candidates = page.page.filter(({room: preview}) =>
      findGhostPlayers({
        roomStatus: preview.status,
        gameStatus: preview.game?.public?.status,
        players: preview.players ?? {},
        room: preview,
        now,
      }).length > 0
    );
    for (let offset = 0; offset < candidates.length; offset += 10) {
      await Promise.all(candidates.slice(offset, offset + 10).map(async ({code}) => {
        try {
          let count = 0;
          const result = await runPrimedTransaction(database.ref(`rooms/${code}`), (raw) => {
            count = 0;
            if (!raw) return;
            const room = raw as GhostRoom;
            const ghosts = findGhostPlayers({
              roomStatus: room.status,
              gameStatus: room.game?.public?.status,
              players: room.players ?? {},
              room,
              now,
            });
            if (ghosts.length === 0) return;
            const wasShowingResult = isRoomShowingResult(room);
            for (const uid of ghosts) delete room.players?.[uid];
            room.membershipRevision = (room.membershipRevision ?? 0) + 1;
            returnFinishedRoomIfInsufficient(room, wasShowingResult, now);
            count = ghosts.length;
            return room;
          });
          checked++;
          if (result.committed) removed += count;
        } catch {
          failed++;
        }
      }));
    }
    // Failed rooms are retried on the next full pass; one failure cannot starve the tail.
    const cursorAdvanced = await advanceCleanupCursor(cursorRef, cursor, page.nextCursor);
    logger.info("Ghost player cleanup", {scanned: page.page.length, checked, removed, failed,
      cursorAdvanced, pageLimitReached: page.page.length === 500, durationMs: Date.now() - now});
  },
);

interface GhostRoom {
  roomInstanceId?: string;
  connections?: import("../room/session-contract.js").SessionRoom["connections"];
  membershipRevision?: number;
  status?: string;
  selectedGame?: string;
  players?: Record<string, Record<string, unknown>>;
  game?: {public?: {status?: string}};
}
