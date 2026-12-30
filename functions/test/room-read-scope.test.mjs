import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import test from 'node:test';

// 방에는 명령 기록이 계속 쌓입니다. 자주 도는 함수가 방 전체를 다시 읽지 않는지 확인합니다.
const require = createRequire(import.meta.url);
const database = require('firebase-admin/database');
const firestore = require('firebase-admin/firestore');
const messaging = require('firebase-admin/messaging');
const {cleanupExpiredGameInterruptions: scanRecoveries} = require('../lib/game-interruption/expire-scheduler.js');
const {pushGameStatus, pushGameTurn} = require('../lib/notifications/game-push.js');
const {game_eleven_start_game: startEleven} = require('../lib/eleven/callables.js');

const now = 1_800_000_000_000;
const PAUSED = 'game/public/recovery/paused';
const at = (value, path) => path.split('/').reduce((node, key) => node?.[key], value) ?? null;

/** 정렬 경로·읽은 경로를 기록하는 RTDB 대역입니다. */
class Rooms {
  constructor(rooms) {
    this.data = {rooms};
    this.reads = [];
    this.returned = [];
    this.transactions = [];
  }
  ref(path) {
    const db = this;
    const snapshot = () => ({val: () => structuredClone(at(db.data, path))});
    let order; let wanted;
    return {
      child: (key) => db.ref(`${path}/${key}`),
      orderByChild(key) { order = key; return this; },
      equalTo(value) { wanted = value; return this; },
      async get() { db.reads.push(path); return snapshot(); },
      async once(event) {
        assert.equal(event, 'value');
        db.reads.push(path);
        assert.ok(order, '방 목록은 조건 없이 읽지 않습니다.');
        const found = Object.entries(at(db.data, path) ?? {}).filter(([, room]) => at(room, order) === wanted);
        db.returned.push(...found.map(([code]) => code));
        db.order = order;
        return {forEach: (visit) => found.forEach(([code, room]) =>
          visit({key: code, ref: db.ref(`${path}/${code}`), val: () => structuredClone(room)}))};
      },
      on(event, callback) { assert.equal(event, 'value'); callback(snapshot()); },
      off() {},
      async transaction(update) {
        db.transactions.push(path);
        const next = update(structuredClone(at(db.data, path)));
        if (next === undefined) return {committed: false, snapshot: snapshot()};
        const keys = path.split('/');
        const last = keys.pop();
        let parent = db.data;
        for (const key of keys) parent = parent[key] ??= {};
        parent[last] = structuredClone(next);
        return {committed: true, snapshot: snapshot()};
      },
    };
  }
}

function playing({paused = false, deadlineAt, status = 'playing'} = {}) {
  return {
    status,
    sessionOperations: {old: {response: 'x'.repeat(1000)}},
    game: {
      public: {
        status: 'playing', gameInstanceId: 'game', dataSeq: 1, resumeEpoch: 1,
        recovery: {paused, pauseId: 'pause', causes: deadlineAt === undefined ? {} : {
          'player:first': {uid: 'first', role: 'player', reason: 'disconnected', incidentId: 'incident',
            startedAt: now - 60_000, extended: false, awaitingDecision: false, deadlineAt},
        }},
      },
      server: {},
    },
  };
}

test('만료 정리는 멈춘 방만 내려받고 마감이 지난 방만 결정 대기로 바꾼다', async (t) => {
  t.mock.method(Date, 'now', () => now);
  const db = new Rooms({
    RUNNA: playing(),
    RUNNB: playing(),
    EXPRD: playing({paused: true, deadlineAt: now - 1}),
    WAITS: playing({paused: true, deadlineAt: now + 30_000}),
    ENDED: playing({paused: true, deadlineAt: now - 1, status: 'finished'}),
  });
  t.mock.method(database, 'getDatabase', () => db);

  await scanRecoveries.run({});

  assert.deepEqual(db.returned.sort(), ['ENDED', 'EXPRD', 'WAITS'], '진행 중인 방은 받지 않습니다.');
  assert.deepEqual(db.transactions, ['rooms/EXPRD']);
  const waiting = (code) => at(db.data, `rooms/${code}/game/public/recovery/causes/player:first/awaitingDecision`);
  assert.equal(waiting('EXPRD'), true);
  assert.equal(waiting('WAITS'), false);
  assert.equal(waiting('ENDED'), false);
});

test('만료 정리가 정렬하는 경로는 DB 규칙 색인에 있다', async (t) => {
  const db = new Rooms({});
  t.mock.method(database, 'getDatabase', () => db);
  await scanRecoveries.run({});
  assert.equal(db.order, PAUSED);
  const {rules} = JSON.parse(readFileSync(new URL('../../database.rules.json', import.meta.url), 'utf8'));
  assert.ok(rules.rooms['.indexOn'].includes(db.order));
});

