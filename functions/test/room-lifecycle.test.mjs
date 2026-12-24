import assert from "node:assert/strict";
import test from "node:test";

import {
  assertControllerSession,
  createControllerSessionId,
} from "../lib/room/controller-session.js";
import {
  activeGroupUids,
  collectGroupOwnedGameIds,
  deletedRoomReservationPath,
  isGameAccessibleToGroup,
  mergeCleanupCandidateRoomCodes,
  shouldDeleteRoom,
  synchronizeRoomGameStatus,
} from "../lib/room/realtime-room-lifecycle.js";
import {decideRoomJoin} from "../lib/room/room-join-policy.js";
import {
  applyWaitingGameSelection,
  decideRoomSeating,
  resolveRoomPlayerRange,
} from "../lib/room/room-seating-policy.js";
import {runPrimedTransaction} from "../lib/room/room-transaction.js";
import {
  ABANDONED_PLAYING_RETENTION_MS,
  ABANDONED_ROOM_RETENTION_MS,
  FINISHED_ROOM_RETENTION_MS,
} from "../lib/room/cleanup-signal.js";

function currentPresenceRoom(status, {controllerConnected, playerConnected, lastSeen}) {
  return {
    status,
    presenceProtocol: 2,
    roomInstanceId: "room-current",
    allocationGeneration: 1,
    controllerUid: "tablet",
    controllerCurrentConnectionId: "controller-connection",
    controllerConnectionSeq: 1,
    players: {
      phone: {
        status: "active",
        role: "player",
        membershipId: "membership-current",
        currentConnectionId: "player-connection",
        connectionSeq: 1,
      },
    },
    connections: {
      tablet: {
        "controller-connection": {
          roomInstanceId: "room-current",
          connectionSeq: 1,
          connected: controllerConnected,
          lastSeen,
        },
      },
      phone: {
        "player-connection": {
          roomInstanceId: "room-current",
          membershipId: "membership-current",
          connectionSeq: 1,
          connected: playerConnected,
          lastSeen,
        },
      },
    },
  };
}

test("늦은 finished 이벤트는 정리된 대기실이나 삭제된 방을 되살리지 않는다", () => {
  const waiting = {status: "waiting", players: {a: {status: "active"}}};
  assert.equal(synchronizeRoomGameStatus(waiting, "finished", 1000), undefined);
  assert.equal(waiting.status, "waiting");
  assert.equal(synchronizeRoomGameStatus(null, "finished", 1000), undefined);
  const closed = {status: "closed", game: {public: {status: "finished"}}};
  assert.equal(synchronizeRoomGameStatus(closed, "finished", 1000), undefined);
});

test("게임 상태 미러는 최신 상태만 반영하며 이전 보존 기한을 다음 게임에 넘기지 않는다", () => {
  const room = {status: "finished", retainUntil: 5000, cleanupAt: 5000,
    game: {public: {status: "playing"}}};
  assert.equal(synchronizeRoomGameStatus(room, "finished", 1000), undefined);
  synchronizeRoomGameStatus(room, "playing", 1000);
  assert.equal(room.status, "playing");
  assert.equal(room.cleanupAt, undefined);
  room.game.public.status = "finished";
  synchronizeRoomGameStatus(room, "finished", 2000);
  const retainUntil = room.retainUntil;
  assert.equal(synchronizeRoomGameStatus(room, "finished", 3000), undefined);
  assert.equal(room.retainUntil, retainUntil);
});

test("자동 복구는 대기실 퇴장 뒤 새 참가자를 만들지 않는다", () => {
  for (const roomStatus of ["waiting", "seating", "playing"]) {
    assert.equal(decideRoomJoin({
      roomStatus, playerExists: false, reconnectOnly: true,
    }), "inactive-player");
    assert.equal(decideRoomJoin({
      roomStatus, playerExists: true, playerStatus: "active", reconnectOnly: true,
    }), "reconnect");
  }
  assert.equal(decideRoomJoin({roomStatus: "waiting", playerExists: false}), "new-player");
});

test("controller UID와 현재 session이 모두 맞아야 진행 명령을 허용한다", () => {
  const sessionId = createControllerSessionId();
  const room = {controllerUid: "tablet", controllerSessionId: sessionId};

  assert.equal(assertControllerSession(room, "tablet", sessionId), sessionId);
  assert.throws(() => assertControllerSession(room, "tablet", createControllerSessionId()));
  assert.throws(() => assertControllerSession(room, "old-tablet", sessionId));
});

