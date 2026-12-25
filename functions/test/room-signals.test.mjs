import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {applySeatSignal, openPayRequest, updatePayRequest} from "../lib/room/room-signals.js";
import {openedGameIds, releaseNoticeText} from "../lib/notifications/release-notices.js";

const room = (status) => ({status, players: {a: {role: "player", status: "active"}, b: {status: "active"}, left: {status: "left"}}});

test("a seat signal needs an active player while seating and has a short cooldown", () => {
  const seating = room("seating");
  assert.equal(applySeatSignal(seating, "a", 5000), true);
  assert.equal(applySeatSignal(seating, "a", 5500), false);
  assert.equal(applySeatSignal(seating, "b", 5500), true);
  assert.deepEqual(seating.seatSignals, {a: 5000, b: 5500});
  assert.throws(() => applySeatSignal(seating, "left", 1), {code: "permission-denied"});
  assert.throws(() => applySeatSignal(room("playing"), "a", 1), {code: "failed-precondition"});
});

test("a pay request moves forward only, and a new one replaces an unanswered one", () => {
  const waiting = room("waiting");
  openPayRequest(waiting, {id: "1", gameId: "strategy_yut_edition", payerUid: "a", now: 0});
  openPayRequest(waiting, {id: "2", gameId: "strategy_yut_edition", payerUid: "b", now: 10});
  assert.equal(waiting.payRequests.a.status, "canceled");
  assert.throws(() => updatePayRequest(waiting, {id: "1", payerUid: "a", status: "paying", now: 11}), {code: "failed-precondition"});
  updatePayRequest(waiting, {id: "2", payerUid: "b", status: "paying", now: 12});
  assert.throws(() => openPayRequest(waiting, {id: "3", gameId: "strategy_yut_edition", payerUid: "a", now: 13}), {code: "failed-precondition"});
  updatePayRequest(waiting, {id: "2", payerUid: "b", status: "declined", now: 14});
  assert.throws(() => updatePayRequest(waiting, {id: "2", payerUid: "b", status: "done", now: 15}), {code: "failed-precondition"});
  assert.throws(() => updatePayRequest(waiting, {id: "x", payerUid: "b", status: "done", now: 15}), {code: "not-found"});
  assert.throws(() => openPayRequest(waiting, {id: "4", gameId: "strategy_yut_edition", payerUid: "left", now: 16}), {code: "permission-denied"});
  openPayRequest(waiting, {id: "5", gameId: "strategy_yut_edition", payerUid: "a", now: 20});
  assert.throws(() => updatePayRequest(waiting, {id: "5", payerUid: "a", status: "paying", now: 20 + 180_000}), {code: "failed-precondition"});
});

test("release notices go out only when a closed game opens", () => {
  const change = (id, was, enabled) => ({id, enabled, expected: {enabled: was}});
  assert.deepEqual(openedGameIds([change("yut", false, true), change("strategy_yut_edition", true, true), change("eleven", true, false)]), ["yut"]);
  const game = {name: "윷놀이", localizedNames: {en: "Yut"}};
  assert.match(releaseNoticeText(game, "korean").body, /윷놀이/);
  assert.match(releaseNoticeText(game, "english").body, /^Yut /);
  assert.match(releaseNoticeText(game, "simplifiedChinese").body, /윷놀이/);
});

test("clients can never write signals, requests or results", () => {
  const rules = JSON.parse(readFileSync(new URL("../../database.rules.json", import.meta.url), "utf8")).rules.rooms.$roomCode;
  for (const key of ["seatSignals", "payRequests", "lastResult", "gameUsage"]) assert.equal(rules[key][".write"], false);
  assert.equal(rules.lastResult[".read"], false);
  assert.equal(rules.gameUsage[".read"], false);
  assert.match(rules.payRequests.$payerUid[".read"], /auth\.uid == \$payerUid/);
});
