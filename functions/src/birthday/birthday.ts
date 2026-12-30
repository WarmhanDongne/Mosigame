/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {HttpsError} from "firebase-functions/v2/https";

// =========================================================================
// 생일과 생일 선물의 규칙입니다. 저장·호출은 `birthday-functions.ts`가 맡습니다.
//
//   users/{uid}.birthday       {month, day}          태어난 해는 받지 않습니다
//   users/{uid}.birthdayEdits  {count, changedAt}    바꾼 횟수와 마지막으로 바꾼 때
//   users/{uid}.birthdayGift   {gameId, giftedAt}    마지막으로 받은 선물
//   users/{uid}.giftedGames    {[gameId]: giftedAt}  '내 게임'에서 선물로 나누는 표시
// =========================================================================

export interface Birthday {
  month: number;
  day: number;
}
export interface BirthdayEdits {
  /** 처음 적은 것은 세지 않습니다. */
  count: number;
  changedAt: number;
}

const DAY_MS = 24 * 60 * 60 * 1000;
/** 생일은 1년에 한 번만 바꿀 수 있습니다. */
export const BIRTHDAY_EDIT_INTERVAL_MS = 365 * DAY_MS;
/** 선물은 1년에 하나입니다. 날짜를 당겨 적어 한 해에 두 번 받지 못하게 간격으로 막습니다. */
export const BIRTHDAY_GIFT_INTERVAL_MS = 330 * DAY_MS;
/** 생일은 한국 날짜로 봅니다. */
const KST_OFFSET_MS = 9 * 60 * 60 * 1000;
const MONTH_DAYS = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

export function parseBirthday(value: unknown): Birthday | null {
  if (value === null || value === undefined) return null;
  const {month, day} = value as {month?: unknown; day?: unknown};
  if (typeof month !== "number" || typeof day !== "number" ||
      !Number.isInteger(month) || !Number.isInteger(day) ||
      month < 1 || month > 12 || day < 1 || day > MONTH_DAYS[month - 1]) {
    throw new HttpsError("invalid-argument", "생일을 확인해주세요.");
  }
  return {month, day};
}

/** 저장된 값을 읽습니다. 모양이 맞지 않으면 없는 것으로 봅니다. */
export function storedBirthday(value: unknown): Birthday | null {
  try {
    return parseBirthday(value);
  } catch {
    return null;
  }
}

/** 오늘이 생일인지 봅니다. 2월 29일생은 평년에 2월 28일에 축하합니다. */
export function isBirthdayToday(value: unknown, now: number): boolean {
  const birthday = storedBirthday(value);
  if (!birthday) return false;
  const today = new Date(now + KST_OFFSET_MS);
  const year = today.getUTCFullYear();
  const leap = new Date(Date.UTC(year, 1, 29)).getUTCMonth() === 1;
  const day = birthday.month === 2 && birthday.day === 29 && !leap ? 28 : birthday.day;
  return today.getUTCMonth() + 1 === birthday.month && today.getUTCDate() === day;
}

export type BirthdayChange =
  | {kind: "same"}
  | {kind: "locked"; until: number}
  | {kind: "save"; birthday: Birthday | null; edits: BirthdayEdits | null};

/**
 * 새 생일을 받아도 되는지 정합니다.
 *
 * 처음 적을 때와 지울 때는 언제나 됩니다. 지웠다가 다시 적는 것도 바꾼 것으로 셉니다.
 */
export function decideBirthdayChange(
  user: {birthday?: unknown; birthdayEdits?: unknown}, next: Birthday | null, now: number,
): BirthdayChange {
  const current = storedBirthday(user.birthday);
  const edits = (user.birthdayEdits ?? null) as BirthdayEdits | null;
  if (current?.month === next?.month && current?.day === next?.day) return {kind: "same"};
  if (!next) return {kind: "save", birthday: null, edits: edits ?? {count: 0, changedAt: 0}};
  if (!current && !edits) return {kind: "save", birthday: next, edits: {count: 0, changedAt: 0}};
  const until = (edits?.changedAt ?? 0) + BIRTHDAY_EDIT_INTERVAL_MS;
  if ((edits?.count ?? 0) > 0 && now < until) return {kind: "locked", until};
  return {kind: "save", birthday: next, edits: {count: (edits?.count ?? 0) + 1, changedAt: now}};
}

export interface GiftCandidate {
  id: string;
  enabled?: unknown;
  storeVisible?: unknown;
  accessType?: unknown;
}

export type GiftDecision =
  | {status: "notToday" | "allOwned" | "guest"}
  | {status: "already"; gameId: string}
  | {status: "gift"; gameId: string};

/** 오늘 받을 선물을 정합니다. [pick]은 0 이상 n 미만의 정수를 돌려줍니다. */
export function decideBirthdayGift(input: {
  user: {birthday?: unknown; birthdayGift?: unknown; ownedGames?: unknown};
  games: GiftCandidate[];
  guest: boolean;
  now: number;
  pick: (n: number) => number;
}): GiftDecision {
  const {user, games, guest, now, pick} = input;
  if (!isBirthdayToday(user.birthday, now)) return {status: "notToday"};
  const last = user.birthdayGift as {gameId?: unknown; giftedAt?: unknown} | undefined;
  if (typeof last?.giftedAt === "number" && typeof last.gameId === "string" &&
      now - last.giftedAt < BIRTHDAY_GIFT_INTERVAL_MS) {
    return {status: "already", gameId: last.gameId};
  }
  // 계정을 새로 만들 때마다 받는 일을 막으려고 구매와 같이 로그인 계정에만 줍니다.
  if (guest) return {status: "guest"};
  const owned = new Set(Array.isArray(user.ownedGames) ? user.ownedGames : []);
  const candidates = games.filter((game) =>
    game.enabled === true && game.storeVisible === true && game.accessType === "paid" && !owned.has(game.id));
  if (candidates.length === 0) return {status: "allOwned"};
  return {status: "gift", gameId: candidates[pick(candidates.length)].id};
}
