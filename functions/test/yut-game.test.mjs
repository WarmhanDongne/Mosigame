import assert from "node:assert/strict";
import test from "node:test";

import {
  applyClassicFall,
  applyClassicRoll,
  beginClassicThrow,
  isFallenThrow,
  markPlayerEliminated,
  previewYutMove,
  YUT_HOME,
  advancePath,
  autoMoveYut,
  createYutGame,
  moveYutPiece,
  normalizeYutGame,
  submitStrategyChoice,
  timeoutYutTurn,
} from "../lib/yut/game.js";

const players = ["a", "b", "c", "d"].map((uid, seatIndex) => ({
  uid, nickname: uid.toUpperCase(), characterId: "", seatIndex,
}));

/** 첫 순서는 무작위라, 순서를 보는 테스트는 a부터 시작하게 맞춥니다. */
function classicGame(count = 4) {
  const game = createYutGame("yut", players.slice(0, count), 1000);
  game.public.turnUid = "a";
  return game;
}

/** 다음 한 칸이면 집에 들어가는 자리로 옮겨 둡니다. */
function nearHome(piece) {
  Object.assign(piece, {position: 0, path: [...Array(19).keys()].map((n) => n + 1).concat(0), status: "onBoard"});
}

function finishPlayer(game, uid, now = 3000) {
  const pub = game.public;
  Object.assign(pub, {turnUid: uid, phase: "moving", pool: [{name: "do", steps: 1}]});
  Object.assign(pub.pieces[uid][0], {position: YUT_HOME, path: [YUT_HOME], status: "finished"});
  nearHome(pub.pieces[uid][1]);
  return moveYutPiece(game, 1, 0, now);
}

function strategyGame() {
  return createYutGame("strategy_yut", players, 1000);
}

/** Submits hidden sides so that exactly [fronts] players choose the front. */
function reveal(game, fronts, now = 2000) {
  const alive = ["a", "b", "c", "d"];
  alive.forEach((uid, index) => submitStrategyChoice(game, uid, index < fronts, now));
}

test("outer ring walks 1..19, passes the start corner and goes home", () => {
  let path = [];
  path = advancePath(path, 1);
  assert.deepEqual(path, [1]);
  path = advancePath(path, 3);
  assert.deepEqual(path, [1, 2, 3, 4]);
  // Passing through corner 5 without stopping keeps the outer ring.
  path = advancePath(path, 3);
  assert.deepEqual(path.slice(-3), [5, 6, 7]);
  path = advancePath([...Array(19).keys()].map((n) => n + 1), 1);
  assert.equal(path.at(-1), 0, "node 19 steps onto the start corner");
  path = advancePath(path, 1);
  assert.equal(path.at(-1), YUT_HOME, "any step past the start corner is home");
});

test("stopping on a corner takes the diagonal; the centre heads home", () => {
  assert.deepEqual(advancePath([1, 2, 3, 4, 5], 3).slice(-3), [20, 21, 22]);
  assert.deepEqual(advancePath([1, 2, 3, 4, 5, 20, 21], 3).slice(-3), [22, 23, 24]);
  assert.deepEqual(advancePath([1, 2, 3, 4, 5, 20, 21, 22], 2).slice(-2), [27, 28]);
  const fromTen = advancePath([...Array(10).keys()].map((n) => n + 1), 5);
  assert.deepEqual(fromTen.slice(-5), [25, 26, 22, 27, 28]);
  assert.equal(advancePath([1, 2, 3, 4, 5, 20, 21, 22, 27, 28], 2).at(-1), YUT_HOME);
});

test("back-do retraces one step and wraps from the first node", () => {
  assert.deepEqual(advancePath([1, 2, 3], -1), [1, 2]);
  assert.deepEqual(advancePath([1], -1), [0]);
  assert.deepEqual(advancePath([0], -1), [19]);
});

test("strategy: geol is pooled, moved on the tablet, then the turn passes", () => {
  const game = strategyGame();
  assert.equal(game.public.turnTeam, "blue");
  reveal(game, 1); // 앞면 1 · 뒷면 3 → 걸
  assert.equal(game.public.phase, "moving");
  assert.deepEqual(game.public.pool, [{name: "geol", steps: 3}]);
  const result = moveYutPiece(game, 0, 0, 3000);
  assert.equal(result.type, "pieceMoved");
  assert.equal(game.public.pieces.blue[0].position, 3);
  assert.equal(game.public.turnTeam, "white");
  assert.equal(game.public.phase, "selecting");
  assert.equal(game.public.turnUid, "b");
});

test("strategy: one flat back (three fronts) is back-do and is dropped with nothing on the board", () => {
  const game = strategyGame();
  reveal(game, 3);
  assert.equal(game.public.lastRoll.name, "backDo");
  assert.equal(game.public.turnTeam, "white", "unusable back-do ends the turn");
  assert.equal(game.public.pool.length, 0);
});

