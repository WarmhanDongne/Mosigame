import {
  FieldValue,
  Transaction,
  getFirestore,
} from "firebase-admin/firestore";

// =========================================================================
// 닉네임 중복을 막는 `nicknameIndex` 문서의 키입니다.
//
//   nicknameKey      같은 닉네임인지 비교하는 값. `users.nicknameKey`에도 저장
//   nicknameIndexId  위 값을 Firestore 문서 ID로 쓸 수 있게 바꾼 값
//   claimNickname    중복을 확인하고 예약을 새 닉네임으로 옮기는 공통 절차
// =========================================================================

/**
 * Returns the normalized key used to compare nicknames.
 * @param {string} value Nickname to normalize.
 * @return {string} Normalized nickname key.
 */
export function nicknameKey(value: string): string {
  return value.trim().toLocaleLowerCase("ko-KR");
}

/**
 * Firestore 문서 ID에는 `/`를 쓸 수 없고 `.`·`..`·`__이름__`은 예약돼 있습니다.
 * 그런 닉네임만 바꿔 쓰므로 이미 저장된 다른 닉네임의 문서 ID는 그대로입니다.
 * 키는 늘 소문자라서 대문자가 든 `%2F`가 실제 닉네임과 겹치지 않습니다.
 * @param {string} key [nicknameKey]가 돌려준 값.
 * @return {string} `nicknameIndex` 문서 ID.
 */
export function nicknameIndexId(key: string): string {
  const id = key.replace(/\//g, "%2F");
  if (id === "." || id === ".." || /^__.*__$/.test(id)) {
    const code = id.charCodeAt(0).toString(16).toUpperCase();
    return `%${code}${id.slice(1)}`;
  }
  return id;
}

/**
 * 다른 사람이 쓰는 닉네임인지 확인하고, 예약을 옮기는 쓰기를 돌려줍니다.
 *
 * Firestore 트랜잭션은 읽기를 모두 마친 뒤 써야 하므로 확인과 쓰기를 나눕니다.
 * 길이 검사는 부르는 쪽에서 먼저 합니다.
 * @param {Transaction} transaction 프로필을 저장하는 트랜잭션
 * @param {{uid: string, nickname: string, currentNickname: unknown}} input
 * 사용자, 앞뒤 공백을 뺀 새 닉네임, 지금 저장된 닉네임
 * @return {Promise<(function(): void)|null>} 예약을 옮기는 함수. 이미 다른 사람이
 * 쓰고 있으면 null
 */
export async function claimNickname(
  transaction: Transaction,
  input: {uid: string; nickname: string; currentNickname: unknown},
): Promise<(() => void) | null> {
  const {uid, nickname} = input;
  const db = getFirestore();
  const indexRef = (key: string) =>
    db.collection("nicknameIndex").doc(nicknameIndexId(key));
  const newKey = nicknameKey(nickname);
  const currentKey = typeof input.currentNickname === "string" ?
    nicknameKey(input.currentNickname) : "";
  if (currentKey === newKey) return () => undefined;

  const newIndexRef = indexRef(newKey);
  const indexedUid = (await transaction.get(newIndexRef)).data()?.uid;
  if (typeof indexedUid === "string" && indexedUid !== uid) return null;
  // 구버전 문서에는 nicknameIndex가 없을 수 있으므로 정확한 기존
  // users 문서도 함께 확인해 최초 점유를 안전하게 만듭니다.
  const existing = await transaction.get(
    db.collection("users").where("nickname", "==", nickname).limit(2),
  );
  if (existing.docs.some((doc) => doc.id !== uid)) return null;
  const oldIndexRef = currentKey ? indexRef(currentKey) : null;
  const oldIndex = oldIndexRef ? await transaction.get(oldIndexRef) : null;

  return () => {
    transaction.set(newIndexRef, {
      uid,
      nickname,
      updatedAt: FieldValue.serverTimestamp(),
    });
    if (oldIndexRef && oldIndex?.data()?.uid === uid) {
      transaction.delete(oldIndexRef);
    }
  };
}
