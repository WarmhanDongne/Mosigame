import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import test from 'node:test';

// #364: 결과 화면에서 참가자가 나간 뒤 다시 하기.
// 실제 퇴장 함수(leaveSessionRequest)로 각 자리를 내보낸 뒤 실제 다시 하기
// callable을 실행해, 자리 번호 재매김과 인원 판정을 확인합니다.
const require = createRequire(import.meta.url);
const database = require('firebase-admin/database');
const {leaveSessionRequest} = require('../lib/game-interruption/leave-request.js');
const {game_liars_poker_start_game: startLiarsPoker} = require('../lib/liars-poker/start-game.js');
const {game_final_call_start_game: startFinalCall} = require('../lib/final-call/start-game.js');
const {game_russian_roulette_start_game: startRussianRoulette} =
  require('../lib/russian-roulette/callables.js');
const {game_eleven_start_game: startEleven} = require('../lib/eleven/callables.js');
const {
  canRestartWithPlayerCount,
  compactSeatIndexes,
  hasRestartPlayerPolicy,
  RESTART_INSUFFICIENT_PLAYERS_MESSAGE,
  RESTART_ROOM_RETURNED_MESSAGE,
} = require('../lib/common/restart-players.js');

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
    const membershipId = this.value.players[uid].membershipId;
    return {auth: {uid}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current',
      membershipId, operationId: `leave-${uid}`}};
  }
}

const games = [
  {id: 'liars_poker', start: startLiarsPoker, playerCount: 5, minimum: 2},
  {id: 'russian_roulette', start: startRussianRoulette, playerCount: 5, minimum: 2},
  {id: 'final_call', start: startFinalCall, playerCount: 6, minimum: 4},
  {id: 'eleven', start: startEleven, playerCount: 2, minimum: 2},
];

function setup(t, gameId, playerCount) {
  const ref = new RoomRef(gameId, playerCount);
  t.mock.method(database, 'getDatabase', () => ({ref: (path) => {
    assert.equal(path, 'rooms/ABCDE'); return ref;
  }}));
  return ref;
}

/** 자리 배치에서 첫 판을 시작하고 결과 화면(finished) 상태로 만듭니다. */
async function resultScreenRoom(t, game) {
  const ref = setup(t, game.id, game.playerCount);
  await game.start.run(ref.controllerRequest('first-start'));
  assert.equal(ref.value.game.public.status, 'playing');
  ref.value.game.public.status = 'finished';
  ref.value.status = 'finished';
  return ref;
}

function restartRequest(ref) {
  return ref.controllerRequest('restart-operation', {restart: true});
}

function gameSeats(ref) {
  return Object.values(ref.value.game.public.players)
    .sort((left, right) => left.seatIndex - right.seatIndex)
    .map((player) => [player.uid, player.seatIndex]);
}

test('다시 시작 가능 인원 표가 이슈의 게임별 인원과 같다', () => {
  const allowed = (id) => Array.from({length: 10}, (_, count) => count)
    .filter((count) => canRestartWithPlayerCount(id, count));
  assert.deepEqual(allowed('liars_poker'), [2, 3, 4, 5, 6]);
  assert.deepEqual(allowed('russian_roulette'), [2, 3, 4, 5, 6, 7, 8]);
  assert.deepEqual(allowed('eleven'), [2]);
  assert.deepEqual(allowed('final_call'), [4, 6]);
  for (const id of ['yut', 'strategy_yut', 'strategy_yut_edition', undefined]) {
    assert.equal(hasRestartPlayerPolicy(id), false, `${id}는 이번 범위가 아닙니다.`);
  }
  assert.throws(() => canRestartWithPlayerCount('yut', 4));
});

test('자리 번호 재매김은 앉은 순서를 유지하고 입력을 바꾸지 않는다', () => {
  const input = [
    {uid: 'd', seatIndex: 4}, {uid: 'a', seatIndex: 0},
    {uid: 'c', seatIndex: 3}, {uid: 'b', seatIndex: 2},
  ];
  const before = structuredClone(input);
  assert.deepEqual(compactSeatIndexes(input).map(({uid, seatIndex}) => [uid, seatIndex]),
    [['a', 0], ['b', 1], ['c', 2], ['d', 3]]);
  assert.deepEqual(input, before);
});

for (const game of games.filter((entry) => entry.id !== 'eleven')) {
  for (let leavingSeat = 0; leavingSeat < game.playerCount; leavingSeat += 1) {
    const remaining = game.playerCount - 1;
    const restartable = canRestartWithPlayerCount(game.id, remaining);
    test(`${game.id} ${game.playerCount}명 결과 화면에서 ${leavingSeat}번 자리 퇴장 → ` +
      `${restartable ? '다시 하기 성공' : '대기실 복귀로 거부'}`, async (t) => {
      const ref = await resultScreenRoom(t, game);
      const leaver = `player${leavingSeat}`;
      await leaveSessionRequest(ref.leaveRequest(leaver));
      assert.equal(ref.value.players[leaver], undefined);

      if (!restartable) {
        // #365: 다시 시작할 수 없는 인원이 되면 퇴장 시점에 방이 대기실로 돌아가므로
        // 뒤따른 다시 하기는 대기실 복귀 이유로 거부됩니다.
        assert.equal(ref.value.status, 'waiting');
        await assert.rejects(game.start.run(restartRequest(ref)), (error) => {
          assert.equal(error.code, 'failed-precondition');
          assert.equal(error.message, RESTART_ROOM_RETURNED_MESSAGE);
          return true;
        });
        assert.equal(ref.value.game, undefined, '거부되면 새 판을 만들지 않습니다.');
        return;
      }

      await game.start.run(restartRequest(ref));
      assert.equal(ref.value.game.public.status, 'playing');
      const expected = Array.from({length: game.playerCount}, (_, seat) => `player${seat}`)
        .filter((uid) => uid !== leaver)
        .map((uid, seatIndex) => [uid, seatIndex]);
      assert.deepEqual(gameSeats(ref), expected, '앉은 순서를 유지한 채 0부터 다시 매깁니다.');
    });
  }
}