test("대기 방은 호스트와 참가자 모두 30분 미접속일 때만 정리한다", () => {
  const now = 10_000_000;
  assert.equal(shouldDeleteRoom(currentPresenceRoom("waiting", {
    controllerConnected: false, playerConnected: true,
    lastSeen: now - ABANDONED_ROOM_RETENTION_MS,
  }), now), false);
  assert.equal(shouldDeleteRoom(currentPresenceRoom("waiting", {
    controllerConnected: false, playerConnected: false,
    lastSeen: now - ABANDONED_ROOM_RETENTION_MS + 1,
  }), now), false);
  assert.equal(shouldDeleteRoom(currentPresenceRoom("waiting", {
    controllerConnected: false, playerConnected: false,
    lastSeen: now - ABANDONED_ROOM_RETENTION_MS,
  }), now), true);
  assert.equal(shouldDeleteRoom({status: "waiting"}, now), false,
    "불완전한 구형 presence를 삭제 근거로 사용하지 않습니다");
});

test("자리 배치 방은 호스트가 30분 미접속이면 참가자가 남아 있어도 정리한다", () => {
  const now = 2_000_000;
  assert.equal(shouldDeleteRoom(currentPresenceRoom("seating", {
    controllerConnected: false, playerConnected: true,
    lastSeen: now - ABANDONED_ROOM_RETENTION_MS,
  }), now), true);
  assert.equal(shouldDeleteRoom(currentPresenceRoom("seating", {
    controllerConnected: true, playerConnected: false,
    lastSeen: 1,
  }), now), false);
});

test("진행 중인 방은 전원 미접속 2시간 전에는 정리하지 않는다", () => {
  const now = 10_000_000;
  assert.equal(shouldDeleteRoom(currentPresenceRoom("playing", {
    controllerConnected: false, playerConnected: false,
    lastSeen: now - ABANDONED_PLAYING_RETENTION_MS + 1,
  }), now), false);
  assert.equal(shouldDeleteRoom(currentPresenceRoom("playing", {
    controllerConnected: false, playerConnected: false,
    lastSeen: now - ABANDONED_PLAYING_RETENTION_MS,
  }), now), true);
  assert.equal(shouldDeleteRoom(currentPresenceRoom("playing", {
    controllerConnected: false, playerConnected: true, lastSeen: 1,
  }), now), false);
});

test("finished 방은 전원 미접속 뒤 15분이 지나야 정리한다", () => {
  const now = 1_000_000;
  const connected = currentPresenceRoom("finished", {
    controllerConnected: true, playerConnected: false,
    lastSeen: now - FINISHED_ROOM_RETENTION_MS,
  });
  connected.retainUntil = now;
  assert.equal(shouldDeleteRoom(connected, now), false);
  const disconnected = currentPresenceRoom("finished", {
    controllerConnected: false, playerConnected: false,
    lastSeen: now - FINISHED_ROOM_RETENTION_MS,
  });
  disconnected.retainUntil = now;
  assert.equal(shouldDeleteRoom(disconnected, now), true);
  disconnected.retainUntil = now + 1;
  assert.equal(shouldDeleteRoom(disconnected, now), false);
  assert.equal(shouldDeleteRoom({status: "finished", retainUntil: 1}, now), false,
    "현재 연결을 확인할 수 없는 방은 보수적으로 보존합니다");
});

test("cleanupAt 후보는 lastSeen 쿼리의 500개 정체와 별도로 포함한다", () => {
  const staleBlockers = Array.from(
    {length: 500},
    (_, index) => `legacy-${index}`,
  );
  const candidates = mergeCleanupCandidateRoomCodes(
    ["expired-cleanup-room"],
    staleBlockers,
  );

  assert.equal(candidates[0], "expired-cleanup-room");
  assert.equal(candidates.length, 501);
  assert.equal(
    mergeCleanupCandidateRoomCodes(["same"], ["same", "next"]).length,
    2,
  );
});

test("중복 Scheduler 평가는 이미 삭제된 방을 다시 변경하지 않는다", () => {
  const now = 2_000_000;
  let storedRoom = {
    status: "closed",
    cleanupAt: now - 1,
    controllerPresence: {lastSeen: now - 10 * 60_000},
  };
  let deleteCount = 0;
  for (let run = 0; run < 2; run += 1) {
    if (storedRoom && shouldDeleteRoom(storedRoom, now)) {
      storedRoom = null;
      deleteCount += 1;
    }
  }
  assert.equal(deleteCount, 1);
  assert.equal(storedRoom, null);
});

