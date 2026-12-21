import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getAuth} from "firebase-admin/auth";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {isValidNickname} from "./onboarding-types.js";

const REGION = "asia-northeast3";
const PROFILE_CHARACTER_IDS = new Set([
  "cat", "bear", "bee", "kindbear", "hedgehog", "elephant", "shark", "owl",
]);

/**
 * Returns the authenticated UID or rejects an anonymous request.
 * @param {{uid: string}|undefined} auth Callable authentication context.
 * @return {string} Authenticated UID.
 */
function requireUid(auth: {uid: string} | undefined): string {
  if (!auth) throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
  return auth.uid;
}

/**
 * Returns the normalized key used by the nickname index.
 * @param {string} value Nickname to normalize.
 * @return {string} Normalized nickname key.
 */
function nicknameKey(value: string): string {
  return value.trim().toLocaleLowerCase("ko-KR");
}

/** Saves the app profile and atomically claims the global nickname. */
export const updateUserProfile = onCall(
  {region: REGION, invoker: "public"},
  async (request) => {
    const uid = requireUid(request.auth);
    const nickname = typeof request.data?.nickname === "string" ?
      request.data.nickname.trim() : "";
    const nicknameChanged = request.data?.nicknameChanged !== false;
    const characterId = typeof request.data?.profileCharacterId === "string" ?
      request.data.profileCharacterId.trim() : "";
    if (nicknameChanged && !isValidNickname(nickname)) {
      throw new HttpsError(
        "invalid-argument", "닉네임은 2자 이상 12자 이하로 입력해주세요.",
      );
    }
    if (!PROFILE_CHARACTER_IDS.has(characterId)) {
      throw new HttpsError("invalid-argument", "프로필 이미지를 확인해주세요.");
    }

    const db = getFirestore();
    const userRef = db.collection("users").doc(uid);
    const newKey = nicknameKey(nickname);
    const newIndexRef = db.collection("nicknameIndex").doc(newKey);

    await db.runTransaction(async (transaction) => {
      const userSnapshot = await transaction.get(userRef);
      const current = userSnapshot.data() ?? {};
      const currentNickname = typeof current.nickname === "string" ?
        current.nickname.trim() : "";
      const currentKey = currentNickname ? nicknameKey(currentNickname) : null;
      const indexSnapshot = await transaction.get(newIndexRef);
      if (nicknameChanged && currentKey !== newKey) {
        const indexedUid = indexSnapshot.data()?.uid;
        if (typeof indexedUid === "string" && indexedUid !== uid) {
          throw new HttpsError("already-exists", "이미 사용 중인 닉네임입니다.");
        }
        // 구버전 문서에는 nicknameIndex가 없을 수 있으므로 정확한 기존
        // users 문서도 함께 확인해 최초 점유를 안전하게 만듭니다.
        const existing = await transaction.get(
          db.collection("users").where("nickname", "==", nickname).limit(2),
        );
        if (existing.docs.some((doc) => doc.id !== uid)) {
          throw new HttpsError("already-exists", "이미 사용 중인 닉네임입니다.");
        }
        const oldIndexRef = currentKey && currentKey !== newKey ?
          db.collection("nicknameIndex").doc(currentKey) : null;
        const oldIndex = oldIndexRef ?
          await transaction.get(oldIndexRef) : null;
        transaction.set(newIndexRef, {
          uid,
          nickname,
          updatedAt: FieldValue.serverTimestamp(),
        });
        if (oldIndexRef && oldIndex?.data()?.uid === uid) {
          transaction.delete(oldIndexRef);
        }
      }
      transaction.set(userRef, {
        uid,
        ...(nicknameChanged ? {nickname, nicknameKey: newKey} : {}),
        profileCharacterId: characterId,
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
    });

    if (nicknameChanged) {
      await getAuth().updateUser(uid, {displayName: nickname});
    }
    return {status: "saved", nickname, profileCharacterId: characterId};
  },
);
