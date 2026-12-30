import assert from "node:assert/strict";
import test from "node:test";
import {
  BIRTHDAY_EDIT_INTERVAL_MS, BIRTHDAY_GIFT_INTERVAL_MS,
  decideBirthdayChange, decideBirthdayGift, isBirthdayToday, parseBirthday,
} from "../lib/birthday/birthday.js";

const kst = (text) => Date.parse(`${text}+09:00`);
const games = [
  {id: "final_call", enabled: true, storeVisible: true, accessType: "paid"},
  {id: "yut", enabled: true, storeVisible: true, accessType: "free"},
  {id: "russian_roulette", enabled: true, storeVisible: true, accessType: "paid"},
  {id: "heavy_thirteen", enabled: false, storeVisible: true, accessType: "paid"},
];

test("생일은 있는 날짜만 받는다", () => {
  assert.deepEqual(parseBirthday({month: 2, day: 29}), {month: 2, day: 29});
  assert.equal(parseBirthday(null), null);
  for (const value of [{month: 2, day: 30}, {month: 13, day: 1}, {month: 4, day: 31}, {month: 1}, {month: "1", day: 1}, 3]) {
    assert.throws(() => parseBirthday(value), /생일/);
  }
});

test("생일은 한국 날짜로 본다", () => {
  const birthday = {month: 3, day: 5};
  assert.equal(isBirthdayToday(birthday, kst("2026-03-05T00:00:00")), true);
  assert.equal(isBirthdayToday(birthday, kst("2026-03-05T23:59:59")), true);
  assert.equal(isBirthdayToday(birthday, kst("2026-03-04T23:59:59")), false);
  assert.equal(isBirthdayToday(birthday, kst("2026-03-06T00:00:00")), false);
  assert.equal(isBirthdayToday(undefined, kst("2026-03-05T12:00:00")), false);
});

test("2월 29일생은 평년에 2월 28일에 축하한다", () => {
  const birthday = {month: 2, day: 29};
  assert.equal(isBirthdayToday(birthday, kst("2026-02-28T12:00:00")), true);
  assert.equal(isBirthdayToday(birthday, kst("2028-02-28T12:00:00")), false);
  assert.equal(isBirthdayToday(birthday, kst("2028-02-29T12:00:00")), true);
});

test("생일은 처음 적은 뒤 1년에 한 번만 바꾼다", () => {
  const now = kst("2026-05-01T12:00:00");
  const first = decideBirthdayChange({}, {month: 5, day: 1}, now);
  assert.equal(first.kind, "save");
  const second = decideBirthdayChange(
    {birthday: first.birthday, birthdayEdits: first.edits}, {month: 6, day: 1}, now + 1);
  assert.deepEqual(second.edits, {count: 1, changedAt: now + 1});
  const user = {birthday: second.birthday, birthdayEdits: second.edits};
  assert.equal(decideBirthdayChange(user, {month: 6, day: 1}, now + 2).kind, "same");
  assert.deepEqual(decideBirthdayChange(user, {month: 7, day: 1}, now + 2),
    {kind: "locked", until: now + 1 + BIRTHDAY_EDIT_INTERVAL_MS});
  // 지우는 것은 언제나 되지만, 다시 적으면 바꾼 것으로 셉니다.
  const cleared = decideBirthdayChange(user, null, now + 2);
  assert.equal(cleared.birthday, null);
  assert.equal(decideBirthdayChange({birthdayEdits: cleared.edits}, {month: 7, day: 1}, now + 3).kind, "locked");
  assert.equal(decideBirthdayChange(user, {month: 7, day: 1}, now + 1 + BIRTHDAY_EDIT_INTERVAL_MS).kind, "save");
});

test("처음 적은 생일을 지웠다 다시 적으면 한 번 바꾼 것이다", () => {
  const now = kst("2026-05-01T12:00:00");
  const cleared = decideBirthdayChange({birthday: {month: 5, day: 1}, birthdayEdits: {count: 0, changedAt: 0}}, null, now);
  const again = decideBirthdayChange({birthdayEdits: cleared.edits}, {month: 5, day: 2}, now);
  assert.deepEqual(again.edits, {count: 1, changedAt: now});
});

test("생일에는 아직 없는 유료 게임 하나를 1년에 한 번 준다", () => {
  const now = kst("2026-05-01T12:00:00");
  const base = {games, guest: false, now, pick: () => 0};
  const user = {birthday: {month: 5, day: 1}, ownedGames: ["final_call"]};
  assert.deepEqual(decideBirthdayGift({...base, user}), {status: "gift", gameId: "russian_roulette"});
  assert.deepEqual(decideBirthdayGift({...base, user: {birthday: {month: 5, day: 2}}}), {status: "notToday"});
  assert.deepEqual(decideBirthdayGift({...base, user, guest: true}), {status: "guest"});
  assert.deepEqual(decideBirthdayGift({...base, user: {...user, ownedGames: ["final_call", "russian_roulette"]}}),
    {status: "allOwned"});
  const gifted = {...user, birthdayGift: {gameId: "russian_roulette", giftedAt: now - 60000}};
  assert.deepEqual(decideBirthdayGift({...base, user: gifted}), {status: "already", gameId: "russian_roulette"});
  // 날짜를 바꿔 같은 해에 다시 받으려 해도 막습니다.
  const moved = {...gifted, birthday: {month: 5, day: 1}, birthdayGift: {gameId: "x", giftedAt: now - BIRTHDAY_GIFT_INTERVAL_MS + 1}};
  assert.equal(decideBirthdayGift({...base, user: moved}).status, "already");
});
