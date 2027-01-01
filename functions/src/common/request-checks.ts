import {HttpsError} from "firebase-functions/v2/https";

import {isSafeRecordKey} from "./own-entry.js";

// =========================================================================
// 모든 callable이 함께 쓰는 입력 검사입니다. 로그인·방 코드·명령 ID 검사를
// 함수 파일에 다시 만들지 않습니다.
// =========================================================================

/** 방 코드에 쓰는 글자입니다. 헷갈리는 I·O·0·1은 뺐습니다. */
export const ROOM_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export const ROOM_CODE_LENGTH = 5;
const ROOM_CODE_PATTERN =
  new RegExp(`^[${ROOM_CODE_ALPHABET}]{${ROOM_CODE_LENGTH}}$`);

/** 명령 ID와 카드 ID처럼 앱이 만들어 보내는 짧은 식별자 형식입니다. */
export const CLIENT_ID_PATTERN = /^[A-Za-z0-9_-]{1,128}$/;

/** 로그인한 요청인지 검사합니다.
 * @param {string|undefined} uid 요청 인증 UID
 * @return {string} 인증된 UID
 */
export function requireUid(uid: string | undefined): string {
  if (!uid) throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
  return uid;
}

/** 로그인 정보 전체(토큰 등)가 필요한 요청에서 씁니다.
 * @param {T|undefined} auth 요청의 인증 정보
 * @return {T} 로그인한 인증 정보
 */
export function requireAuth<T extends {uid: string}>(
  auth: T | undefined,
): T {
  requireUid(auth?.uid);
  return auth as T;
}

/** 이미 표준화한 방 코드인지 봅니다. 글자를 고치지 않습니다.
 * @param {unknown} value 확인할 값
 * @return {boolean} 방 코드 형식이면 true
 */
export function isRoomCode(value: unknown): value is string {
  return typeof value === "string" && ROOM_CODE_PATTERN.test(value);
}

/** 사용자가 보낸 방 코드를 표준화하고 검사합니다.
 * @param {unknown} value 요청 방 코드
 * @param {string} message 형식이 틀렸을 때 보낼 문구
 * @return {string} 표준화한 방 코드
 */
export function parseRoomCode(
  value: unknown,
  message = "올바른 방 코드가 아닙니다.",
): string {
  const code = typeof value === "string" ? value.trim().toUpperCase() : "";
  if (!isRoomCode(code)) throw new HttpsError("invalid-argument", message);
  return code;
}

/** 재시도를 걸러 내는 명령 ID를 검사합니다.
 * @param {unknown} value 요청 명령 ID
 * @return {string} 앞뒤 공백을 뺀 명령 ID
 */
export function parseCommandId(value: unknown): string {
  const id = typeof value === "string" ? value.trim() : "";
  if (!CLIENT_ID_PATTERN.test(id) || !isSafeRecordKey(id)) {
    throw new HttpsError("invalid-argument", "올바른 commandId가 필요합니다.");
  }
  return id;
}
