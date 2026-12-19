import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import test from 'node:test';

// #365: 결과 화면에서 퇴장해 다시 시작할 수 없는 인원이 되면 서버가 방을
// 같은 트랜잭션 안에서 대기실로 되돌리고 복귀 이유를 기록합니다.
const require = createRequire(import.meta.url);
const database = require('firebase-admin/database');
const {leaveSessionRequest} = require('../lib/game-interruption/leave-request.js');
const {removeRealtimeRoomPlayer} = require('../lib/room/realtime-room-lifecycle.js');
const {applyWaitingGameSelection} = require('../lib/room/room-seating-policy.js');
const {
  isRoomShowingResult,
  returnFinishedRoomIfInsufficient,
  ROOM_RETURN_REASON_INSUFFICIENT_PLAYERS,
} = require('../lib/room/finished-room-return.js');
const {RESTART_ROOM_RETURNED_MESSAGE} = require('../lib/common/restart-players.js');
const {game_liars_poker_start_game: startLiarsPoker} = require('../lib/liars-poker/start-game.js');
const {game_final_call_start_game: startFinalCall} = require('../lib/final-call/start-game.js');
const {game_russian_roulette_start_game: startRussianRoulette} =
  require('../lib/russian-roulette/callables.js');
const {game_eleven_start_game: startEleven} = require('../lib/eleven/callables.js');

const controllerSessionId = '11111111-1111-4111-8111-111111111111';

class RoomRef {
  constructor(gameId, playerCount) {
    this.value = {roomInstanceId: 'room-current', status: 'seating', selectedGame: gameId,
      controllerUid: 'tablet', controllerSessionId,
      controllerCurrentConnectionId: 'connection-current', controllerConnectionSeq: 1,
      connections: {tablet: {'connection-current': {roomInstanceId: 'room-current',
        connectionSeq: 1, connected: true, lastSeen: 1}}},
      players: Object.fromEntries(Array.from({length: playerCount}, (_, seatIndex) => [
        `player${seatIndex}`, {role: 'player', status: 'active', seatIndex,
          membershipId: `membership${seatIndex}`, nickname: `Player ${seatIndex}`,
          characterId: 'frog', profileImageUrl: 'https://example.com/profile.png', lastSeen: 1},
      ]))};
  }
  snapshot() { return {val: () => structuredClone(this.value)}; }
  async get() { return this.snapshot(); }
  on(event, callback) { assert.equal(event, 'value'); callback(this.snapshot()); }
  off() {}
  async transaction(update) {
    const next = update(structuredClone(this.value));
    if (next === undefined) return {committed: false, snapshot: this.snapshot()};
    this.value = structuredClone(next);
    return {committed: true, snapshot: this.snapshot()};
  }
  controllerRequest(commandId, extra = {}) {
    const context = this.value.game?.public ?? {};
    return {auth: {uid: 'tablet'}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current',
      role: 'controller', controllerSessionId, connectionId: 'connection-current', connectionSeq: 1,
      ...Object.fromEntries(['gameInstanceId', 'phaseSeq', 'turnSeq', 'dataSeq', 'resumeEpoch']
        .filter((key) => context[key] !== undefined).map((key) => [key, context[key]])),
      commandId, ...extra}};
  }
  leaveRequest(uid) {
    return {auth: {uid}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current',
      membershipId: this.value.players[uid].membershipId, operationId: `leave-${uid}`}};
  }
  kickRequest(playerUid) {
    return {auth: {uid: 'tablet'}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current',
      controllerSessionId, playerUid}};
  }
}

const games = {
  liars_poker: {start: startLiarsPoker},
  russian_roulette: {start: startRussianRoulette},
  final_call: {start: startFinalCall},
  eleven: {start: startEleven},
};

function setup(t, gameId, playerCount) {
  const ref = new RoomRef(gameId, playerCount);
  t.mock.method(database, 'getDatabase', () => ({ref: (path) => {
    assert.equal(path, 'rooms/ABCDE'); return ref;
  }}));
  return ref;
}

/** 첫 판을 시작하고, 동기화 트리거처럼 방과 게임을 결과 화면 상태로 만듭니다. */
async function resultScreenRoom(t, gameId, playerCount) {
  const ref = setup(t, gameId, playerCount);
  await games[gameId].start.run(ref.controllerRequest('first-start'));
  assert.equal(ref.value.game.public.status, 'playing');
  ref.value.game.public.status = 'finished';
  ref.value.status = 'finished';
  ref.value.finishedAt = 1;
  ref.value.retainUntil = 2;
  return ref;
}