test("무료 게임은 항상 허용하고 유료 게임은 그룹 보유자에게만 허용한다", () => {
  assert.equal(isGameAccessibleToGroup(undefined, "mafia", []), true);
  assert.equal(isGameAccessibleToGroup("free", "final_call", []), true);
  for (const gameId of ["liars_poker", "final_call"]) {
    assert.equal(isGameAccessibleToGroup("paid", gameId, []), true);
  }
  // 홀덤은 기본 무료 게임 목록에서 빠졌으므로 카탈로그 accessType을 따릅니다.
  assert.equal(isGameAccessibleToGroup("paid", "holdem", []), false);
  assert.equal(isGameAccessibleToGroup("free", "holdem", []), true);
  assert.equal(
    isGameAccessibleToGroup("paid", "paid_game", [[], ["paid_game"]]),
    true,
  );
  assert.equal(
    isGameAccessibleToGroup("paid", "paid_game", [["another_game"]]),
    false,
  );
});

test("그룹에는 들어와 있는 참가자만 있고 태블릿은 없다", () => {
  assert.deepEqual(activeGroupUids({
    controllerUid: "tablet",
    players: {
      one: {role: "player", status: "active"}, two: {},
      left: {role: "player", status: "left"}, watcher: {role: "spectator", status: "active"},
    },
  }), ["one", "two"]);
  assert.deepEqual(activeGroupUids({controllerUid: "tablet"}), []);
  // 한 계정으로 태블릿을 열고 휴대폰으로 참가했으면 참가자로 셉니다.
  assert.deepEqual(activeGroupUids({controllerUid: "one", players: {one: {}}}), ["one"]);
});

test("그룹 보유 게임 ID는 문자열만 중복 없이 합친다", () => {
  assert.deepEqual(
    collectGroupOwnedGameIds([
      ["mafia", "paid_game", "mafia"],
      null,
      ["final_call", 3, ""],
    ]),
    ["mafia", "paid_game", "final_call"],
  );
});

test("삭제된 방의 생성 예약 경로는 안전한 식별자만 허용한다", () => {
  assert.equal(
    deletedRoomReservationPath({
      controllerUid: "controller_1",
      creationOperationId: "operation-123",
    }),
    "roomCreateRequests/controller_1/operation-123",
  );
  assert.equal(deletedRoomReservationPath({controllerUid: "controller_1"}), null);
  assert.equal(
    deletedRoomReservationPath({
      controllerUid: "../controller",
      creationOperationId: "operation-123",
    }),
    null,
  );
});

test("신규 참가자는 waiting에서만 허용한다", () => {
  assert.equal(decideRoomJoin({roomStatus: "waiting", playerExists: false}), "new-player");
  assert.equal(
    decideRoomJoin({
      roomStatus: "waiting",
      gameStatus: "finished",
      playerExists: false,
    }),
    "new-player",
  );
  assert.equal(decideRoomJoin({roomStatus: "seating", playerExists: false}), "game-preparing");
  assert.equal(decideRoomJoin({roomStatus: "playing", playerExists: false}), "game-preparing");
  assert.equal(decideRoomJoin({roomStatus: "closed", playerExists: false}), "room-closed");
  assert.equal(decideRoomJoin({roomStatus: "finished", playerExists: false}), "room-finished");
});

test("기존 active UID는 seating과 playing에서도 재접속할 수 있다", () => {
  assert.equal(
    decideRoomJoin({
      roomStatus: "waiting",
      gameStatus: "finished",
      playerExists: true,
      playerStatus: "active",
    }),
    "reconnect",
  );
  assert.equal(
    decideRoomJoin({
      roomStatus: "seating",
      playerExists: true,
      playerStatus: "active",
    }),
    "reconnect",
  );
  assert.equal(
    decideRoomJoin({
      roomStatus: "playing",
      gameStatus: "playing",
      playerExists: true,
      playerStatus: "active",
    }),
    "reconnect",
  );
  assert.equal(
    decideRoomJoin({
      roomStatus: "seating",
      playerExists: true,
      playerStatus: "inactive",
    }),
    "inactive-player",
  );
});

