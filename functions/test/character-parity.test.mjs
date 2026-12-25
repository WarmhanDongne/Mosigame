import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";

// 캐릭터 ID는 앱·서버·DB 규칙에 따로 적혀 있습니다. 한 곳을 빠뜨리면 새 캐릭터의
// 입장이나 프로필 저장이 거절되므로, 원본 파일을 그대로 읽어 비교합니다.
const read = (path) => readFileSync(new URL(`../../${path}`, import.meta.url), "utf8");

/**
 * 목록을 정렬해 돌려줍니다. 이름이 바뀌어 찾지 못했거나 같은 ID가 두 번 있으면 실패합니다.
 */
function uniqueIds(ids, where) {
  assert.ok(ids.length > 0, `${where}에서 캐릭터 목록을 찾지 못했습니다`);
  assert.equal(new Set(ids).size, ids.length, `${where}에 같은 ID가 두 번 있습니다`);
  return [...ids].sort();
}

function appIds(name) {
  const source = read("packages/game_kit/lib/core/constants/room_character.dart");
  const body = source.match(new RegExp(`const ${name} = <RoomCharacter>\\[([\\s\\S]*?)\\n\\];`))?.[1] ?? "";
  return uniqueIds([...body.matchAll(/RoomCharacter\(\s*id: '(\w+)'/g)].map(([, id]) => id), `앱 ${name}`);
}

function serverIds(path, name) {
  const body = read(path).match(new RegExp(`const ${name} = new Set\\(\\[([\\s\\S]*?)\\]\\)`))?.[1] ?? "";
  const code = body.replace(/\/\/.*$/gm, "");
  return uniqueIds([...code.matchAll(/"(\w+)"/g)].map(([, id]) => id), `${path} ${name}`);
}

function ruleIds() {
  const rules = JSON.parse(read("database.rules.json"));
  const found = [];
  const visit = (node) => {
    if (node === null || typeof node !== "object") return;
    for (const [key, value] of Object.entries(node)) {
      if (key === "characterId") found.push(value?.[".validate"] ?? "");
      visit(value);
    }
  };
  visit(rules);
  assert.equal(found.length, 1, "DB 규칙의 characterId 검사 위치가 한 곳이 아닙니다");
  return uniqueIds(found[0].match(/matches\(\/\^\(([\w|]+)\)\$\/\)/)?.[1].split("|") ?? [], "database.rules.json");
}

const app = {
  base: appIds("roomCharacters"),
  collectible: [...appIds("challengeCharacters"), ...appIds("storeCharacters")].sort(),
};
const room = serverIds("functions/src/room/realtime-room-functions.ts", "ROOM_CHARACTER_IDS");

test("앱의 캐릭터는 기본·도전과제·상점 중 한 목록에만 있다", () => {
  uniqueIds([...app.base, ...app.collectible], "앱 전체 목록");
});

test("방 입장 서버와 DB 규칙은 같은 캐릭터를 허용한다", () => {
  assert.deepEqual(ruleIds(), room);
});

test("앱에서 고를 수 있는 캐릭터는 모두 방에 들어갈 수 있다", () => {
  // 서버에는 배포된 예전 앱이 보내는 ID도 남아 있어 더 많을 수 있습니다.
  const rejected = [...app.base, ...app.collectible].filter((id) => !room.includes(id));
  assert.deepEqual(rejected, []);
});

test("기본 캐릭터는 첫 프로필과 프로필 수정에서 똑같이 저장된다", () => {
  assert.deepEqual(serverIds("functions/src/auth/onboarding.ts", "PROFILE_CHARACTER_IDS"), app.base);
  assert.deepEqual(serverIds("functions/src/auth/update-user-profile.ts", "PROFILE_CHARACTER_IDS"), app.base);
});

test("보유 확인이 필요한 캐릭터는 앱의 도전과제·상점 목록과 같다", () => {
  assert.deepEqual(
    serverIds("functions/src/common/collectible-characters.ts", "COLLECTIBLE_CHARACTER_IDS"), app.collectible);
});
