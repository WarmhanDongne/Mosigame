/* eslint-disable require-jsdoc, valid-jsdoc */
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {requireOperationsAdmin} from "./announcements.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {DAY_MS, KST_OFFSET_MS} from "../common/time.js";
import {requireUid} from "../common/request-checks.js";

const IDS = [
  "christmas", "halloween", "new-year", "seollal", "chuseok", "spring",
] as const;
/** 먼저 배포된 운영 화면은 세 행사만 보냅니다. 없으면 꺼진 것으로 봅니다. */
const OPTIONAL: readonly string[] = ["seollal", "chuseok", "spring"];
type Id = typeof IDS[number];
type Override = {year: number; startDate: string; endDate: string};
type Entry = {enabled: boolean; override: Override | null};
type Themes = Record<Id, Entry>;

function day(value: unknown): number {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    throw new HttpsError("invalid-argument", "날짜는 YYYY-MM-DD 형식이어야 합니다.");
  }
  const [year, month, date] = value.split("-").map(Number);
  const utc = Date.UTC(year, month - 1, date);
  const parsed = new Date(utc);
  if (parsed.getUTCFullYear() !== year || parsed.getUTCMonth() + 1 !== month ||
      parsed.getUTCDate() !== date) {
    throw new HttpsError("invalid-argument", "존재하지 않는 날짜입니다.");
  }
  return utc - KST_OFFSET_MS;
}

/**
 * 음력 명절의 양력 날짜(한국)입니다. 앱의 `seasonal_theme_schedule.dart`와 같은
 * 표이며, 표에 없는 해에는 저절로 켜지지 않습니다.
 */
const LUNAR: Record<string, Record<number, [number, number]>> = {
  seollal: {
    2026: [2, 17], 2027: [2, 7], 2028: [1, 27], 2029: [2, 13], 2030: [2, 3],
    2031: [1, 23], 2032: [2, 11], 2033: [1, 31], 2034: [2, 19], 2035: [2, 8],
  },
  chuseok: {
    2026: [9, 25], 2027: [9, 15], 2028: [10, 3], 2029: [9, 22], 2030: [9, 12],
    2031: [10, 1], 2032: [9, 19], 2033: [9, 8], 2034: [9, 27], 2035: [9, 16],
  },
};
const FIXED: Record<string, [number, number]> = {
  "christmas": [12, 25], "halloween": [10, 31], "new-year": [1, 1],
  "spring": [4, 5],
};

function defaultWindow(id: Id, year: number): [number, number] | null {
  const date = FIXED[id] ?? LUNAR[id]?.[year];
  if (!date) return null;
  const center = Date.UTC(year, date[0] - 1, date[1]) - KST_OFFSET_MS;
  return [center - 3 * DAY_MS, center + 4 * DAY_MS];
}

function windowFor(
  id: Id, year: number, entry: Entry,
): [number, number] | null {
  const override = entry.override;
  return override?.year === year ?
    [day(override.startDate), day(override.endDate) + DAY_MS] :
    defaultWindow(id, year);
}

export function parseSeasonalThemes(value: unknown): Themes {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", "테마 설정을 입력해주세요.");
  }
  const source = value as Record<string, unknown>;
  if (Object.keys(source).some((key) => !IDS.includes(key as Id))) {
    throw new HttpsError("invalid-argument", "허용되지 않은 테마입니다.");
  }
  const themes = {} as Themes;
  for (const id of IDS) {
    const fallback = OPTIONAL.includes(id) ? {enabled: false} : undefined;
    const raw = (source[id] ?? fallback) as Record<string, unknown> | undefined;
    if (!raw || typeof raw.enabled !== "boolean") {
      throw new HttpsError("invalid-argument", `${id} ON/OFF를 선택해주세요.`);
    }
    let override: Override | null = null;
    if (raw.override != null) {
      const fields = raw.override as Record<string, unknown>;
      if (!Number.isInteger(fields.year) || (fields.year as number) < 2000 ||
          (fields.year as number) > 2100) {
        throw new HttpsError("invalid-argument", "수정 연도가 올바르지 않습니다.");
      }
      const start = day(fields.startDate);
      const end = day(fields.endDate);
      if (end < start || end - start > 30 * DAY_MS) {
        throw new HttpsError("invalid-argument", "기간은 1~31일로 설정해주세요.");
      }
      override = {year: fields.year as number,
        startDate: fields.startDate as string,
        endDate: fields.endDate as string};
    }
    themes[id] = {enabled: raw.enabled, override};
  }
  // 연도 경계를 넘는 새해와 수동 수정까지 포함해 겹침을 차단합니다.
  const windows = [] as {id: Id; start: number; end: number}[];
  for (let year = 1999; year <= 2102; year++) {
    for (const id of IDS) {
      if (!themes[id].enabled) continue;
      const window = windowFor(id, year, themes[id]);
      if (window) windows.push({id, start: window[0], end: window[1]});
    }
  }
  windows.sort((a, b) => a.start - b.start);
  for (let i = 1; i < windows.length; i++) {
    if (windows[i].start < windows[i - 1].end) {
      throw new HttpsError("invalid-argument", "테마 기간이 서로 겹칩니다.");
    }
  }
  return themes;
}

export const updateSeasonalThemes = onCall({region: FUNCTIONS_REGION},
  async (request) => {
    requireUid(request.auth?.uid);
    requireOperationsAdmin(request);
    const project = process.env.GCLOUD_PROJECT ??
      process.env.GOOGLE_CLOUD_PROJECT;
    if (project !== "ban-pick-simulator" && project !== "project0000-ec01e") {
      throw new HttpsError("failed-precondition", "허용되지 않은 프로젝트입니다.");
    }
    const input = request.data as {
      themes?: unknown; expectedRevision?: unknown
    };
    const themes = parseSeasonalThemes(input?.themes);
    if (!Number.isSafeInteger(input?.expectedRevision) ||
        (input.expectedRevision as number) < 0) {
      throw new HttpsError("invalid-argument", "설정 버전이 올바르지 않습니다.");
    }
    const ref = getFirestore().collection("appConfig").doc("seasonalThemes");
    const revision = await getFirestore().runTransaction(async (tx) => {
      const current = await tx.get(ref);
      const previous = current.data()?.revision ?? 0;
      if (previous !== input.expectedRevision) {
        throw new HttpsError("aborted", "다른 운영자가 변경했습니다. 다시 조회해주세요.");
      }
      tx.set(ref, {themes, revision: previous + 1,
        updatedAt: FieldValue.serverTimestamp(), updatedBy: request.auth!.uid});
      return previous + 1;
    });
    return {revision};
  });