test("게임 선택 변경은 이전 종료 게임 데이터를 제거하고 waiting으로 전환한다", () => {
  const room = {
    status: "finished",
    selectedGame: "liars_poker",
    game: {public: {status: "finished"}},
    finishedAt: 100,
    retainUntil: 200,
  };

  applyWaitingGameSelection(room, "mafia");
  assert.deepEqual(room, {status: "waiting", selectedGame: "mafia"});

  applyWaitingGameSelection(room, null);
  assert.deepEqual(room, {status: "waiting"});
});

test("waiting 방의 선택 게임과 인원이 유효할 때만 seating을 시작한다", () => {
  const validState = {
    roomStatus: "waiting",
    selectedGame: "mafia",
    expectedGame: "mafia",
    activePlayerCount: 4,
    minPlayers: 4,
    maxPlayers: 8,
  };

  assert.equal(decideRoomSeating(validState), "begin");
  assert.equal(
    decideRoomSeating({...validState, activePlayerCount: 3}),
    "invalid-player-count",
  );
  assert.equal(
    decideRoomSeating({...validState, activePlayerCount: 9}),
    "invalid-player-count",
  );
});

test("자리 배치 시작과 경합한 상태·게임 변경을 거부한다", () => {
  const validState = {
    roomStatus: "waiting",
    selectedGame: "mafia",
    expectedGame: "mafia",
    activePlayerCount: 4,
    minPlayers: 4,
    maxPlayers: 8,
  };

  assert.equal(
    decideRoomSeating({...validState, roomStatus: "playing"}),
    "invalid-status",
  );
  assert.equal(
    decideRoomSeating({...validState, gameStatus: "playing"}),
    "invalid-status",
  );
  assert.equal(
    decideRoomSeating({...validState, selectedGame: "final_call"}),
    "game-changed",
  );
  assert.equal(
    decideRoomSeating({...validState, roomStatus: "seating"}),
    "already-seating",
  );
});

test("RTDB 트랜잭션은 첫 서버 값을 받은 뒤 실행하고 리스너를 해제한다", async () => {
  const calls = [];
  let emitValue;
  const expectedResult = {committed: true, snapshot: {val: () => ({})}};
  const ref = {
    on(event, listener) {
      calls.push(`on:${event}`);
      emitValue = listener;
    },
    off(event, listener) {
      calls.push(`off:${event}:${listener === emitValue}`);
    },
    async transaction(update) {
      calls.push("transaction");
      assert.deepEqual(update({status: "waiting"}), {status: "seating"});
      return expectedResult;
    },
  };

  const pending = runPrimedTransaction(ref, (room) => ({
    ...room,
    status: "seating",
  }));
  await Promise.resolve();
  assert.deepEqual(calls, ["on:value"]);

  emitValue({val: () => ({status: "waiting"})});
  assert.equal(await pending, expectedResult);
  assert.deepEqual(calls, ["on:value", "transaction", "off:value:true"]);
});


test("파이널콜 자리 배치는 이전 카탈로그에서도 4·6인만 허용한다", () => {
  const state = {roomStatus: "waiting", selectedGame: "final_call",
    expectedGame: "final_call", minPlayers: 4, maxPlayers: 4};
  for (const count of [4, 6]) {
    assert.equal(decideRoomSeating({...state, activePlayerCount: count}), "begin");
  }
  for (const count of [2, 3, 5, 7, 8]) {
    assert.equal(decideRoomSeating({...state, activePlayerCount: count}), "invalid-player-count");
  }
});

test("일반 윷놀이는 오래된 카탈로그 값이 4명이어도 2~4명으로 자리 배치한다", () => {
  const range = resolveRoomPlayerRange("yut", 4, 4);
  assert.deepEqual(range, {minPlayers: 2, maxPlayers: 4});
  const state = {
    roomStatus: "waiting",
    selectedGame: "yut",
    expectedGame: "yut",
    ...range,
  };
  for (const count of [2, 3, 4]) {
    assert.equal(decideRoomSeating({...state, activePlayerCount: count}), "begin");
  }
  for (const count of [1, 5]) {
    assert.equal(decideRoomSeating({...state, activePlayerCount: count}), "invalid-player-count");
  }
});

test("오래된 12명 카탈로그도 현재 방 상한 8명으로 자리 배치한다", () => {
  assert.deepEqual(
    resolveRoomPlayerRange("mafia", 4, 12),
    {minPlayers: 4, maxPlayers: 8},
  );
});
