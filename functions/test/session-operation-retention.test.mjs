import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import test from 'node:test';
import {runGameCommandTransaction} from '../lib/game-interruption/game-command-transaction.js';
import {FINISHED_GAME_OPERATION_RETENTION_MS, pruneFinishedGameOperations} from '../lib/room/session-contract.js';

// 한 방에서 여러 판을 하면 요청 기록이 계속 쌓여 방 전체를 읽는 함수가 느려집니다.
// 새 판을 시작할 때 끝난 판의 기록만 지우고, 지운 요청이 다시 와도 실행하지 않아야 합니다.
const require = createRequire(import.meta.url);
const adminDatabase = require('firebase-admin/database');
const session = '11111111-1111-4111-8111-111111111111';
const HOUR = 60 * 60 * 1000;

function room() {
  return {roomInstanceId: 'room-current', controllerUid: 'tablet', controllerSessionId: session, status: 'playing',
    controllerCurrentConnectionId: 'connection-current', controllerConnectionSeq: 1,
    connections: {tablet: {'connection-current': {roomInstanceId: 'room-current', connectionSeq: 1,
      connected: true, lastSeen: 1}}}, players: {},
    game: {public: {gameType: 'eleven', gameInstanceId: 'game-first', phaseSeq: 1, turnSeq: 1, dataSeq: 1,
      resumeEpoch: 0, phase: 'playing', startedAt: 1, status: 'playing', revision: 1, updatedAt: 1,
      turnDeadlineAt: 10000, players: {}}, private: {}, server: {}}};
}
class Ref {
  constructor(value) { this.value = value; }
  on(_event, callback) { callback({val: () => this.value}); }
  off() {}
  async transaction(update) {
    const next = update(structuredClone(this.value));
    if (next === undefined) return {committed: false, snapshot: {val: () => this.value}};
    this.value = next;
    return {committed: true, snapshot: {val: () => this.value}};
  }
}
function request(commandId, game, extra = {}) {
  const {gameInstanceId, phaseSeq, turnSeq} = game;
  return {auth: {uid: 'tablet'}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current', role: 'controller',
    controllerSessionId: session, connectionId: 'connection-current', connectionSeq: 1, commandId,
    gameInstanceId, phaseSeq, turnSeq, ...extra}};
}
const act = (raw) => { raw.game.public.revision += 1; return raw; };
const start = (raw) => { raw.game = structuredClone(room().game); raw.game.public.startedAt += 1; return raw; };
const age = (ref, ms) => Object.values(ref.value.sessionOperations).forEach((entry) => { entry.appliedAt -= ms; });

test('새 판을 시작하면 끝난 판의 게임 요청만 지우고 다시 보내도 실행하지 않는다', async () => {
  const ref = new Ref(room());
  const first = structuredClone(ref.value.game.public);
  await runGameCommandTransaction(ref, request('command-first-act', first), 'game_eleven_act', act);
  const played = structuredClone(ref.value.game.public);
  await runGameCommandTransaction(ref, request('command-first-end', played), 'game_eleven_end_game', act);
  assert.equal(ref.value.sessionOperations['command-first-act'].gameInstanceId, 'game-first');
  assert.equal(ref.value.sessionOperations['command-first-end'].gameInstanceId, undefined);
  // 이 기능 전에 남은 기록에는 판 번호가 없습니다.
  ref.value.sessionOperations['command-legacy'] = {uid: 'tablet', kind: 'game_eleven_act', fingerprint: 'x',
    result: {status: 'applied'}, appliedAt: Date.now()};
  age(ref, HOUR);

  const restart = request('command-restart-1', first);
  await runGameCommandTransaction(ref, restart, 'game_eleven_start_game', start);
  assert.deepEqual(Object.keys(ref.value.sessionOperations).sort(),
    ['command-first-end', 'command-legacy', 'command-restart-1']);

  const before = structuredClone(ref.value);
  await assert.rejects(runGameCommandTransaction(ref, request('command-first-act', first), 'game_eleven_act',
    () => assert.fail('끝난 판의 요청을 실행했습니다')), {code: 'failed-precondition'});
  assert.deepEqual(ref.value, before);
});

test('지난 시작 요청은 몇 판 뒤에 다시 와도 판을 새로 시작하지 않는다', async () => {
  const ref = new Ref(room());
  const first = structuredClone(ref.value.game.public);
  const restart = request('command-restart-1', first);
  await runGameCommandTransaction(ref, restart, 'game_eleven_start_game', start);
  age(ref, HOUR);
  await runGameCommandTransaction(ref, request('command-restart-2', ref.value.game.public),
    'game_eleven_start_game', start);
  const current = ref.value.game.public.gameInstanceId;
  const replay = await runGameCommandTransaction(ref, restart, 'game_eleven_start_game',
    () => assert.fail('판을 다시 시작했습니다'));
  assert.deepEqual(replay.operationResult, {success: true});
  assert.equal(ref.value.game.public.gameInstanceId, current);
});

test('방금 끝난 판의 기록은 늦은 재전송이 답을 받도록 남긴다', () => {
  const now = 10 * HOUR;
  const entry = (gameInstanceId, appliedAt) => ({uid: 'phone', kind: 'act', fingerprint: 'x', result: {}, appliedAt,
    ...(gameInstanceId ? {gameInstanceId} : {})});
  const target = {sessionOperations: {
    recent: entry('old', now - FINISHED_GAME_OPERATION_RETENTION_MS + 1),
    expired: entry('old', now - FINISHED_GAME_OPERATION_RETENTION_MS),
    current: entry('new', now - HOUR),
    connect: entry(undefined, now - HOUR),
  }};
  pruneFinishedGameOperations(target, 'new', now);
  assert.deepEqual(Object.keys(target.sessionOperations), ['recent', 'current', 'connect']);
  // 새 판 번호를 모르면 아무것도 지우지 않습니다.
  pruneFinishedGameOperations(target, undefined, now + HOUR);
  assert.equal(Object.keys(target.sessionOperations).length, 3);
});

test('게임 중단 처리 요청에도 판 번호를 남긴다', async (t) => {
  const ref = new Ref(room());
  t.mock.method(adminDatabase, 'getDatabase', () => ({ref: () => ref}));
  const {game_common_interruption_expire: expire} = await import('../lib/game-interruption/functions.js');
  const result = await expire.run(request('operation-expire-1', ref.value.game.public, {incidentId: 'none'}));
  assert.deepEqual(result, {status: 'alreadyResolved'});
  assert.equal(ref.value.sessionOperations['operation-expire-1'].gameInstanceId, 'game-first');
  // 앱이 보낸 판 번호를 그대로 저장하지 않습니다.
  const stale = request('operation-expire-2', {...ref.value.game.public, gameInstanceId: 'x'.repeat(5000)},
    {incidentId: 'none'});
  assert.deepEqual(await expire.run(stale), {status: 'staleContext'});
  assert.equal(ref.value.sessionOperations['operation-expire-2'].gameInstanceId, 'game-first');
});
