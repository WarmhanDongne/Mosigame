import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";

// 통계를 세는 게임은 앱·서버·운영페이지에 따로 적혀 있습니다. 한 곳을 빠뜨리면
// 그 게임만 조용히 0으로 보이므로, 원본 파일을 그대로 읽어 비교합니다.
const read = (path) => readFileSync(new URL(`../../${path}`, import.meta.url), "utf8");

function list(path, pattern, item) {
  const body = read(path).match(pattern)?.[1] ?? "";
  const ids = [...body.matchAll(item)].map(([, id]) => id);
  assert.ok(ids.length > 0, `${path}에서 목록을 찾지 못했습니다`);
  assert.equal(new Set(ids).size, ids.length, `${path}에 같은 값이 두 번 있습니다`);
  return ids.sort();
}

/** 앱에 등록된 게임 클래스가 실제로 쓰는 ID입니다. */
function registeredGames() {
  const classes = list("lib/games/game_registry.dart",
    /get games => const \[([\s\S]*?)\];/, /(\w+)\(\)/g);
  const sources = ["liars_poker", "final_call", "yut", "russian_roulette", "eleven",
    "heavy_thirteen", "mafia"]
    .map((name) => read(`packages/game_${name}/lib/game_${name}.dart`)).join("\n");
  return classes.map((name) => {
    const id = sources.match(
      new RegExp(`class ${name} extends[\\s\\S]*?String get id =>\\s*'(\\w+)'`))?.[1];
    assert.ok(id, `${name}의 게임 ID를 찾지 못했습니다`);
    return id;
  }).sort();
}

test("앱에 있는 모든 게임을 앱·서버·운영페이지가 똑같이 센다", () => {
  const games = registeredGames();
  assert.deepEqual(list("packages/game_kit/lib/analytics/usage_telemetry.dart",
    /static const games = \{([\s\S]*?)\};/, /'(\w+)'/g), games);
  assert.deepEqual(list("functions/src/operations/usage.ts",
    /const games = \[([\s\S]*?)\];/, /"(\w+)"/g), games);
  assert.deepEqual(list("public/operations/usage.js",
    /const gameNames = \{([\s\S]*?)\};/, /(\w+):'/g), games);
  assert.deepEqual(list("public/operations/preview-fixtures.js",
    /const gameIds=\[([\s\S]*?)\];/, /'(\w+)'/g), games);
});

test("끝까지 한 판으로 보는 종료 사유가 앱과 서버에서 같다", () => {
  assert.deepEqual(
    list("packages/game_kit/lib/analytics/usage_telemetry.dart",
      /static const naturalReasons = \{([\s\S]*?)\};/, /'(\w+)'/g),
    list("functions/src/progress/play-record.ts",
      /SETTLED_REASONS = new Set\(\[([\s\S]*?)\]\)/, /"(\w+)"/g));
});
