import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import test from 'node:test';
import {finalizeGameMutation} from '../lib/game-interruption/game-mutation.js';
import {addGameUsage, gameUsageChanges, koreanDate} from '../lib/progress/game-usage.js';

const {FieldValue} = createRequire(import.meta.url)('firebase-admin/firestore');
const at = Date.parse('2026-12-25T03:00:00Z');
const usage = (extra = {}) => ({gameInstanceId: 'g1', gameId: 'yut', state: 'playing', players: 4, startedAt: at, ...extra});
const game = (extra = {}) => ({private: {}, server: {}, public: {status: 'playing', phase: 'playing', gameType: 'yut',
  startedAt: at, players: {a: {}, b: {}, c: {}, d: {}}, ...extra}});

/** Firestore의 merge·increment만 흉내 냅니다. */
class Store {
  docs = {};
  collection(name) { return {doc: id => `${name}/${id}`}; }
  merge(target, value) {
    for (const [key, next] of Object.entries(value)) {
      if (next instanceof FieldValue) {
        if (next.constructor.name.includes('Increment')) target[key] = (target[key] ?? 0) + next.operand;
      } else if (next && typeof next === 'object' && !Array.isArray(next)) this.merge(target[key] ??= {}, next);
      else target[key] = next;
    }
  }
  async runTransaction(action) {
    const draft = structuredClone(this.docs);
    const result = await action({
      get: async path => ({data: () => draft[path]}),
      set: (path, value, options) => {
        if (!options?.merge) draft[path] = {};
        this.merge(draft[path] ??= {}, value);
      },
    });
    this.docs = draft;
    return result;
  }
}

test('게임을 시작하고 끝낸 트랜잭션이 판 상태를 함께 남긴다', () => {
  const room = {players: {}, game: game()};
  finalizeGameMutation(room, undefined, at, 'g1');
  assert.deepEqual(room.gameUsage, usage());

  for (const [finishReason, state] of [['winner', 'completed'], ['draw', 'completed'], ['manual', 'abandoned'], ['insufficientPlayers', 'abandoned']]) {
    const live = structuredClone(room);
    const before = structuredClone(live.game);
    // 중간에 나간 사람이 있어도 시작 인원으로 셉니다.
    delete live.game.public.players.d;
    Object.assign(live.game.public, {status: 'finished', phase: 'finished', finishReason});
    finalizeGameMutation(live, before, at + 60000, 'unused');
    assert.deepEqual(live.gameUsage, usage({state, endedAt: at + 60000}), finishReason);
  }
});

test('시작·정상 종료·중도 종료를 한 번씩 센다', () => {
  const kinds = (before, after) => gameUsageChanges(before, after, at + 90000).map(change => [change.key, change.counts]);
  assert.deepEqual(kinds(null, usage()), [['g1/start', {starts: 1, players: 4}]]);
  assert.deepEqual(kinds(usage(), usage({state: 'completed', endedAt: at + 60000})), [['g1/end', {completed: 1, durationSeconds: 60, completedSeconds: 60}]]);
  // 진행 중에 방이 닫히거나 바로 새 판을 시작한 경우입니다.
  assert.deepEqual(kinds(usage(), null), [['g1/end', {abandoned: 1, durationSeconds: 90}]]);
  assert.deepEqual(kinds(usage(), usage({gameInstanceId: 'g2'})), [
    ['g1/end', {abandoned: 1, durationSeconds: 90}], ['g2/start', {starts: 1, players: 4}]]);
  // 이미 끝난 판은 방이 닫혀도 다시 세지 않습니다.
  assert.deepEqual(kinds(usage({state: 'completed', endedAt: at}), null), []);
  assert.deepEqual(kinds(usage({state: 'completed', endedAt: at}), usage({gameInstanceId: 'g2'})), [['g2/start', {starts: 1, players: 4}]]);
  assert.deepEqual(kinds(usage(), usage()), []);
});

test('한국 날짜로 나누고 같은 이벤트가 다시 와도 한 번만 더한다', async () => {
  assert.equal(koreanDate(Date.parse('2026-12-25T14:59:59Z')), '2026-12-25');
  assert.equal(koreanDate(Date.parse('2026-12-25T15:00:00Z')), '2026-12-26');
  const store = new Store();
  const start = gameUsageChanges(null, usage(), at);
  const end = gameUsageChanges(usage(), usage({state: 'completed', endedAt: at + 60000}), at);
  assert.equal(await addGameUsage(store, start), 1);
  assert.equal(await addGameUsage(store, start), 0);
  assert.equal(await addGameUsage(store, end), 1);
  assert.equal(await addGameUsage(store, gameUsageChanges(null, usage({gameInstanceId: 'g2', players: 2}), at)), 1);
  assert.equal(await addGameUsage(store, []), 0);
  const day = store.docs['gameStatsDaily/2026-12-25'];
  assert.equal(day.date, '2026-12-25');
  assert.deepEqual(day.games, {yut: {starts: 2, players: 6, completed: 1, durationSeconds: 60, completedSeconds: 60}});
  // 오래 비워 둔 중도 종료는 전체 시간에만 더합니다.
  await addGameUsage(store, gameUsageChanges(usage({gameInstanceId: 'g2'}), null, at + 7200000));
  assert.deepEqual(store.docs['gameStatsDaily/2026-12-25'].games.yut,
    {starts: 2, players: 6, completed: 1, abandoned: 1, durationSeconds: 7260, completedSeconds: 60});
  // 합계 문서에는 판 번호가 남지 않습니다.
  assert.ok(!JSON.stringify(day).includes('g1'));
  assert.deepEqual(store.docs['gameStatsRecent/events'].keys, ['g1/start', 'g1/end', 'g2/start', 'g2/end']);
});
