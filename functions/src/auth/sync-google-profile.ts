import {HttpsError, onCall} from "firebase-functions/v2/https";

import {
  SocialProfileData,
  syncSocialProfile,
} from "./sync-social-profile.js";

const REGION = "asia-northeast3";

/**
 * Google 로그인 사용자의 닉네임과 프로필 사진을 Firestore에 병합합니다.
 * 실제 저장은 syncSocialProfile이 담당합니다.
 */
export const syncGoogleUserProfile = onCall<SocialProfileData>(
  {region: REGION},
  async (request) => {
    const auth = request.auth;
    if (!auth) {
      throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
    }

    const result = await syncSocialProfile({
      uid: auth.uid,
      provider: "google",
      token: auth.token,
      data: request.data,
    });

    return {success: true, ...result};
  },
);
