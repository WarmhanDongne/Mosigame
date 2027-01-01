import assert from "node:assert/strict";
import test from "node:test";
import {
  createHeavyThirteenGame, excludeHeavyThirteenPlayer, finishHeavyThirteen, HEAVY_PICK_MS, heavyIntroMs,
  normalizeHeavyThirteen, parseHeavyPick, passHeavyTurn, placeHeavyStone, rankHeavyThirteen, submitHeavyPick,
  timeoutHeavyThirteen,
} from "../lib/heavy-thirteen/game.js";
import {turnLimitMs} from "../lib/game-interruption/turn-limits.js";

const people = (count) => ["a", "b", "c", "d", "e", "f", "g"].slice(0, count)
  .map((uid, seatIndex) => ({uid, nickname: uid, characterId: "", seatIndex}));
function start(count = 4) {
  const game = createHeavyThirteenGame(people(count), 1000);
  game.server.firstUid = "a";
  return game;
}
/** 모두의 돌과 칩을 한 번에 냅니다. */
function pickAll(game, picks) {
  for (const [uid, [stone, chip]] of Object.entries(picks)) submitHeavyPick(game, uid, {stone, chip}, 2000);
}

test("4~7명만 시작하고, 첫 라운드는 시작 연출 뒤에 40초를 준다", () => {
  assert.throws(() => createHeavyThirteenGame(people(3), 0));
  const game = start(5);
  assert.equal(game.public.turnDeadlineAt, 1000 + heavyIntroMs(5) + HEAVY_PICK_MS);
  assert.equal(turnLimitMs(game.public, true), heavyIntroMs(5) + HEAVY_PICK_MS);
  assert.equal(turnLimitMs(game.public, false), HEAVY_PICK_MS);
  assert.deepEqual(game.private.a.chips, {red: 2, green: 2, blue: 2, rainbow: 1});
});

test("고른 것은 모두 고를 때까지 공개하지 않는다", () => {
  const game = start();
  submitHeavyPick(game, "a", {stone: 6, chip: "red"}, 2000);
  assert.deepEqual(game.public.pickedUids, ["a"]);
  assert.deepEqual(game.public.picks, {});
  assert.throws(() => submitHeavyPick(game, "a", {stone: 5, chip: "red"}, 2000));
  assert.ok(!game.private.a.stones.includes(6));
  assert.equal(game.private.a.chips.red, 1);
});

test("무지개 칩, 무거운 돌, 같으면 선부터 시계 방향으로 놓는다", () => {
  const game = start();
  game.server.firstUid = "c";
  pickAll(game, {a: [4, "red"], b: [0, "rainbow"], c: [2, "green"], d: [4, "blue"]});
  assert.deepEqual(game.public.order, ["b", "d", "a", "c"]);
  assert.equal(game.public.turnUid, "b");
  assert.throws(() => placeHeavyStone(game, "b", undefined, 3000));
  assert.throws(() => placeHeavyStone(game, "a", undefined, 3000));
  placeHeavyStone(game, "b", "whale", 3000);
  assert.deepEqual(game.public.loads.whale, [0]);
});

test("칩 색의 짐꾼에게만 놓이고, 합이 13이 되면 있던 돌이 벌점이 된다", () => {
  const game = start();
  game.public.loads.crab = [6, 3];
  pickAll(game, {a: [4, "red"], b: [3, "green"], c: [2, "green"], d: [1, "blue"]});
  placeHeavyStone(game, "a", "whale", 3000);
  assert.deepEqual(game.public.loads.crab, [4]);
  assert.equal(game.public.penalties.a, 2);
  assert.deepEqual(
    {...game.public.lastPlacement, createdAt: 0},
    {uid: "a", porter: "crab", stone: 4, sum: 13, sank: true, penalty: 2, createdAt: 0},
  );
  assert.equal(game.server.firstUid, "a");
});

