import assert from "node:assert/strict";
import {createRequire} from "node:module";
import test from "node:test";
import {initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {joinRealtimeRoom} from "../lib/room/realtime-room-functions.js";
import {CleanupDatabase} from "./fake-cleanup-database.mjs";

const adminDatabase = createRequire(import.meta.url)("firebase-admin/database");
initializeApp({projectId: "demo-room-character"});

const roomInstanceId = "room-instance-1";
const path = "rooms/ABCDE/players/me";

/** 대기 중인 방과, 가입을 마친 사용자 한 명을 만듭니다. */
function stub(t, user = {}) {
  const database = new CleanupDatabase();
  t.mock.method(adminDatabase, "getDatabase", () => database);
  database.put("rooms/ABCDE", {roomInstanceId, presenceProtocol: 2, status: "waiting",
    controllerUid: "tablet", controllerConnected: true, maxPlayers: 8});
  const docs = {
    userOnboarding: {status: "complete"}, users: {uid: "me", nickname: "철수", ...user},
  };
  t.mock.method(getFirestore(), "collection", (name) => ({doc: () => ({
    get: async () => ({exists: name in docs, data: () => docs[name]}),
  })}));
  return database;
}

let operation = 0;
function join(database, characterId, data = {}) {
  const player = database.value(path);
  return joinRealtimeRoom.run({auth: {uid: "me", token: {}}, data: {
    roomCode: "ABCDE", roomInstanceId, presenceProtocol: 2, nickname: "철수", characterId,
    operationId: `join-operation-${++operation}`,
    ...(player ? {membershipId: player.membershipId, expectedConnectionSeq: player.connectionSeq} : {}),
    ...data,
  }});
}
const shown = (database) => database.value(path).characterId;

test("가지지 않은 캐릭터로 와도 입장은 되고 기본 캐릭터로 보인다", async (t) => {
  for (const characterId of ["pudding", "eiffel"]) {
    const database = stub(t);
    assert.equal((await join(database, characterId)).success, true);
    assert.equal(shown(database), "cat");
  }
});

test("도전과제로 얻었거나 산 캐릭터는 그대로 쓴다", async (t) => {
  for (const [characterId, user] of [
    ["pudding", {unlockedCharacters: ["pudding"]}], ["eiffel", {ownedCharacters: ["eiffel"]}],
  ]) {
    const database = stub(t, user);
    await join(database, characterId);
    assert.equal(shown(database), characterId);
  }
});

test("기본 캐릭터와 예전 앱의 캐릭터는 보유 확인 없이 쓴다", async (t) => {
  for (const characterId of ["owl", "burger"]) {
    const database = stub(t);
    await join(database, characterId);
    assert.equal(shown(database), characterId);
  }
});

test("방 안에서도 가지지 않은 캐릭터로 바꿀 수 없다", async (t) => {
  const database = stub(t, {unlockedCharacters: ["pudding"]});
  await join(database, "owl");
  await join(database, "eiffel", {profileUpdate: true});
  assert.equal(shown(database), "owl");
  await join(database, "pudding", {profileUpdate: true});
  assert.equal(shown(database), "pudding");
});

test("다시 연결할 때는 쓰던 캐릭터를 유지한다", async (t) => {
  const database = stub(t, {unlockedCharacters: ["pudding"]});
  await join(database, "pudding");
  const result = await join(database, "cat", {preserveProfile: true});
  assert.equal(result.reconnected, true);
  assert.equal(shown(database), "pudding");
});

test("같은 입장 요청을 되풀이해도 결과가 같다", async (t) => {
  const database = stub(t);
  const request = {operationId: "join-operation-replay"};
  const first = await join(database, "eiffel", request);
  const again = await join(database, "eiffel",
    {...request, membershipId: undefined, expectedConnectionSeq: undefined});
  assert.ok(first.membershipId && first.connectionId);
  assert.equal(again.membershipId, first.membershipId);
  assert.equal(again.connectionId, first.connectionId);
  assert.equal(shown(database), "cat");
});

test("방에는 생일 날짜 대신 오늘이 생일인지만 남긴다", async (t) => {
  const today = new Date(Date.now() + 9 * 60 * 60 * 1000);
  const birthday = {month: today.getUTCMonth() + 1, day: today.getUTCDate()};
  const database = stub(t, {birthday});
  await join(database, "cat");
  assert.equal(database.value(path).birthday, true);
  const other = stub(t, {birthday: {month: birthday.month % 12 + 1, day: 1}});
  await join(other, "cat");
  assert.equal("birthday" in other.value(path), false);
});