test('final_call 6명 중 두 명이 나가 4명이 남으면 팀을 새 자리로 다시 짠다', async (t) => {
  // 게임 중 한 명이 나가 인원 부족으로 끝난 뒤(5명), 결과 화면에서 한 명이 더 나가 4명이 남습니다.
  const ref = setup(t, 'final_call', 6);
  await startFinalCall.run(ref.controllerRequest('first-start'));
  ref.value.status = 'playing';
  await leaveSessionRequest(ref.leaveRequest('player1'));
  assert.equal(ref.value.game.public.finishReason, 'insufficientPlayers');
  ref.value.status = 'finished';
  await leaveSessionRequest(ref.leaveRequest('player4'));
  assert.equal(ref.value.status, 'finished', '4명은 다시 시작 가능 인원이라 결과 화면에 남습니다.');
  const game = games.find((entry) => entry.id === 'final_call');
  await game.start.run(restartRequest(ref));
  assert.deepEqual(gameSeats(ref),
    [['player0', 0], ['player2', 1], ['player3', 2], ['player5', 3]]);
  const team = (uid) => ref.value.game.public.players[uid].team;
  // 4인 팀은 마주 보는 자리(0·2, 1·3)입니다.
  assert.equal(team('player0'), team('player3'));
  assert.equal(team('player2'), team('player5'));
  assert.notEqual(team('player0'), team('player2'));
});

test('eleven 결과 화면에서 어느 자리가 나가도 다시 하기가 거부된다', async (t) => {
  const game = games.find((entry) => entry.id === 'eleven');
  for (const leaver of ['player0', 'player1']) {
    const ref = await resultScreenRoom(t, game);
    await leaveSessionRequest(ref.leaveRequest(leaver));
    await assert.rejects(game.start.run(restartRequest(ref)), (error) => {
      assert.equal(error.code, 'failed-precondition');
      assert.equal(error.message, RESTART_ROOM_RETURNED_MESSAGE);
      return true;
    });
    t.mock.restoreAll();
  }
});

// 게임 중 퇴장으로 판이 끝난 방은 대기실로 돌아가지 않으므로(기존 종료 흐름),
// 그 결과 화면에서 다시 하기를 누르면 인원 판정이 새 메시지로 거부합니다.
for (const [gameId, start, playerCount] of [
  ['liars_poker', startLiarsPoker, 2],
  ['russian_roulette', startRussianRoulette, 2],
  ['final_call', startFinalCall, 4],
  ['eleven', startEleven, 2],
]) {
  test(`${gameId} 게임 중 퇴장으로 끝난 판에서 다시 하기는 인원 부족 메시지로 거부된다`, async (t) => {
    const ref = setup(t, gameId, playerCount);
    await start.run(ref.controllerRequest('first-start'));
    ref.value.status = 'playing';
    await leaveSessionRequest(ref.leaveRequest('player0'));
    assert.equal(ref.value.game.public.status, 'finished');
    assert.equal(ref.value.status, 'playing');
    await assert.rejects(start.run(restartRequest(ref)), (error) => {
      assert.equal(error.code, 'failed-precondition');
      assert.equal(error.message, RESTART_INSUFFICIENT_PLAYERS_MESSAGE);
      assert.equal(error.details?.reason, 'insufficientPlayers');
      return true;
    });
    assert.equal(ref.value.game.public.status, 'finished', '거부되면 결과 상태가 그대로입니다.');
  });
}

test('아무도 나가지 않은 다시 하기는 자리 번호를 그대로 유지한다', async (t) => {
  for (const game of games) {
    const ref = await resultScreenRoom(t, game);
    await game.start.run(restartRequest(ref));
    assert.deepEqual(gameSeats(ref),
      Array.from({length: game.playerCount}, (_, seat) => [`player${seat}`, seat]), game.id);
    t.mock.restoreAll();
  }
});

test('자리 배치에서 시작하는 첫 판은 자리 번호 빈틈을 고치지 않고 기존처럼 거부한다', async (t) => {
  const ref = setup(t, 'liars_poker', 4);
  ref.value.players.player3.seatIndex = 5;
  await assert.rejects(startLiarsPoker.run(ref.controllerRequest('first-start')), (error) => {
    assert.equal(error.code, 'failed-precondition');
    assert.notEqual(error.message, RESTART_INSUFFICIENT_PLAYERS_MESSAGE);
    return true;
  });
});
