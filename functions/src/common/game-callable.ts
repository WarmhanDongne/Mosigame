import {Reference} from "firebase-admin/database";
import {CallableRequest, HttpsError} from "firebase-functions/v2/https";
import {
  runGameCommandTransaction,
} from "../game-interruption/game-command-transaction.js";

/** 인증 UID를 검사합니다.
 * @param {string|undefined} uid 요청 인증 UID
 * @return {string} 인증된 UID
 */
export function requireGameUid(uid: string | undefined): string {
  if (!uid) throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
  return uid;
}

/** 방 코드를 표준화합니다.
 * @param {unknown} value 요청 방 코드
 * @param {string} message 게임별 기존 오류 문구
 * @return {string} 정규화한 방 코드
 */
export function parseGameRoomCode(
  value: unknown,
  message = "방 코드가 올바르지 않습니다.",
): string {
  const code = typeof value === "string" ? value.trim().toUpperCase() : "";
  if (!/^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{5}$/.test(code)) {
    throw new HttpsError("invalid-argument", message);
  }
  return code;
}

/** 게임별 규칙과 권한 검사는 action에 남겨 두고 응답 기록만 공유합니다.
 * @param {Reference} ref 방 참조
 * @param {CallableRequest} request callable 요청
 * @param {string} kind 명령 종류
 * @param {Function} action 게임별 상태 변경
 * @return {Promise<object>} 트랜잭션 결과와 재생 가능한 응답
 */
export async function runRoomGameMutation<Room>(
  ref: Reference,
  request: CallableRequest<unknown>,
  kind: string,
  action: (room: Room, now: number) => Record<string, unknown>,
) {
  let response: Record<string, unknown> | null = null;
  const result = await runGameCommandTransaction(
    ref, request, kind,
    (raw, now) => {
      if (!raw) throw new HttpsError("not-found", "방을 찾을 수 없습니다.");
      response = action(raw as Room, now);
      return raw;
    },
    () => response ?? {success: true},
  );
  return {
    ...result,
    response: result.operationResult ?? response ?? {success: true},
  };
}
