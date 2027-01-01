/* eslint-disable require-jsdoc, valid-jsdoc */
import {Firestore, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {
  notifyOpenedGames, openedGameIds,
} from "../notifications/release-notices.js";
import {requireOperationsAdmin} from "./announcements.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";

type Visibility = {enabled: boolean; storeVisible: boolean};
type GameChange = Visibility & {id: string; expected: Visibility};
type Request = {
  auth?: {uid?: string; token?: Record<string, unknown>};
  data?: unknown;
};

function visibility(value: unknown): Visibility {
  const fields = value as Partial<Visibility> | null;
  if (!fields || typeof fields.enabled !== "boolean" ||
      typeof fields.storeVisible !== "boolean") {
    throw new HttpsError("invalid-argument", "게임 표시 설정이 올바르지 않습니다.");
  }
  return {enabled: fields.enabled, storeVisible: fields.storeVisible};
}

export function parseGameVisibilityChanges(data: unknown): GameChange[] {
  const changes = (data as {changes?: unknown} | null)?.changes;
  if (!Array.isArray(changes) || changes.length < 1 || changes.length > 50) {
    throw new HttpsError("invalid-argument", "1~50개 게임을 선택해주세요.");
  }
  const ids = new Set<string>();
  return changes.map((item) => {
    if (!item || typeof item.id !== "string" ||
        !/^[a-z][a-z0-9_]{0,79}$/.test(item.id) || ids.has(item.id)) {
      throw new HttpsError("invalid-argument", "게임 ID가 올바르지 않습니다.");
    }
    ids.add(item.id);
    return {
      id: item.id, ...visibility(item), expected: visibility(item.expected),
    };
  });
}

/** All reads precede writes; stale or missing games abort the entire save. */
export async function saveOperationsGameVisibility(
  request: Request,
  db: Pick<Firestore, "collection" | "runTransaction">,
  projectId: string | undefined,
): Promise<{updated: number}> {
  requireUid(request.auth?.uid);
  requireOperationsAdmin(request);
  if (!["ban-pick-simulator", "project0000-ec01e"].includes(projectId ?? "")) {
    throw new HttpsError("failed-precondition", "허용되지 않은 프로젝트입니다.");
  }
  const changes = parseGameVisibilityChanges(request.data);
  await db.runTransaction(async (transaction) => {
    const refs = changes.map((change) => db.collection("games").doc(change.id));
    const snapshots = await transaction.getAll(...refs);
    snapshots.forEach((snapshot, index) => {
      if (!snapshot.exists) {
        throw new HttpsError("not-found", "게임이 삭제되었습니다. 다시 조회해주세요.");
      }
      const current = snapshot.data()!;
      const expected = changes[index].expected;
      // Match the app's legacy defaults without rewriting unrelated fields.
      if ((current.enabled ?? true) !== expected.enabled ||
          (current.storeVisible === true) !== expected.storeVisible) {
        throw new HttpsError("aborted", "다른 운영자가 변경했습니다. 다시 조회해주세요.");
      }
    });
    changes.forEach(({enabled, storeVisible}, index) => {
      transaction.update(refs[index], {enabled, storeVisible});
    });
  });
  return {updated: changes.length};
}

export const updateOperationsGameVisibility = onCall(
  {region: FUNCTIONS_REGION},
  async (request) => {
    const result = await saveOperationsGameVisibility(
      request, getFirestore(),
      process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT,
    );
    await notifyOpenedGames(
      openedGameIds(parseGameVisibilityChanges(request.data)),
    );
    return result;
  },
);
