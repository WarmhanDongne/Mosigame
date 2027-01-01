import {getAuth} from "firebase-admin/auth";
import {getDatabase} from "firebase-admin/database";
import {Firestore, getFirestore} from "firebase-admin/firestore";
import {getStorage} from "firebase-admin/storage";
import {logger} from "firebase-functions";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {closeAccountHostedRoom} from "./account-room-cleanup.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";


export type AccountDeletionResult = {
  /** 함께 닫은 대기방 코드. 진행 중인 방이 없으면 null입니다. */
  roomCode: string | null;
  /** 프로필 사진 삭제까지 마쳤는지 여부입니다. */
  profileFilesDeleted: boolean;
};

/**
 * 회원탈퇴에 필요한 저장소 작업입니다. 테스트에서 대역으로 바꿔 끼웁니다.
 */
export type AccountDeletionPorts = {
  closeHostedRoom(uid: string, now: number): Promise<string | null>;
  /** 앱이 쓰는 튜토리얼 완료 기록입니다. 예전 앱의 기록까지 지웁니다. */
  deleteTutorialProgress(uid: string): Promise<void>;
  deleteUserDocuments(uid: string): Promise<void>;
  deleteProfileFiles(uid: string): Promise<void>;
  deleteAuthUser(uid: string): Promise<void>;
};

/**
 * 탈퇴 순서를 고정합니다.
 *
 * 인증 계정은 항상 마지막에 지웁니다. 앞 단계가 실패하면 계정이 그대로 남아
 * 사용자가 다시 시도할 수 있고, 주인 없는 데이터도 생기지 않습니다.
 * 프로필 파일 삭제만 실패해도 탈퇴는 계속합니다. 남은 이미지는 접근 경로가
 * 없는 고아 파일이라 계정을 살려두는 쪽이 더 나쁩니다.
 * @param {string} uid 탈퇴하는 사용자 uid
 * @param {number} now 방 정리 시각 기준이 되는 현재 시각(ms)
 * @param {AccountDeletionPorts} ports 저장소 작업 모음
 * @return {Promise<AccountDeletionResult>} 닫은 방 코드와 파일 삭제 결과
 */
export async function deleteAccountResources(
  uid: string,
  now: number,
  ports: AccountDeletionPorts,
): Promise<AccountDeletionResult> {
  const roomCode = await ports.closeHostedRoom(uid, now);
  await ports.deleteTutorialProgress(uid);
  await ports.deleteUserDocuments(uid);

  let profileFilesDeleted = true;
  try {
    await ports.deleteProfileFiles(uid);
  } catch (error) {
    profileFilesDeleted = false;
    logger.warn("Profile file deletion failed during account deletion", {
      uid,
      error,
    });
  }

  await ports.deleteAuthUser(uid);
  return {roomCode, profileFilesDeleted};
}

/**
 * 탈퇴하는 사용자의 Firestore 문서를 지웁니다.
 *
 * 닉네임 예약(`nicknameIndex`)은 문서 ID가 닉네임이라 uid로 찾습니다. 남겨 두면
 * 그 닉네임을 아무도 다시 쓸 수 없으므로 프로필과 한 번에 지웁니다.
 * @param {Firestore} db Firestore 인스턴스
 * @param {string} uid 탈퇴하는 사용자 uid
 */
export async function deleteUserDocuments(
  db: Pick<Firestore, "collection" | "batch">, uid: string,
): Promise<void> {
  const ownedBy = (name: string) =>
    db.collection(name).where("uid", "==", uid).get();
  const pushDevices = await ownedBy("pushDevices");
  await Promise.all(pushDevices.docs.map((device) => device.ref.delete()));
  const notices = await ownedBy("gameReleaseNotices");
  await Promise.all(notices.docs.map((notice) => notice.ref.delete()));
  const nicknames = await ownedBy("nicknameIndex");
  const batch = db.batch();
  nicknames.docs.forEach((nickname) => batch.delete(nickname.ref));
  batch.delete(db.collection("playHistory").doc(uid));
  batch.delete(db.collection("users").doc(uid));
  batch.delete(db.collection("userOnboarding").doc(uid));
  await batch.commit();
}

/**
 * 실제 Firebase 자원을 사용하는 기본 구현입니다.
 * @return {AccountDeletionPorts} admin SDK로 동작하는 저장소 작업 모음
 */
function adminPorts(): AccountDeletionPorts {
  return {
    closeHostedRoom: closeAccountHostedRoom,

    async deleteTutorialProgress(uid) {
      const db = getFirestore();
      await Promise.all([
        db.recursiveDelete(db.collection("tutorialProgress").doc(uid)),
        getDatabase().ref(`tutorialProgress/${uid}`).remove(),
      ]);
    },

    deleteUserDocuments: (uid) => deleteUserDocuments(getFirestore(), uid),

    async deleteProfileFiles(uid) {
      await getStorage().bucket().deleteFiles({prefix: `users/${uid}/`});
    },

    async deleteAuthUser(uid) {
      await getAuth().deleteUser(uid);
    },
  };
}

/** 로그인한 사용자가 자신의 계정과 데이터를 지웁니다. */
export const deleteAccount = onCall({
  region: FUNCTIONS_REGION,
}, async (request) => {
  const uid = requireUid(request.auth?.uid);

  try {
    const result = await deleteAccountResources(uid, Date.now(), adminPorts());
    logger.info("Account deleted", {uid, ...result});
    return {success: true, ...result};
  } catch (error) {
    logger.error("Account deletion failed", {uid, error});
    throw new HttpsError("internal", "회원탈퇴에 실패했습니다.");
  }
});
