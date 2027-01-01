import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getAuth} from "firebase-admin/auth";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {
  BASIC_CHARACTER_IDS,
  COLLECTIBLE_CHARACTER_IDS,
  ownsCharacter,
} from "../common/collectible-characters.js";
import {claimNickname, nicknameKey} from "./nickname-index.js";
import {isValidNickname} from "./onboarding-types.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";

/** Saves the app profile and atomically claims the global nickname. */
export const updateUserProfile = onCall(
  {region: FUNCTIONS_REGION, invoker: "public"},
  async (request) => {
    const uid = requireUid(request.auth?.uid);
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
    const collectible = COLLECTIBLE_CHARACTER_IDS.has(characterId);
    if (!collectible && !BASIC_CHARACTER_IDS.has(characterId)) {
      throw new HttpsError("invalid-argument", "프로필 이미지를 확인해주세요.");
    }

    const db = getFirestore();
    const userRef = db.collection("users").doc(uid);

    await db.runTransaction(async (transaction) => {
      const userSnapshot = await transaction.get(userRef);
      const current = userSnapshot.data() ?? {};
      if (collectible && !ownsCharacter(current, characterId)) {
        throw new HttpsError(
          "permission-denied", "아직 얻지 않은 캐릭터입니다.",
        );
      }
      // 캐릭터만 바꿀 때는 닉네임 예약을 읽지 않습니다.
      if (nicknameChanged) {
        const reserve = await claimNickname(transaction, {
          uid, nickname, currentNickname: current.nickname,
        });
        if (!reserve) {
          throw new HttpsError("already-exists", "이미 사용 중인 닉네임입니다.");
        }
        reserve();
      }
      transaction.set(userRef, {
        uid,
        ...(nicknameChanged ?
          {nickname, nicknameKey: nicknameKey(nickname)} : {}),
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
