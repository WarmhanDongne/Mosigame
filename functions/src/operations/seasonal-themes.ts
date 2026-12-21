/* eslint-disable require-jsdoc, valid-jsdoc */
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {requireOperationsAdmin} from "./announcements.js";

const IDS = ["christmas", "halloween", "new-year"] as const;
type Id = typeof IDS[number];
type Override = {year: number; startDate: string; endDate: string};
type Entry = {enabled: boolean; override: Override | null};
type Themes = Record<Id, Entry>;
const KST = 9 * 60 * 60 * 1000;
const DAY = 24 * 60 * 60 * 1000;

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
  return utc - KST;
}

function defaultWindow(id: Id, year: number): [number, number] {
  const [month, date] = id === "christmas" ? [12, 25] :
    id === "halloween" ? [10, 31] : [1, 1];
  const center = Date.UTC(year, month - 1, date) - KST;
  return [center - 3 * DAY, center + 4 * DAY];
}

function windowFor(id: Id, year: number, entry: Entry): [number, number] {
  const override = entry.override;
  return override?.year === year ?
    [day(override.startDate), day(override.endDate) + DAY] :
    defaultWindow(id, year);
}

export function parseSeasonalThemes(value: unknown): Themes {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", "세 테마의 설정을 입력해주세요.");
  }
  const source = value as Record<string, unknown>;
  if (Object.keys(source).some((key) => !IDS.includes(key as Id))) {
    throw new HttpsError("invalid-argument", "허용되지 않은 테마입니다.");
  }
  const themes = {} as Themes;
  for (const id of IDS) {
    const raw = source[id] as Record<string, unknown> | undefined;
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
      if (end < start || end - start > 30 * DAY) {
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
      const [start, end] = windowFor(id, year, themes[id]);
      windows.push({id, start, end});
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

export const updateSeasonalThemes = onCall({region: "asia-northeast3"},
  async (request) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "로그인이 필요합니다.");
    }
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
