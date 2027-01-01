import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {newGamesCatalog, seedNewGames} from "../scripts/new-games-catalog.mjs";

const locales = ["en", "ko", "zh-Hans", "zh-Hant"];

test("새 게임은 모두에게 무료로 열리고 네 언어를 모두 갖춘다", () => {
  for (const [id, data] of Object.entries(newGamesCatalog)) {
    assert.equal(data.accessType, "free", id);
    assert.equal(data.enabled, true, id);
    assert.equal(data.storeVisible, true, id);
    for (const field of ["localizedNames", "localizedDescriptions", "localizedRules", "localizedGenres"]) {
      assert.deepEqual(Object.keys(data[field]).sort(), locales, `${id}.${field}`);
    }
  }
});

test("인원은 서버 규칙과 같다", () => {
  const source = readFileSync(new URL("../src/room/room-seating-policy.ts", import.meta.url), "utf8");
  for (const [id, data] of Object.entries(newGamesCatalog)) {
    assert.match(source, new RegExp(id), id);
    assert.ok(data.minPlayers < data.maxPlayers && data.maxPlayers <= 8, id);
  }
});

test("이미 있는 문서는 공개 값만 바꾼다", async () => {
  const created = [];
  const updated = [];
  const firestore = {collection: () => ({doc: (id) => ({
    get: async () => ({exists: id === "mafia"}),
    create: async () => created.push(id),
    update: async (value) => updated.push([id, Object.keys(value).sort()]),
  })})};
  const result = await seedNewGames(firestore, {apply: true});
  assert.deepEqual(created, ["heavy_thirteen"]);
  assert.deepEqual(updated, [["mafia", ["accessType", "enabled", "minAppVersion", "storeVisible"]]]);
  assert.deepEqual(result.map(({action}) => action), ["created", "opened"]);
});
