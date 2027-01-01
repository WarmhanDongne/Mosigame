/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getMessaging, Message} from "firebase-admin/messaging";
import {logger} from "firebase-functions";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {catalogDocumentId, getGameCatalog, runtimeGameId} from "../room/game-catalog.js";
import {devicesForUids, removeInvalidPushToken} from "./push-devices.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";

// 출시 알림 신청은 `gameReleaseNotices/{gameId}__{uid}` 한 문서입니다. 서버만 읽고
// 쓰며, 알림을 보낸 신청은 지웁니다.
const collection = () => getFirestore().collection("gameReleaseNotices");
const PAGE = 200;

const noticeId = (gameId: string, uid: string) => `${gameId}__${uid}`;

export function releaseNoticeText(game: Record<string, unknown>, locale: string): {title: string; body: string} {
  const names = (game.localizedNames ?? {}) as Record<string, unknown>;
  const key = {english: "en", simplifiedChinese: "zh-Hans", traditionalChinese: "zh-Hant"}[locale] ?? "ko";
  const name = [names[key], game.name].find((value) => typeof value === "string" && value.length > 0) ?? "";
  switch (key) {
  case "en": return {title: "A new game is here", body: `${name || "The game"} is ready to play.`};
  case "zh-Hans": return {title: "新游戏上线", body: `${name || "新游戏"}现在可以玩了。`};
  case "zh-Hant": return {title: "新遊戲上線", body: `${name || "新遊戲"}現在可以玩了。`};
  default: return {title: "새 게임이 나왔어요", body: `${name || "기다리던 게임"}, 지금 할 수 있어요.`};
  }
}

/** 운영 설정에서 '할 수 없음 → 할 수 있음'으로 바뀐 게임만 고릅니다. */
export function openedGameIds(changes: {id: string; enabled: boolean; expected: {enabled: boolean}}[]): string[] {
  return changes.filter((change) => change.enabled && !change.expected.enabled).map((change) => change.id);
}

/** 공개 준비 중인 게임의 출시 알림을 신청하거나 거둡니다. */
export const setGameReleaseNotice = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const rawId = request.data?.gameId;
  if (typeof rawId !== "string" || !/^[a-z0-9_-]{1,64}$/.test(rawId) || typeof request.data?.enabled !== "boolean") {
    throw new HttpsError("invalid-argument", "게임을 확인해주세요.");
  }
  const gameId = runtimeGameId(rawId);
  const ref = collection().doc(noticeId(gameId, uid));
  if (!request.data.enabled) {
    await ref.delete();
    return {success: true, enabled: false};
  }
  const game = (await getGameCatalog(gameId)).data();
  if (!game || game.storeVisible !== true || game.enabled === true) {
    throw new HttpsError("failed-precondition", "출시 알림을 신청할 수 없는 게임입니다.");
  }
  await ref.set({gameId, uid, createdAt: FieldValue.serverTimestamp()});
  return {success: true, enabled: true};
});

/** 게임이 열리면 신청한 사람에게 한 번 알립니다. */
export async function sendReleaseNotices(rawId: string): Promise<number> {
  const gameId = runtimeGameId(rawId);
  const game = (await getFirestore().collection("games").doc(catalogDocumentId(gameId)).get()).data() ?? {};
  let sent = 0;
  for (;;) {
    const page = await collection().where("gameId", "==", gameId).limit(PAGE).get();
    if (page.empty) return sent;
    // 먼저 지웁니다. 도중에 실패해도 같은 알림이 두 번 가지 않습니다.
    const batch = getFirestore().batch();
    page.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    const devices = await devicesForUids(page.docs.map((doc) => String(doc.data().uid)));
    for (let offset = 0; offset < devices.length; offset += 500) {
      const targets = devices.slice(offset, offset + 500);
      const result = await getMessaging().sendEach(targets.map((device): Message => ({
        token: device.token,
        notification: releaseNoticeText(game, device.locale),
        apns: {payload: {aps: {sound: "default"}}},
        data: {kind: "gameReleased", gameId},
      })));
      sent += result.successCount;
      await Promise.all(result.responses.map(async (response, index) => {
        const code = response.error?.code;
        if (code === "messaging/registration-token-not-registered" || code === "messaging/invalid-registration-token") {
          await removeInvalidPushToken(targets[index].token);
        }
      }));
    }
  }
}

/** 알림 실패가 이미 저장된 운영 설정을 실패로 만들지 않게 합니다. */
export async function notifyOpenedGames(gameIds: string[]): Promise<void> {
  for (const gameId of gameIds) {
    try {
      logger.info("release_notices_sent", {gameId, sent: await sendReleaseNotices(gameId)});
    } catch (error) {
      logger.error("release_notices_failed", {gameId, errorType: error instanceof Error ? error.name : typeof error});
    }
  }
}
