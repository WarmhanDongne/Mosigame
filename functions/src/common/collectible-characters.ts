import {DocumentData, getFirestore} from "firebase-admin/firestore";

// 도전과제로 풀거나 상점에서 산 사람만 쓸 수 있는 캐릭터입니다. 보유 목록은
// `users/{uid}`의 `unlockedCharacters`·`ownedCharacters`이며 서버만 씁니다.
export const COLLECTIBLE_CHARACTER_IDS = new Set([
  "dubaicookie", "bubbletea", "tteokbokki", "pudding", "donut", "onigiri",
  "icepop", "macaron", "eiffel", "pyramid", "pisa", "moai", "bigben",
  "liberty", "windmill", "cheomseongdae",
]);

/**
 * Checks whether the user document already grants a collectible character.
 * @param {DocumentData} user Stored user document.
 * @param {string} characterId Requested character.
 * @return {boolean} True when the character was unlocked or purchased.
 */
export function ownsCharacter(
  user: DocumentData, characterId: string,
): boolean {
  return [user.unlockedCharacters, user.ownedCharacters].some((ids) =>
    Array.isArray(ids) && ids.includes(characterId));
}

/**
 * 이 사용자가 지금 쓸 수 있는 캐릭터인지 확인합니다. 누구나 쓰는 캐릭터는
 * Firestore를 읽지 않습니다.
 * @param {string} uid 확인할 사용자
 * @param {string} characterId 고른 캐릭터
 * @return {Promise<boolean>} 쓸 수 있으면 true
 */
export async function canUseCharacter(
  uid: string, characterId: string,
): Promise<boolean> {
  if (!COLLECTIBLE_CHARACTER_IDS.has(characterId)) return true;
  const user = await getFirestore().collection("users").doc(uid).get();
  return ownsCharacter(user.data() ?? {}, characterId);
}