function assertReturnedToWaiting(ref, message) {
  assert.equal(ref.value.status, 'waiting', message);
  assert.equal(ref.value.selectedGame, undefined, '선택한 게임을 지워 휴대폰이 대기실로 돌아갑니다.');
  assert.equal(ref.value.game, undefined, '이전 판 데이터를 지웁니다.');
  assert.equal(ref.value.finishedAt, undefined);
  assert.equal(ref.value.retainUntil, undefined);
  assert.equal(ref.value.lastReturnReason, ROOM_RETURN_REASON_INSUFFICIENT_PLAYERS);
}

function assertStillShowingResult(ref) {
  assert.equal(ref.value.status, 'finished');
  assert.equal(ref.value.game.public.status, 'finished');
  assert.ok(ref.value.selectedGame);
  assert.equal(ref.value.lastReturnReason, undefined);
}

const insufficientCases = [
  ['liars_poker', 2], ['russian_roulette', 2], ['final_call', 4], ['final_call', 6], ['eleven', 2],
];

for (const [gameId, playerCount] of insufficientCases) {
  test(`${gameId} ${playerCount}명 결과 화면에서 스스로 나가 인원이 부족하면 즉시 대기실로 돌아간다`, async (t) => {
    const ref = await resultScreenRoom(t, gameId, playerCount);
    await leaveSessionRequest(ref.leaveRequest('player0'));
    assert.equal(ref.value.players.player0, undefined);
    assertReturnedToWaiting(ref);
    assert.ok(ref.value.players.player1, '남은 참가자는 방에 그대로 있습니다.');
  });
}

for (const gameId of ['liars_poker', 'russian_roulette']) {
  test(`${gameId} 결과 화면에서 나가도 다시 시작 가능한 인원이면 결과 화면에 남는다`, async (t) => {
    const ref = await resultScreenRoom(t, gameId, 3);
    await leaveSessionRequest(ref.leaveRequest('player1'));
    assertStillShowingResult(ref);
  });
}

test('태블릿 강퇴로 결과 화면 인원이 부족해져도 같은 트랜잭션에서 대기실로 돌아간다', async (t) => {
  const ref = await resultScreenRoom(t, 'eleven', 2);
  await removeRealtimeRoomPlayer.run(ref.kickRequest('player1'));
  assert.equal(ref.value.players.player1, undefined);
  assertReturnedToWaiting(ref);
});

test('태블릿 강퇴 뒤에도 다시 시작 가능한 인원이면 결과 화면에 남는다', async (t) => {
  const ref = await resultScreenRoom(t, 'liars_poker', 4);
  await removeRealtimeRoomPlayer.run(ref.kickRequest('player2'));
  assertStillShowingResult(ref);
});

test('게임 중 퇴장으로 게임이 끝난 경우는 기존 인원 부족 종료 흐름에 맡긴다', async (t) => {
  const ref = setup(t, 'liars_poker', 2);
  await startLiarsPoker.run(ref.controllerRequest('first-start'));
  ref.value.status = 'playing';
  await leaveSessionRequest(ref.leaveRequest('player0'));
  assert.equal(ref.value.game.public.status, 'finished');
  assert.equal(ref.value.game.public.finishReason, 'insufficientPlayers');
  assert.equal(ref.value.status, 'playing', '태블릿이 안내 뒤 화면을 닫을 때 대기실로 돌립니다.');
  assert.equal(ref.value.lastReturnReason, undefined);
});

test('동시 처리: 퇴장이 먼저 처리되면 대기실로 바뀌고 다시 하기는 같은 이유로 거부된다', async (t) => {
  for (const gameId of Object.keys(games)) {
    const ref = await resultScreenRoom(t, gameId, gameId === 'final_call' ? 4 : 2);
    const restart = ref.controllerRequest('restart-after-leave', {restart: true});
    await leaveSessionRequest(ref.leaveRequest('player0'));
    assertReturnedToWaiting(ref, gameId);
    await assert.rejects(games[gameId].start.run(restart), (error) => {
      assert.equal(error.code, 'failed-precondition', gameId);
      assert.equal(error.message, RESTART_ROOM_RETURNED_MESSAGE, gameId);
      assert.equal(error.details?.reason, 'roomReturnedToWaiting', gameId);
      return true;
    });
    assert.equal(ref.value.game, undefined, `${gameId}: 거부된 다시 하기는 새 판을 만들지 않습니다.`);
    t.mock.restoreAll();
  }
});

