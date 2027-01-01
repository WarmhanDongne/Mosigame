/* eslint-disable require-jsdoc, valid-jsdoc */
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {requireUid} from "../common/request-checks.js";

const COLLECTION = "platformAnnouncements";
const KINDS = new Set(["notice", "maintenance"]);
const LOCALES = ["ko", "en", "zh-Hans", "zh-Hant"] as const;

type AnnouncementKind = "notice" | "maintenance";
export type LocalizedCopy = Record<(typeof LOCALES)[number], {
  title: string;
  body: string;
}>;

type UpsertPlatformAnnouncementData = {
  kind?: unknown;
  active?: unknown;
  localized?: unknown;
  maintenancePeriod?: unknown;
  showStoreButton?: unknown;
};

/** Rejects callers without the explicitly granted operations claim. */
export function requireOperationsAdmin(
  request: {auth?: {token?: Record<string, unknown>}},
): void {
  if (request.auth?.token?.operationsAdmin !== true) {
    throw new HttpsError("permission-denied", "운영자 권한이 필요합니다.");
  }
}

/** Validates a non-empty bounded text field sent by the operations console. */
function parseText(value: unknown, label: string, maxLength: number): string {
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", `${label}을 입력해주세요.`);
  }
  const text = value.trim();
  if (!text || text.length > maxLength) {
    throw new HttpsError(
      "invalid-argument",
      `${label}은 1~${maxLength}자로 입력해주세요.`,
    );
  }
  return text;
}

/** Validates the complete four-language copy bundle. */
export function parseLocalizedCopy(value: unknown): LocalizedCopy {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", "언어별 공지 내용을 입력해주세요.");
  }
  const source = value as Record<string, unknown>;
  return Object.fromEntries(LOCALES.map((locale) => {
    const copy = source[locale];
    if (!copy || typeof copy !== "object" || Array.isArray(copy)) {
      throw new HttpsError("invalid-argument", `${locale} 공지 내용을 입력해주세요.`);
    }
    const fields = copy as Record<string, unknown>;
    return [locale, {
      title: parseText(fields.title, `${locale} 제목`, 80),
      body: parseText(fields.body, `${locale} 본문`, 500),
    }];
  })) as LocalizedCopy;
}

/** Parses one of the two supported announcement document IDs. */
function parseKind(value: unknown): AnnouncementKind {
  if (typeof value !== "string" || !KINDS.has(value)) {
    throw new HttpsError("invalid-argument", "올바른 공지 종류가 아닙니다.");
  }
  return value as AnnouncementKind;
}

/** Parses and validates an update before it reaches a Firestore document. */
export function parsePlatformAnnouncementUpdate(
  data: UpsertPlatformAnnouncementData | undefined,
): {
  kind: AnnouncementKind;
  active: boolean;
  localized: LocalizedCopy;
  maintenancePeriod: string | null;
  showStoreButton: boolean;
} {
  const kind = parseKind(data?.kind);
  if (typeof data?.active !== "boolean") {
    throw new HttpsError("invalid-argument", "공지 표시 여부를 선택해주세요.");
  }
  const localized = parseLocalizedCopy(data?.localized);
  const maintenancePeriod = kind === "maintenance" &&
      data.maintenancePeriod !== undefined ?
    parseText(data.maintenancePeriod, "점검 시간", 120) : null;
  if (kind === "maintenance" && data.active && !maintenancePeriod) {
    throw new HttpsError("invalid-argument", "점검 시간을 입력해주세요.");
  }
  let showStoreButton = false;
  if (kind === "notice") {
    if (data.showStoreButton === undefined) {
      // 구버전 운영 콘솔은 이 필드를 보내지 않습니다. 기존 앱 동작을 보존합니다.
      showStoreButton = true;
    } else if (typeof data.showStoreButton === "boolean") {
      showStoreButton = data.showStoreButton;
    } else {
      throw new HttpsError(
        "invalid-argument",
        "상점으로 버튼 표시 여부를 선택해주세요.",
      );
    }
  }
  return {
    kind,
    active: data.active,
    localized,
    maintenancePeriod,
    showStoreButton,
  };
}

/** Updates one of the two user-visible platform announcements. */
export const updatePlatformAnnouncement = onCall<
  UpsertPlatformAnnouncementData
>(
  {region: FUNCTIONS_REGION},
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    requireOperationsAdmin(request);
    const {kind, active, localized, maintenancePeriod, showStoreButton} =
      parsePlatformAnnouncementUpdate(request.data);
    await getFirestore().collection(COLLECTION).doc(kind).set({
      kind,
      active,
      localized,
      maintenancePeriod,
      showStoreButton,
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: uid,
    }, {merge: true});
    return {kind, active, showStoreButton};
  },
);

/** New room creation and entry are unavailable while maintenance is active. */
export async function assertPlatformMaintenanceInactive(): Promise<void> {
  const snapshot = await getFirestore().collection(COLLECTION)
    .doc("maintenance").get();
  if (snapshot.data()?.active === true) {
    throw new HttpsError("unavailable", "현재 서버 점검 중입니다. 잠시 후 다시 시도해주세요.");
  }
}
