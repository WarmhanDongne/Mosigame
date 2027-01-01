/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {onValueWritten} from "firebase-functions/v2/database";
import {
  applyGameResult, GameResult, parsePlayHistory, parsePlayStats,
} from "./play-record.js";
import {DATABASE_REGION} from "../common/regions.js";

/** 한 사람의 기록을 한 트랜잭션으로 더합니다. 다시 실행돼도 한 번만 셉니다. */
export async function recordPlayerResult(
  db: Pick<Firestore, "collection" | "runTransaction">, result: GameResult, uid: string,
): Promise<boolean> {
  const userRef = db.collection("users").doc(uid);
  const historyRef = db.collection("playHistory").doc(uid);
  return db.runTransaction(async (transaction) => {
    const [user, history] = await transaction.getAll(userRef, historyRef);
    // 탈퇴한 계정의 문서를 되살리지 않습니다.
    if (!user.exists) return false;
    const before = parsePlayStats(user.data()?.playStats);
    const next = applyGameResult(result, uid, before, parsePlayHistory(history.data()));
    if (!next) return false;
    transaction.update(userRef, {
      playStats: next.stats,
      lastPlay: {
        gameInstanceId: result.gameInstanceId, gameId: result.gameId,
        outcome: next.outcome, before, after: next.stats, finishedAt: result.finishedAt,
      },
    });
    transaction.set(historyRef, {...next.history, updatedAt: FieldValue.serverTimestamp()});
    return true;
  });
}

/**
 * 게임이 끝나면 참가자마다 플레이 기록을 남깁니다.
 *
 * 결과는 게임을 끝낸 트랜잭션이 `lastResult`에 함께 적습니다. 바로 다시 하기를
 * 눌러 게임 상태가 새 판으로 바뀌어도 이벤트에 담긴 값으로 빠짐없이 기록합니다.
 */
export const recordGameResult = onValueWritten({
  ref: "/rooms/{roomCode}/lastResult", region: DATABASE_REGION, retry: true,
}, async (event) => {
  const result = event.data.after.val() as GameResult | null;
  if (!result?.gameInstanceId || !result.players) return;
  await Promise.all(Object.keys(result.players).map((uid) =>
    recordPlayerResult(getFirestore(), result, uid)));
});