test("yut and mo throw again and keep the pooled results", () => {
  const game = strategyGame();
  reveal(game, 0); // 뒷면 4 → 윷
  assert.equal(game.public.phase, "selecting");
  assert.equal(game.public.turnTeam, "blue");
  assert.deepEqual(game.public.pool.map((entry) => entry.name), ["yut"]);
  reveal(game, 4, 2500); // 앞면 4 → 모
  assert.equal(game.public.phase, "selecting");
  reveal(game, 2, 2600);
  assert.equal(game.public.phase, "moving");
  assert.deepEqual(game.public.pool.map((entry) => entry.name), ["yut", "mo", "gae"]);
  moveYutPiece(game, 0, 2, 3000);
  assert.equal(game.public.phase, "moving", "remaining results stay on the tablet");
  assert.deepEqual(game.public.pool.map((entry) => entry.name), ["yut", "mo"]);
});

test("stacked pieces move together and a capture earns another throw", () => {
  const game = strategyGame();
  const pub = game.public;
  pub.pieces.blue[0] = {id: 0, position: 2, path: [1, 2], status: "onBoard"};
  pub.pieces.blue[1] = {id: 1, position: 2, path: [1, 2], status: "onBoard"};
  pub.pieces.white[0] = {id: 0, position: 4, path: [1, 2, 3, 4], status: "onBoard"};
  pub.phase = "moving";
  pub.pool = [{name: "gae", steps: 2}, {name: "do", steps: 1}];
  const result = moveYutPiece(game, 1, 0, 3000);
  assert.deepEqual(result.movedPieceIds, [0, 1]);
  assert.equal(pub.pieces.blue[0].position, 4);
  assert.equal(pub.pieces.white[0].status, "ready");
  assert.equal(result.extraThrow, true);
  assert.equal(pub.phase, "selecting");
  assert.equal(pub.turnTeam, "blue");
  assert.deepEqual(pub.pool.map((entry) => entry.name), ["do"]);
});

test("two pieces home wins for the team", () => {
  const game = strategyGame();
  const pub = game.public;
  pub.pieces.blue[0] = {id: 0, position: YUT_HOME, path: [YUT_HOME], status: "finished"};
  pub.pieces.blue[3] = {id: 3, position: 19, path: [...Array(19).keys()].map((n) => n + 1), status: "onBoard"};
  pub.phase = "moving";
  pub.pool = [{name: "gae", steps: 2}];
  const result = moveYutPiece(game, 3, 0, 3000);
  assert.equal(result.type, "winner");
  assert.equal(pub.status, "finished");
  assert.equal(pub.winningTeam, "blue");
});

test("one piece home is not yet a win", () => {
  const game = strategyGame();
  const pub = game.public;
  pub.pieces.blue[3] = {id: 3, position: 19, path: [...Array(19).keys()].map((n) => n + 1), status: "onBoard"};
  pub.phase = "moving";
  pub.pool = [{name: "gae", steps: 2}];
  const result = moveYutPiece(game, 3, 0, 3000);
  assert.notEqual(result.type, "winner");
  assert.equal(pub.status, "playing");
  assert.equal(pub.pieces.blue[3].status, "finished");
});

test("timeouts choose randomly, then move the leading piece automatically", () => {
  const game = strategyGame();
  submitStrategyChoice(game, "a", true, 1500);
  timeoutYutTurn(game, game.public.turnDeadlineAt);
  assert.notEqual(game.public.lastRoll, null);
  const pub = game.public;
  pub.phase = "moving";
  pub.turnTeam = "blue";
  pub.pool = [{name: "do", steps: 1}];
  pub.pieces.blue[2] = {id: 2, position: 6, path: [1, 2, 3, 4, 5, 6], status: "onBoard"};
  autoMoveYut(game, 5000);
  assert.equal(pub.pieces.blue[2].position, 7);
});

test("classic: the thrower's pieces are keyed by uid and back-do passes", () => {
  const game = classicGame();
  assert.equal(game.public.phase, "rolling");
  assert.deepEqual(Object.keys(game.public.pieces).sort(), ["a", "b", "c", "d"]);
  game.public.pool = [{name: "backDo", steps: -1}];
  game.public.phase = "moving";
  autoMoveYut(game, 2000);
  assert.equal(game.public.turnUid, "b");
  assert.equal(game.public.phase, "rolling");
});

test("classic supports two, three, and four players", () => {
  for (const count of [2, 3, 4]) {
    const game = createYutGame("yut", players.slice(0, count), 1000);
    assert.equal(Object.keys(game.public.players).length, count);
    assert.equal(Object.keys(game.public.pieces).length, count);
    assert.ok(Object.values(game.public.pieces).every((pieces) => pieces.length === 2));
    assert.ok(game.public.players[game.public.turnUid]);
  }
  for (const count of [1, 5]) {
    const roster = count === 5
      ? [...players, {...players[0], uid: "e", seatIndex: 4}]
      : players.slice(0, count);
    assert.throws(() => createYutGame("yut", roster, 1000), {code: "failed-precondition"});
  }
});

