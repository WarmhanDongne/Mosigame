/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {randomInt} from "node:crypto";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {runtimeGameId} from "../room/game-catalog.js";
import {decideBirthdayChange, decideBirthdayGift, parseBirthday} from "./birthday.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";


/** 생일을 적거나 바꾸거나 지웁니다. */
export const saveUserBirthday = onCall({region: FUNCTIONS_REGION, invoker: "public"}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const next = parseBirthday(request.data?.birthday);
  const db = getFirestore();
  const ref = db.collection("users").doc(uid);
  await db.runTransaction(async (transaction) => {
    const user = (await transaction.get(ref)).data() ?? {};
    const change = decideBirthdayChange(user, next, Date.now());
    if (change.kind === "same") return;
    if (change.kind === "locked") {
      throw new HttpsError("failed-precondition", "생일은 1년에 한 번만 바꿀 수 있습니다.", {
        reason: "birthdayLocked", until: change.until,
      });
    }
    transaction.set(ref, {
      uid,
      birthday: change.birthday ?? FieldValue.delete(),
      birthdayEdits: change.edits,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
  });
  return {success: true, birthday: next};
});

/**
 * 생일이면 아직 없는 유료 게임 하나를 선물합니다.
 *
 * 답을 받지 못한 앱이 다시 불러도 같은 선물을 돌려줍니다(`already`).
 */
export const claimBirthdayGift = onCall({region: FUNCTIONS_REGION, invoker: "public"}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const guest = request.auth?.token.firebase?.sign_in_provider === "anonymous";
  const db = getFirestore();
  const ref = db.collection("users").doc(uid);
  const games = (await db.collection("games").where("accessType", "==", "paid").get()).docs
    .map((doc) => ({...doc.data(), id: runtimeGameId(doc.id)}));
  const pick = randomInt(0, 1 << 30);
  const decision = await db.runTransaction(async (transaction) => {
    const user = (await transaction.get(ref)).data() ?? {};
    const now = Date.now();
    const result = decideBirthdayGift({user, games, guest, now, pick: (n) => pick % n});
    if (result.status === "gift") {
      transaction.set(ref, {
        uid,
        ownedGames: FieldValue.arrayUnion(result.gameId),
        birthdayGift: {gameId: result.gameId, giftedAt: now},
        giftedGames: {[result.gameId]: now},
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    }
    return result;
  });
  return {success: true, ...decision};
});
