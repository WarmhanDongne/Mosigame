/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {parsePlayStats, PlayStats} from "./play-record.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";

type Challenge = {characterId: string; goal: number; progress: (stats: PlayStats) => number};

/** 승률 도전과제는 이만큼 플레이한 뒤부터 셉니다. */
const WIN_RATE_MINIMUM_PLAYS = 20;

/**
 * 앱의 `LobbyChallenge`(lobby_progress.dart)와 이름·캐릭터·목표가 같아야 합니다.
 * 한쪽을 바꾸면 다른 쪽도 같은 커밋에서 바꿉니다.
 */
export const CHALLENGES: Readonly<Record<string, Challenge>> = {
  firstWin: {characterId: "icepop", goal: 1, progress: (stats) => stats.wins},
  regular: {characterId: "pudding", goal: 10, progress: (stats) => stats.plays},
  onFire: {characterId: "tteokbokki", goal: 3, progress: (stats) => stats.bestStreak},
  friends: {characterId: "donut", goal: 30, progress: (stats) => stats.friends},
  allRounder: {characterId: "macaron", goal: 6, progress: (stats) => stats.gamesWon},
  quietMaster: {characterId: "onigiri", goal: 60, progress: (stats) => stats.plays < WIN_RATE_MINIMUM_PLAYS ? 0 :
    Math.round(stats.wins / stats.plays * 100)},
  century: {characterId: "bubbletea", goal: 100, progress: (stats) => stats.plays},
  legend: {characterId: "dubaicookie", goal: 50, progress: (stats) => stats.wins},
};

/** 서버 기록으로 목표를 다시 확인한 뒤 캐릭터를 풉니다. 이미 풀었으면 그대로 성공입니다. */
export async function claimChallenge(
  db: Pick<Firestore, "collection" | "runTransaction">, uid: string, rawChallenge: unknown,
): Promise<{success: true; characterId: string}> {
  const challenge = typeof rawChallenge === "string" && Object.keys(CHALLENGES).includes(rawChallenge) ?
    CHALLENGES[rawChallenge] : null;
  if (!challenge) throw new HttpsError("invalid-argument", "도전과제를 확인해주세요.");
  const {characterId} = challenge;
  await db.runTransaction(async (transaction) => {
    const ref = db.collection("users").doc(uid);
    const user = await transaction.get(ref);
    if (!user.exists) throw new HttpsError("not-found", "사용자 정보를 찾을 수 없습니다.");
    const unlocked = user.data()?.unlockedCharacters;
    if (Array.isArray(unlocked) && unlocked.includes(characterId)) return;
    if (challenge.progress(parsePlayStats(user.data()?.playStats)) < challenge.goal) {
      throw new HttpsError("failed-precondition", "아직 목표를 이루지 못했습니다.");
    }
    transaction.update(ref, {unlockedCharacters: FieldValue.arrayUnion(characterId)});
  });
  return {success: true, characterId};
}

export const claimChallengeCharacter = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  return claimChallenge(getFirestore(), uid, request.data?.challenge);
});