test("classic two-player game rolls, moves and passes the turn in both directions", () => {
  const game = classicGame(2);
  const pub = game.public;

  assert.equal(applyClassicRoll(game, "a", 1500).actorUid, "a");
  const firstMover = pub.turnUid;
  pub.phase = "moving";
  pub.pool = [{name: "gae", steps: 2}];
  moveYutPiece(game, 0, 0, 2000);
  assert.notEqual(pub.turnUid, firstMover);
  assert.equal(pub.phase, "rolling");

  const secondMover = pub.turnUid;
  assert.ok(["a", "b"].includes(secondMover));
  pub.phase = "moving";
  pub.pool = [{name: "do", steps: 1}];
  moveYutPiece(game, 0, 0, 3000);
  assert.equal(pub.turnUid, firstMover);
  assert.equal(pub.phase, "rolling");
});

test("strategy still requires four players", () => {
  for (const count of [2, 3]) {
    assert.throws(() => createYutGame("strategy_yut", players.slice(0, count), 1000), {
      code: "failed-precondition",
    });
  }
});

test("states read back from RTDB without empty arrays are repaired", () => {
  const game = strategyGame();
  delete game.public.pool;
  delete game.public.history;
  for (const piece of game.public.pieces.blue) delete piece.path;
  normalizeYutGame(game);
  assert.deepEqual(game.public.pool, []);
  assert.deepEqual(game.public.pieces.blue[0].path, []);
});

test("classic: the first turn is random", () => {
  const firsts = new Set(Array.from({length: 200}, () => createYutGame("yut", players, 1000).public.turnUid));
  assert.deepEqual([...firsts].sort(), ["a", "b", "c", "d"]);
});

test("classic: a finished player is ranked and skipped until one is left", () => {
  const game = classicGame(3);
  const pub = game.public;
  const first = finishPlayer(game, "a");
  assert.equal(first.type, "playerFinished");
  assert.equal(first.rank, 1);
  assert.equal(pub.status, "playing");
  assert.equal(pub.turnUid, "b");
  Object.assign(pub, {turnUid: "c", phase: "moving", pool: [{name: "do", steps: 1}]});
  moveYutPiece(game, 0, 0, 3100);
  assert.equal(pub.turnUid, "b", "the finished player no longer takes turns");
  assert.equal(finishPlayer(game, "b").type, "winner");
  assert.equal(pub.status, "finished");
  assert.equal(pub.finishReason, "winner");
  assert.equal(pub.winnerUid, "a");
  assert.deepEqual(pub.finishOrder, ["a", "b", "c"]);
});

test("classic: finishing drops unused results", () => {
  const game = classicGame(3);
  const pub = game.public;
  Object.assign(pub.pieces.a[0], {position: YUT_HOME, path: [YUT_HOME], status: "finished"});
  nearHome(pub.pieces.a[1]);
  Object.assign(pub, {phase: "moving", pool: [{name: "do", steps: 1}, {name: "mo", steps: 5}]});
  moveYutPiece(game, 1, 0, 3000);
  assert.deepEqual(pub.pool, []);
  assert.equal(pub.turnUid, "b");
});

test("classic: holding longer than three seconds falls and loses the pool", () => {
  const game = classicGame();
  const pub = game.public;
  pub.pool = [{name: "yut", steps: 4}];
  beginClassicThrow(game, "a", 2000);
  assert.equal(pub.throwStartedAt, 2000);
  assert.equal(isFallenThrow(pub, 2900, 4900), false);
  assert.equal(isFallenThrow(pub, 3000, 5000), false);
  assert.equal(isFallenThrow(pub, 3001, 5001), true);
  applyClassicFall(game, "a", 8100);
  assert.equal(pub.lastFall.actorUid, "a");
  assert.deepEqual(pub.pool, []);
  assert.equal(pub.turnUid, "b");
  assert.equal(pub.phase, "rolling");
  assert.equal(pub.throwStartedAt, null);
});

test("classic: a timeout throws for an idle player but falls for one who never let go", () => {
  const idle = classicGame();
  timeoutYutTurn(idle, idle.public.turnDeadlineAt);
  assert.equal(idle.public.lastRoll.actorUid, "a");
  const stuck = classicGame();
  beginClassicThrow(stuck, "a", 2000);
  timeoutYutTurn(stuck, stuck.public.turnDeadlineAt);
  assert.equal(stuck.public.lastRoll, null);
  assert.equal(stuck.public.lastFall.actorUid, "a");
});