test("패스한 사람은 나중에 패스한 순서부터 놓고, 다시 패스할 수 없다", () => {
  const game = start();
  pickAll(game, {a: [6, "red"], b: [5, "green"], c: [4, "blue"], d: [3, "red"]});
  passHeavyTurn(game, "a", 3000);
  passHeavyTurn(game, "b", 3000);
  placeHeavyStone(game, "c", null, 3000);
  assert.equal(game.public.turnUid, "d");
  assert.equal(game.public.canPass, true);
  placeHeavyStone(game, "d", null, 3000);
  assert.equal(game.public.turnUid, "b");
  assert.equal(game.public.canPass, false);
  assert.throws(() => passHeavyTurn(game, "b", 3000));
  placeHeavyStone(game, "b", null, 3000);
  placeHeavyStone(game, "a", null, 3000);
  assert.equal(game.public.round, 2);
  assert.equal(game.public.phase, "picking");
});

test("시간이 다 되면 가벼운 돌을 내고 대신 놓는다. 끝까지 돌리면 14라운드에 끝난다", () => {
  for (const count of [4, 7]) {
    const game = start(count);
    let steps = 0;
    while (game.public.status === "playing" && steps++ < 2000) {
      assert.equal(timeoutHeavyThirteen(game, game.public.turnDeadlineAt - 1), undefined);
      timeoutHeavyThirteen(game, game.public.turnDeadlineAt);
      // RTDB를 거치며 빈 배열과 null이 사라진 상태에서도 이어져야 합니다.
      normalizeHeavyThirteen(JSON.parse(JSON.stringify(game)));
      for (const stones of Object.values(game.public.loads)) assert.ok(stones.reduce((a, b) => a + b, 0) < 13);
    }
    assert.equal(game.public.finishReason, "winner");
    assert.equal(game.public.round, 14);
    assert.equal(game.public.ranking.length, count);
    assert.equal(game.public.winnerUid, game.public.ranking[0]);
    assert.ok(Object.values(game.private).every((hand) => hand.stones.length === 0));
  }
});

test("8라운드에 돌과 칩을 새로 받는다", () => {
  const game = start();
  while (game.public.round < 8) timeoutHeavyThirteen(game, game.public.turnDeadlineAt);
  assert.deepEqual(game.private.b.stones, [0, 1, 2, 3, 4, 5, 6]);
  assert.equal(game.private.b.chips.rainbow, 1);
});

test("벌점이 같으면 먼저 받은 사람이 앞선다", () => {
  const game = start();
  game.public.penalties = {a: 3, b: 3, c: 0, d: 5};
  game.server.penaltySeq = {a: 4, b: 2, d: 1};
  assert.deepEqual(rankHeavyThirteen(game), ["c", "b", "a", "d"]);
});

test("나간 사람을 빼고 이어 가고, 혼자 남으면 끝난다", () => {
  const game = start();
  pickAll(game, {a: [6, "red"], b: [5, "green"], c: [4, "blue"]});
  excludeHeavyThirteenPlayer(game, "d", 3000);
  assert.equal(game.public.turnUid, "a");
  excludeHeavyThirteenPlayer(game, "a", 3000);
  assert.equal(game.public.turnUid, "b");
  excludeHeavyThirteenPlayer(game, "b", 3000);
  excludeHeavyThirteenPlayer(game, "c", 3000);
  assert.equal(game.public.finishReason, "insufficientPlayers");
  assert.equal(game.public.winnerUid, null);
});

test("진행자가 끝내면 승자가 없고, 잘못된 돌과 칩은 받지 않는다", () => {
  const game = start();
  finishHeavyThirteen(game, 5000);
  assert.equal(game.public.finishReason, "manual");
  assert.equal(game.public.winnerUid, null);
  for (const [stone, chip] of [[7, "red"], [1.5, "red"], ["1", "red"], [1, "pink"], [1, "__proto__"]]) {
    assert.throws(() => parseHeavyPick(stone, chip));
  }
});
