import assert from "node:assert/strict";
import test from "node:test";
import {
  advanceMafia, castMafiaVote, chooseMafiaTarget, confirmMafiaRole, createMafiaGame, dealMafiaRoles,
  excludeMafiaPlayer, finishMafia, MAFIA_NIGHT_MS, mafiaWinningSide, normalizeMafia, requestMafiaVote,
} from "../lib/mafia/game.js";
import {buildGameResult} from "../lib/progress/play-record.js";

const ids = ["a", "b", "c", "d", "e", "f", "g", "h"];
const ROLES = {a: "mafia", b: "mafia", c: "police", d: "doctor", e: "citizen", f: "citizen", g: "citizen", h: "citizen"};
/** 역할을 정해 둔 판을 첫 번째 밤에서 시작합니다. 다섯 명이면 b가 시민입니다. */
function start(count = 6) {
  const uids = ids.slice(0, count);
  const game = createMafiaGame(uids.map((uid, seatIndex) => ({uid, nickname: uid, characterId: "", seatIndex})), 1000);
  const roles = Object.fromEntries(uids.map((uid) => [uid, count === 5 && uid === "b" ? "citizen" : ROLES[uid]]));
  game.server.roles = roles;
  for (const uid of uids) game.private[uid] = {role: roles[uid], target: null, locked: false};
  for (const uid of uids) confirmMafiaRole(game, uid, 2000);
  return game;
}
const next = (game) => advanceMafia(game, game.public.turnDeadlineAt);
function night(game, {kill, save, check} = {}) {
  if (kill) {
    const mafia = Object.keys(game.private).filter((uid) =>
      game.server.roles[uid] === "mafia" && game.public.players[uid].status === "alive");
    mafia.forEach((uid) => chooseMafiaTarget(game, uid, kill, false, 3000));
    chooseMafiaTarget(game, mafia[0], kill, true, 3000);
  }
  if (save) chooseMafiaTarget(game, "d", save, true, 3000);
  if (check) chooseMafiaTarget(game, "c", check, true, 3000);
  next(game);
}

test("인원에 맞게 역할을 나누고 공개 상태에는 역할을 넣지 않는다", () => {
  for (let count = 5; count <= 8; count++) {
    const roles = Object.values(dealMafiaRoles(ids.slice(0, count)));
    assert.equal(roles.filter((role) => role === "mafia").length, count > 5 ? 2 : 1);
    assert.equal(roles.filter((role) => role === "police").length, 1);
    assert.equal(roles.filter((role) => role === "doctor").length, 1);
  }
  const game = start();
  assert.ok(!JSON.stringify(game.public).includes("police"));
  assert.deepEqual(game.private.a.mates, {b: ""});
  assert.equal(game.private.c.mates, undefined);
});

test("마피아 둘은 의견이 같아야 확정된다", () => {
  const game = start();
  chooseMafiaTarget(game, "a", "c", false, 3000);
  assert.deepEqual(game.private.b.mates, {a: "c"});
  assert.throws(() => chooseMafiaTarget(game, "a", "c", true, 3000));
  chooseMafiaTarget(game, "b", "c", true, 3000);
  assert.ok(game.private.a.locked && game.private.b.locked);
  assert.throws(() => chooseMafiaTarget(game, "a", "d", false, 3000));
  assert.throws(() => chooseMafiaTarget(start(), "a", "b", false, 3000));
});

test("경찰은 확정하는 순간 결과를 알고, 시민은 고를 수 없다", () => {
  const game = start();
  chooseMafiaTarget(game, "c", "a", false, 3000);
  assert.equal(game.private.c.checked, undefined);
  chooseMafiaTarget(game, "c", "a", true, 3000);
  assert.deepEqual(game.private.c.checked, {a: true});
  assert.throws(() => chooseMafiaTarget(game, "c", "b", true, 3000));
  assert.throws(() => chooseMafiaTarget(game, "e", "a", true, 3000));
});

test("모두 일찍 골라도 밤은 끝까지 기다린다", () => {
  const game = start();
  chooseMafiaTarget(game, "a", "e", false, 3000);
  chooseMafiaTarget(game, "b", "e", true, 3000);
  chooseMafiaTarget(game, "c", "a", true, 3000);
  chooseMafiaTarget(game, "d", "d", true, 3000);
  assert.equal(game.public.phase, "night");
  advanceMafia(game, game.public.turnDeadlineAt - 1);
  assert.equal(game.public.phase, "night");
  assert.ok(game.public.turnDeadlineAt >= 2000 + MAFIA_NIGHT_MS);
});

test("의사가 살리면 모두 무사하고, 의견이 갈리면 아무도 탈락하지 않는다", () => {
  const saved = start();
  night(saved, {kill: "e", save: "e"});
  assert.deepEqual(saved.public.dawn, {kind: "safe", uid: null});
  const split = start();
  chooseMafiaTarget(split, "a", "e", false, 3000);
  chooseMafiaTarget(split, "b", "f", false, 3000);
  next(split);
  assert.deepEqual(split.public.dawn, {kind: "split", uid: null});
  assert.equal(split.public.players.e.status, "alive");
});

