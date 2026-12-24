import assert from "node:assert/strict";
import test from "node:test";
import {finalizeGameMutation} from "../lib/game-interruption/game-mutation.js";
import {applyGameResult, buildGameResult, parsePlayHistory, parsePlayStats} from "../lib/progress/play-record.js";
import {recordPlayerResult} from "../lib/progress/record-game.js";
import {CHALLENGES, claimChallenge} from "../lib/progress/challenges.js";

const member = {role: "player", status: "active"};
const room = (pub, players = {a: member, b: member, c: member, d: member}) => ({
  players, game: {public: {status: "finished", finishReason: "winner", gameInstanceId: "g1", ...pub}},
});
const four = (teams) => ({a: {team: teams[0]}, b: {team: teams[1]}, c: {team: teams[2]}, d: {team: teams[3]}});

function database(docs) {
  const patch = (target, value) => {
    for (const [key, next] of Object.entries(value)) {
      const elements = next?.elements;
      target[key] = Array.isArray(elements) ? [...new Set([...(target[key] ?? []), ...elements])] : next;
    }
  };
  const snapshot = (path) => ({exists: path in docs, data: () => docs[path]});
  return {
    docs,
    collection: (name) => ({doc: (id) => `${name}/${id}`}),
    runTransaction: (action) => action({
      get: async (ref) => snapshot(ref),
      getAll: async (...refs) => refs.map(snapshot),
      update: (ref, value) => patch(docs[ref], value),
      set: (ref, value) => {
        docs[ref] = value;
      },
    }),
  };
}

test("winners follow each game's own result fields", () => {
  const wins = (pub, players) => buildGameResult(room(pub, players), 1)?.players;
  assert.deepEqual(wins({gameType: "russian_roulette", players: four([]), winnerUid: "b"}), {a: false, b: true, c: false, d: false});
  assert.deepEqual(wins({gameType: "strategy_yut", players: four(["blue", "white", "blue", "white"]), winnerUid: null, winningTeam: "white"}), {a: false, b: true, c: false, d: true});
  // 일반 윷놀이의 team은 말 색이라 두 사람이 같을 수 있습니다.
  assert.deepEqual(wins({gameType: "yut", players: four(["blue", "white", "blue", "white"]), winnerUid: "a", winningTeam: "blue"}), {a: true, b: false, c: false, d: false});
  assert.deepEqual(wins({gameType: "final_call", players: four(["blue", "red", "blue", "red"]), winnerUid: "a", winnerUids: ["a", "c"], winningTeam: "blue"}), {a: true, b: false, c: true, d: false});
  assert.deepEqual(wins({gameType: "mafia", finishReason: "neutralWin", players: four([]), winnerUids: ["d"]}), {a: false, b: false, c: false, d: true});
});

test("only settled games and current members count", () => {
  const pub = {gameType: "eleven", players: four([]), winnerUid: "a"};
  for (const finishReason of ["manual", "insufficientPlayers", "interruptionVoteExpired", undefined]) {
    assert.equal(buildGameResult(room({...pub, finishReason}), 1), null);
  }
  assert.equal(buildGameResult(room({...pub, status: "playing"}), 1), null);
  assert.deepEqual(Object.keys(buildGameResult(room(pub, {a: member, b: {role: "player", status: "left"}}), 1).players), ["a"]);
  assert.equal(buildGameResult(room({...pub, finishReason: "draw", winnerUid: null}), 1).draw, true);
});

test("finishing a game stores the result in the same mutation, and restarting keeps it", () => {
  const live = {players: {a: member, b: member}, game: {private: {}, server: {}, public: {
    status: "playing", phase: "playing", gameType: "russian_roulette", startedAt: 1, gameInstanceId: "g1",
    phaseSeq: 1, turnSeq: 1, dataSeq: 1, players: {a: {}, b: {}}, winnerUid: null,
  }}};
  const before = structuredClone(live.game);
  Object.assign(live.game.public, {status: "finished", phase: "finished", finishReason: "winner", winnerUid: "a"});
  finalizeGameMutation(live, before, 50, "unused");
  assert.deepEqual(live.lastResult, {gameInstanceId: "g1", gameId: "russian_roulette", draw: false, players: {a: true, b: false}, finishedAt: 50});
  live.game = structuredClone(before);
  live.game.public.startedAt = 99;
  finalizeGameMutation(live, undefined, 99, "g2");
  assert.equal(live.lastResult.gameInstanceId, "g1");
});

test("stats add up, break a streak on a loss or a draw, and ignore a repeated event", () => {
  let stats = parsePlayStats(undefined);
  let history = parsePlayHistory(undefined);
  const play = (id, win, {draw = false, gameId = "yut", others = ["b"]} = {}) => {
    const next = applyGameResult({gameInstanceId: id, gameId, draw, finishedAt: 1,
      players: {a: win, ...Object.fromEntries(others.map((uid) => [uid, false]))}}, "a", stats, history);
    if (next) ({stats, history} = next);
    return next?.outcome ?? null;
  };
  assert.equal(play("1", true), "win");
  assert.equal(play("2", true, {gameId: "final_call", others: ["b", "c"]}), "win");
  assert.equal(play("2", true), null);
  assert.equal(play("3", false), "lose");
  assert.equal(play("4", true), "win");
  assert.equal(play("5", false, {draw: true}), "draw");
  assert.deepEqual(stats, {plays: 5, wins: 3, streak: 0, bestStreak: 2, friends: 2, gamesWon: 2});
  assert.ok(!JSON.stringify(history).includes('"b"'));
});

test("recording writes stats and the last play once, and never revives a deleted account", async () => {
  const db = database({"users/a": {nickname: "지우"}});
  const result = {gameInstanceId: "g1", gameId: "yut", draw: false, players: {a: true, gone: false}, finishedAt: 7};
  assert.equal(await recordPlayerResult(db, result, "a"), true);
  assert.equal(await recordPlayerResult(db, result, "a"), false);
  assert.equal(await recordPlayerResult(db, result, "gone"), false);
  assert.equal(db.docs["users/a"].playStats.plays, 1);
  assert.equal(db.docs["users/a"].nickname, "지우");
  assert.equal(db.docs["users/a"].lastPlay.outcome, "win");
  assert.equal(db.docs["users/a"].lastPlay.before.plays, 0);
  assert.equal("users/gone" in db.docs, false);
});

test("a challenge unlocks only after the server record reaches its goal", async () => {
  const db = database({"users/a": {playStats: {plays: 9, wins: 1}, unlockedCharacters: ["donut"]}});
  assert.deepEqual(await claimChallenge(db, "a", "firstWin"), {success: true, characterId: "icepop"});
  await claimChallenge(db, "a", "firstWin");
  assert.deepEqual(db.docs["users/a"].unlockedCharacters, ["donut", "icepop"]);
  await assert.rejects(claimChallenge(db, "a", "regular"), {code: "failed-precondition"});
  for (const bad of ["toString", "", null, 3]) await assert.rejects(claimChallenge(db, "a", bad), {code: "invalid-argument"});
  await assert.rejects(claimChallenge(db, "none", "firstWin"), {code: "not-found"});
  assert.equal(CHALLENGES.quietMaster.progress(parsePlayStats({plays: 19, wins: 19})), 0);
  assert.equal(CHALLENGES.quietMaster.progress(parsePlayStats({plays: 20, wins: 12})), 60);
});
