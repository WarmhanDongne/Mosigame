import {DocumentData} from "firebase-admin/firestore";

// 누구나 처음부터 프로필로 고를 수 있는 캐릭터입니다.
export const BASIC_CHARACTER_IDS = new Set([
  "cat", "bear", "bee", "kindbear", "hedgehog", "elephant", "shark", "owl",
]);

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
 * 이 사용자가 지금 쓸 수 있는 캐릭터인지 확인합니다.
 * @param {DocumentData} user 저장된 사용자 문서
 * @param {string} characterId 고른 캐릭터
 * @return {boolean} 쓸 수 있으면 true
 */
export function canUseCharacter(
  user: DocumentData, characterId: string,
): boolean {
  return !COLLECTIBLE_CHARACTER_IDS.has(characterId) ||
    ownsCharacter(user, characterId);
}
