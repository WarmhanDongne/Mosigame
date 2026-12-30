import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {CHALLENGES} from "../lib/progress/challenges.js";

test("app and server share the same challenges, characters and goals", () => {
  const source = readFileSync(new URL("../../lib/platform/home/collection/lobby_progress.dart", import.meta.url), "utf8");
  const app = Object.fromEntries([...source.matchAll(/^\s+(\w+)\(characterId: '(\w+)', goal: (\d+)\)/gm)]
    .map(([, name, characterId, goal]) => [name, {characterId, goal: Number(goal)}]));
  const server = Object.fromEntries(Object.entries(CHALLENGES)
    .map(([name, {characterId, goal}]) => [name, {characterId, goal}]));
  assert.deepEqual(server, app);
});