function pushRoom(publicState) {
  return {
    status: 'playing',
    sessionOperations: {old: {response: 'x'.repeat(1000)}},
    players: {
      first: {role: 'player', status: 'active'},
      second: {role: 'player', status: 'active'},
      left: {role: 'player', status: 'left'},
    },
    game: {
      public: {status: 'playing', gameInstanceId: 'game', turnSeq: 3, ...publicState},
      private: {first: {hand: ['secret']}},
      server: {deck: ['secret']},
    },
  };
}

function setupPush(t, room) {
  t.mock.method(Date, 'now', () => now);
  const db = new Rooms(room ? {ABCDE: room} : {});
  const sent = [];
  t.mock.method(database, 'getDatabase', () => db);
  t.mock.method(firestore, 'getFirestore', () => ({collection: () => ({
    where: (_field, _operator, uid) => ({get: async () => {
      const docs = [{id: uid, data: () => ({uid, token: `token-${uid}`, locale: 'korean', updatedAt: now})}];
      return {docs, forEach: (visit) => docs.forEach(visit)};
    }}),
    doc: () => ({set: async () => {}, delete: async () => {}}),
  })}));
  t.mock.method(messaging, 'getMessaging', () => ({sendEach: async (messages) => {
    sent.push(...messages.map((message) => message.token));
    return {successCount: messages.length, failureCount: 0, responses: messages.map(() => ({success: true}))};
  }}));
  return {db, sent};
}

const written = (before, after) => ({params: {roomCode: 'ABCDE'},
  data: {before: {val: () => before}, after: {val: () => after}}});
const NEEDED = ['rooms/ABCDE/game/public', 'rooms/ABCDE/players', 'rooms/ABCDE/status'];

test('차례 푸시는 필요한 세 곳만 읽고 차례인 사람에게 한 번만 보낸다', async (t) => {
  const deadline = now + 30_000;
  const {db, sent} = setupPush(t, pushRoom({turnUid: 'second', turnDeadlineAt: deadline}));

  await pushGameTurn.run(written(null, deadline));
  assert.deepEqual(db.reads.sort(), NEEDED);
  assert.deepEqual(sent, ['token-second']);

  await pushGameTurn.run(written(deadline, deadline + 1));
  assert.deepEqual(sent, ['token-second'], '같은 차례는 다시 알리지 않습니다.');
});

test('시작 푸시는 필요한 세 곳만 읽고 남아 있는 참가자에게 보낸다', async (t) => {
  const {db, sent} = setupPush(t, pushRoom({}));
  await pushGameStatus.run(written('waiting', 'playing'));
  assert.deepEqual(db.reads.sort(), NEEDED);
  assert.deepEqual(sent.sort(), ['token-first', 'token-second']);
});

test('사라진 방의 푸시는 아무것도 쓰거나 보내지 않는다', async (t) => {
  const {db, sent} = setupPush(t, null);
  await pushGameStatus.run(written('waiting', 'playing'));
  await pushGameTurn.run(written(null, now + 30_000));
  assert.deepEqual(db.transactions, []);
  assert.deepEqual(sent, []);
});

test('일레븐 시작은 방을 한 번만 읽고 같은 명령은 다시 시작하지 않는다', async (t) => {
  const controllerSessionId = '11111111-1111-4111-8111-111111111111';
  const db = new Rooms({ABCDE: {
    roomInstanceId: 'room-current', status: 'seating', selectedGame: 'eleven',
    controllerUid: 'tablet', controllerSessionId,
    controllerCurrentConnectionId: 'connection-current', controllerConnectionSeq: 1,
    connections: {tablet: {'connection-current': {roomInstanceId: 'room-current',
      connectionSeq: 1, connected: true, lastSeen: 1}}},
    players: Object.fromEntries([0, 1].map((seatIndex) => [`player${seatIndex}`, {
      role: 'player', status: 'active', seatIndex, membershipId: `membership${seatIndex}`,
      nickname: `Player ${seatIndex}`, characterId: 'frog', lastSeen: 1}])),
  }});
  t.mock.method(database, 'getDatabase', () => db);
  const request = {auth: {uid: 'tablet'}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-current',
    role: 'controller', controllerSessionId, connectionId: 'connection-current', connectionSeq: 1,
    commandId: 'start-once'}};

  const first = await startEleven.run(request);
  assert.deepEqual(db.reads, ['rooms/ABCDE']);
  const gameInstanceId = db.data.rooms.ABCDE.game.public.gameInstanceId;

  const again = await startEleven.run(request);
  assert.deepEqual(again, first);
  assert.equal(db.data.rooms.ABCDE.game.public.gameInstanceId, gameInstanceId);
  assert.equal(db.transactions.length, 1, '재전송은 저장된 응답만 돌려줍니다.');
});