test("classic: a pause while shaking does not turn into a fall", () => {
  const game = classicGame();
  beginClassicThrow(game, "a", 2000);
  game.public.turnDeadlineAt = 60000;
  assert.equal(isFallenThrow(game.public, 0, 59000), false);
  timeoutYutTurn(game, 60000);
  assert.equal(game.public.lastRoll.actorUid, "a");
});

test("only the mover can preview, and the preview clears after the move", () => {
  const game = classicGame();
  const pub = game.public;
  Object.assign(pub, {phase: "moving", pool: [{name: "gae", steps: 2}, {name: "backDo", steps: -1}]});
  assert.throws(() => previewYutMove(game, "b", {pieceId: 0, poolIndex: 0}, 2000), {code: "failed-precondition"});
  assert.throws(() => previewYutMove(game, "a", {pieceId: 0, poolIndex: 1}, 2000), {code: "invalid-argument"});
  previewYutMove(game, "a", {pieceId: 0, poolIndex: 0}, 2000);
  assert.deepEqual(pub.preview, {pieceId: 0, poolIndex: 0});
  assert.equal(pub.pieces.a[0].status, "ready", "a preview never moves the piece");
  moveYutPiece(game, 0, 0, 3000);
  assert.equal(pub.preview, null);
});

test("the timeout move leads with the piece closest to home, not the longest path", () => {
  const game = classicGame();
  const pub = game.public;
  Object.assign(pub.pieces.a[0], {position: 11, path: [...Array(11).keys()].map((n) => n + 1), status: "onBoard"});
  Object.assign(pub.pieces.a[1], {position: 22, path: [1, 2, 3, 4, 5, 20, 21, 22], status: "onBoard"});
  Object.assign(pub, {phase: "moving", pool: [{name: "do", steps: 1}]});
  autoMoveYut(game, 2000);
  assert.equal(pub.pieces.a[1].position, 27);
  assert.equal(pub.pieces.a[0].position, 11);
});

test("classic: a leaver's pieces go away and the next seat plays", () => {
  const game = classicGame();
  const pub = game.public;
  pub.turnUid = "c";
  markPlayerEliminated(game, "c", 2000);
  assert.equal(pub.pieces.c, undefined);
  assert.equal(pub.turnUid, "d");
  finishPlayer(game, "a");
  markPlayerEliminated(game, "d", 4000);
  assert.equal(pub.status, "finished", "one player left after a winner ends the ranking");
  assert.deepEqual(pub.finishOrder, ["a", "b"]);
});

test("strategy: one leaver ends the game for everyone", () => {
  for (const phase of ["selecting", "moving"]) {
    for (const uid of ["a", "b"]) {
      const game = strategyGame();
      if (phase === "moving") reveal(game, 1);
      markPlayerEliminated(game, uid, 2500);
      assert.equal(game.public.status, "finished");
      assert.equal(game.public.finishReason, "insufficientPlayers");
      assert.equal(game.public.players[uid].status, "eliminated");
    }
  }
});

test("strategy: the public state shows who chose, never what they chose", () => {
  const game = strategyGame();
  submitStrategyChoice(game, "b", true, 1500);
  assert.deepEqual(game.public.choiceUids, ["b"]);
  assert.equal(JSON.stringify(game.public).includes("\"choice\""), false);
  for (const uid of ["a", "c", "d"]) submitStrategyChoice(game, uid, false, 1600);
  assert.deepEqual(game.public.choiceUids, []);
});

test("전략판: 천국에 멈춘 말은 바로 나고, 지옥에 멈춘 말은 처음부터 다시 나간다", () => {
  const ride = (path, steps) => {
    const game = createYutGame("strategy_yut", players, 1000);
    const pub = game.public;
    pub.turnTeam = "blue";
    pub.phase = "moving";
    pub.pool = [{name: "도", steps}];
    const pair = pub.pieces.blue.slice(0, 2);
    for (const piece of pair) Object.assign(piece, {status: "onBoard", position: path.at(-1), path: [...path]});
    moveYutPiece(game, pair[0].id, 0, 2000);
    return {pub, pair};
  };
  const outer = Array.from({length: 12}, (_, i) => i + 1);
  const heaven = ride(outer, 1);
  assert.equal(heaven.pub.lastMove.fate, "heaven");
  assert.deepEqual(heaven.pub.lastMove.path.slice(-1), [13]);
  assert.ok(heaven.pair.every((piece) => piece.status === "finished"));
  assert.equal(heaven.pub.winningTeam, "blue");

  const hell = ride([1, 2, 3, 4, 5, 20, 21, 22, 27], 1);
  assert.equal(hell.pub.lastMove.fate, "hell");
  assert.ok(hell.pair.every((piece) => piece.status === "ready" && piece.position === -1 && piece.path.length === 0));
  assert.equal(hell.pub.winningTeam, null);
});