test('동시 처리: 다시 하기가 먼저 처리되면 새 판이 시작되고 퇴장은 게임 중 흐름을 탄다', async (t) => {
  const ref = await resultScreenRoom(t, 'liars_poker', 3);
  await startLiarsPoker.run(ref.controllerRequest('restart-first', {restart: true}));
  assert.equal(ref.value.game.public.status, 'playing');
  await leaveSessionRequest(ref.leaveRequest('player0'));
  assert.equal(ref.value.players.player0, undefined);
  assert.equal(ref.value.game.public.players.player0.status, 'eliminated');
  assert.equal(ref.value.game.public.status, 'playing', '두 명이 남아 새 판이 계속됩니다.');
  assert.notEqual(ref.value.status, 'waiting');
  assert.equal(ref.value.lastReturnReason, undefined);
});

test('동시 처리: 다시 하기가 먼저 처리된 일레븐은 퇴장이 게임 중 인원 부족 종료가 된다', async (t) => {
  const ref = await resultScreenRoom(t, 'eleven', 2);
  await startEleven.run(ref.controllerRequest('restart-first', {restart: true}));
  ref.value.status = 'playing';
  await leaveSessionRequest(ref.leaveRequest('player0'));
  assert.equal(ref.value.game.public.status, 'finished');
  assert.equal(ref.value.game.public.finishReason, 'insufficientPlayers');
  assert.equal(ref.value.status, 'playing');
  assert.equal(ref.value.lastReturnReason, undefined);
});

test('이번 범위 밖 게임(마피아·홀덤·윷놀이)은 결과 화면 퇴장으로 대기실에 돌아가지 않는다', () => {
  for (const selectedGame of ['mafia', 'holdem', 'yut', 'strategy_yut']) {
    const room = {status: 'finished', selectedGame, game: {public: {status: 'finished'}},
      players: {player0: {role: 'player', status: 'active'}}};
    assert.equal(returnFinishedRoomIfInsufficient(room, true, 10), false, selectedGame);
    assert.equal(room.status, 'finished');
    assert.ok(room.game);
  }
});

test('결과 화면 판정은 퇴장 전 상태를 기준으로 하고 닫힌 방은 건드리지 않는다', () => {
  const finished = () => ({status: 'finished', selectedGame: 'eleven',
    game: {public: {status: 'finished'}}, players: {player0: {role: 'player', status: 'active'}}});
  assert.equal(returnFinishedRoomIfInsufficient(finished(), false, 10), false, '게임 중 퇴장으로 끝난 판');
  for (const status of ['closed', 'terminal', 'waiting', 'seating']) {
    const room = {...finished(), status};
    assert.equal(isRoomShowingResult(room), false, status);
    assert.equal(returnFinishedRoomIfInsufficient(room, true, 10), false, status);
  }
  // 동기화 트리거가 아직 방 상태를 finished로 바꾸지 않았어도 게임이 끝났으면 결과 화면입니다.
  const unsynced = {...finished(), status: 'playing'};
  assert.equal(isRoomShowingResult(unsynced), true);
  assert.equal(returnFinishedRoomIfInsufficient(unsynced, true, 10), true);
  assert.equal(unsynced.status, 'waiting');
  // 관전자와 비활성 노드는 인원으로 세지 않습니다.
  const spectators = {...finished(), players: {
    player0: {role: 'player', status: 'active'},
    watcher: {role: 'spectator', status: 'active'},
    old: {role: 'player', status: 'left'},
  }};
  assert.equal(returnFinishedRoomIfInsufficient(spectators, true, 10), true);
});

test('다음 게임을 고르면 이전 복귀 이유를 지운다', () => {
  const room = {status: 'waiting', lastReturnReason: ROOM_RETURN_REASON_INSUFFICIENT_PLAYERS};
  applyWaitingGameSelection(room, 'liars_poker');
  assert.equal(room.lastReturnReason, undefined);
  assert.equal(room.selectedGame, 'liars_poker');
});
