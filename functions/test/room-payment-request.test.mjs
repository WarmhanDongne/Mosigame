import assert from "node:assert/strict";
import {createRequire} from "node:module";
import test from "node:test";
import {initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {requestRealtimeRoomPayment} from "../lib/room/room-signals.js";
import {CleanupDatabase} from "./fake-cleanup-database.mjs";

const adminDatabase = createRequire(import.meta.url)("firebase-admin/database");
initializeApp({projectId: "demo-room-payment"});

const roomInstanceId = "room-instance-1";
const controllerSessionId = "123e4567-e89b-42d3-a456-426614174000";

/** 대기 중인 방 하나와, 전략 윷놀이 에디션을 이미 산 사용자를 만듭니다. 보유 확인 횟수를 셉니다. */
function stub(t, ownedGames = ["strategy_yut_edition"]) {
  const database = new CleanupDatabase();
  t.mock.method(adminDatabase, "getDatabase", () => database);
  database.put("rooms/ABCDE", {
    roomInstanceId, presenceProtocol: 2, status: "waiting", controllerUid: "tablet", controllerSessionId,
    players: {friend: {role: "player", status: "active"}, gone: {role: "player", status: "left"}},
  });
  const reads = {users: 0};
  t.mock.method(getFirestore(), "collection", (name) => ({doc: () => ({
    get: async () => {
      if (name === "users") reads.users++;
      const data = {games: {accessType: "paid", storeVisible: true}, users: {ownedGames}}[name];
      return {exists: !!data, data: () => data};
    },
  })}));
  return {database, reads};
}

const ask = (uid, data = {}) => requestRealtimeRoomPayment.run({auth: {uid, token: {}}, data: {
  roomCode: "ABCDE", roomInstanceId, presenceProtocol: 2, controllerSessionId, gameId: "strategy_yut_edition", payerUid: "friend", ...data,
}});

test("방을 진행하는 태블릿이 아니면 남이 가진 게임을 알 수 없다", async (t) => {
  const {reads} = stub(t);
  await assert.rejects(ask("stranger"), {code: "permission-denied"});
  await assert.rejects(ask("tablet", {controllerSessionId: "123e4567-e89b-42d3-a456-426614174999"}), {code: "permission-denied"});
  await assert.rejects(ask("tablet", {roomInstanceId: "other"}), {code: "failed-precondition"});
  await assert.rejects(ask("tablet", {roomCode: "ZZZZZ"}), {code: "not-found"});
  assert.equal(reads.users, 0);
});

test("진행 태블릿도 이 방에 없는 사람의 보유 게임은 알 수 없다", async (t) => {
  const {reads} = stub(t);
  for (const payerUid of ["someone", "gone"]) {
    await assert.rejects(ask("tablet", {payerUid}), {code: "permission-denied"});
  }
  assert.equal(reads.users, 0);
});

test("맞는 요청은 보유 여부를 확인한 뒤 결제를 부탁한다", async (t) => {
  stub(t);
  await assert.rejects(ask("tablet"), {code: "already-exists"});
  const {database} = stub(t, []);
  const {request} = await ask("tablet");
  assert.equal(request.status, "sent");
  assert.equal(database.value("rooms/ABCDE/payRequests/friend").id, request.id);
});