test("밤에 탈락한 사람의 역할은 알려 주지 않는다", () => {
  const game = start();
  night(game, {kill: "c"});
  assert.deepEqual(game.public.dawn, {kind: "death", uid: "c"});
  assert.deepEqual(game.public.revealed, {});
  next(game);
  assert.equal(game.public.phase, "meet");
  assert.throws(() => requestMafiaVote(game, "c", 4000));
});

test("절반이 넘게 투표하러 가자고 하면 일찍 투표한다", () => {
  const game = start();
  night(game);
  next(game);
  for (const uid of ["a", "b", "c"]) requestMafiaVote(game, uid, 4000);
  assert.equal(game.public.phase, "meet");
  requestMafiaVote(game, "d", 4000);
  assert.equal(game.public.phase, "vote");
});

test("가장 많은 표를 받은 사람만 역할을 밝히고 나간다. 동점이면 아무도 나가지 않는다", () => {
  const vote = (ballots) => {
    const game = start();
    night(game);
    next(game);
    next(game);
    for (const [uid, target] of Object.entries(ballots)) castMafiaVote(game, uid, target, 5000);
    return game;
  };
  const out = vote({a: "c", b: "c", c: "a", d: "a", e: "a", f: null});
  assert.deepEqual(out.public.verdict, {tally: {c: 2, a: 3}, uid: "a", role: "mafia"});
  assert.deepEqual(out.public.revealed, {a: "mafia"});
  assert.deepEqual(out.public.votedUids.length, 6);
  next(out);
  assert.equal(out.public.phase, "night");
  assert.equal(out.public.round, 2);
  assert.equal(out.private.b.mates, undefined);
  const tie = vote({a: "c", b: "c", c: "a", d: "a", e: null, f: null});
  assert.equal(tie.public.verdict.uid, null);
  const none = vote({a: null, b: null, c: null, d: null, e: null, f: null});
  assert.deepEqual(none.public.verdict, {tally: {}, uid: null, role: null});
  assert.throws(() => castMafiaVote(vote({a: "c"}), "b", "b", 5000));
  assert.throws(() => castMafiaVote(vote({a: "c"}), "a", "d", 5000));
});

test("마피아 수가 같아지면 마피아, 모두 찾으면 시민이 이긴다", () => {
  const game = start(5);
  night(game, {kill: "c"});
  next(game);
  next(game);
  for (const uid of ["b", "d", "e"]) castMafiaVote(game, uid, "a", 5000);
  castMafiaVote(game, "a", null, 5000);
  assert.equal(mafiaWinningSide(game), "citizen");
  next(game);
  assert.equal(game.public.winningSide, "citizen");
  // 밤에 탈락한 경찰도 함께 이깁니다.
  assert.deepEqual(game.public.winnerUids, ["b", "c", "d", "e"]);
  assert.equal(game.public.revealed.c, "police");
  game.public.gameInstanceId = "g";
  const players = Object.fromEntries(ids.slice(0, 5).map((uid) => [uid, {role: "player", status: "active"}]));
  assert.deepEqual(buildGameResult({players, game}, 1).players, {a: false, b: true, c: true, d: true, e: true});

  const lost = start(5);
  night(lost, {kill: "c"});
  next(lost); next(lost); next(lost); next(lost);
  night(lost, {kill: "d"});
  assert.equal(lost.public.phase, "dawn");
  next(lost); next(lost); next(lost); next(lost);
  night(lost, {kill: "e"});
  next(lost);
  assert.equal(lost.public.winningSide, "mafia");
  assert.deepEqual(lost.public.winnerUids, ["a"]);
});

test("나간 사람 때문에 승부가 나면 전적 없이 끝나고, 아니면 이어 간다", () => {
  const game = start(8);
  chooseMafiaTarget(game, "a", "e", false, 3000);
  excludeMafiaPlayer(game, "a", 3000);
  assert.equal(game.public.status, "playing");
  assert.equal(game.private.b.mates, undefined);
  chooseMafiaTarget(game, "b", "e", true, 3000);
  excludeMafiaPlayer(game, "b", 3000);
  assert.equal(game.public.finishReason, "insufficientPlayers");
  assert.deepEqual(game.public.winnerUids, []);
  const manual = start();
  finishMafia(manual, 4000);
  assert.equal(manual.public.winningSide, null);
  assert.equal(manual.public.revealed.a, "mafia");
});

test("RTDB를 거쳐 빈 값이 사라져도 시간만으로 끝까지 진행된다", () => {
  const drop = (value) => {
    if (Array.isArray(value)) return value.length ? value.map(drop) : undefined;
    if (value && typeof value === "object") {
      const entries = Object.entries(value).map(([key, item]) => [key, drop(item)]).filter(([, item]) => item !== undefined);
      return entries.length ? Object.fromEntries(entries) : undefined;
    }
    return value === null ? undefined : value;
  };
  let game = start(7);
  for (let step = 0; step < 60 && game.public.status === "playing"; step++) {
    if (game.public.phase === "night") {
      const mafia = ["a", "b"].filter((uid) => game.public.players[uid].status === "alive");
      const victim = ["g", "f", "e", "d", "c"].find((uid) => game.public.players[uid].status === "alive");
      mafia.forEach((uid) => chooseMafiaTarget(game, uid, victim, false, 3000));
    }
    next(game);
    game = normalizeMafia(drop(game));
  }
  assert.equal(game.public.winningSide, "mafia");
});
