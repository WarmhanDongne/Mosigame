import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import test from 'node:test';
import {serverUsage} from '../../public/operations/usage.js';

const now = Date.parse('2026-12-25T01:00:00Z');
const row = (date, starts, completed, game = 'yut') => ({date,
  games: {[game]: {starts, completed, abandoned: starts - completed, players: starts * 3, durationSeconds: starts * 60}}});

test('오늘·조회 기간·비교 기간을 한국 날짜로 나눈다', () => {
  const rows = [row('2026-12-25', 9, 9), row('2026-12-24', 4, 3), row('2026-12-18', 6, 5, 'final_call'),
    row('2026-12-17', 2, 1), row('2026-12-11', 1, 1), row('2026-12-10', 100, 100)];
  const usage = serverUsage(rows, 7, now);
  assert.deepEqual(usage.period, {startDate: '2026-12-18', endDate: '2026-12-24'});
  assert.equal(usage.today.total.starts, 9);
  assert.equal(usage.current.total.starts, 10);
  assert.equal(usage.current.total.normalEndRate, .8);
  assert.equal(usage.current.games.final_call.starts, 6);
  assert.equal(usage.current.games.yut.averagePlayers, 3);
  assert.equal(usage.current.games.yut.averageDuration, 60);
  assert.equal(usage.previous.total.starts, 3);
  // 한국 시간으로는 이미 다음 날입니다.
  assert.equal(serverUsage(rows, 7, Date.parse('2026-12-24T16:00:00Z')).today.total.starts, 9);
});

test('판이 없는 게임은 0판이고 비율은 비운다', () => {
  const {current} = serverUsage([{date: '2026-12-24'}], 30, now);
  assert.equal(current.games.eleven.starts, 0);
  assert.equal(current.games.eleven.normalEndRate, null);
  assert.equal(current.total.averageDuration, null);
});

test('운영페이지는 운영자 확인 뒤 비교 기간까지만 읽는다', () => {
  const source = readFileSync('../public/operations/console.js', 'utf8');
  const denied = source.indexOf('operationsAdmin!==true');
  const read = source.indexOf("'gameStatsDaily'");
  assert.ok(denied > 0 && read > denied);
  assert.match(source, /'gameStatsDaily'\),orderBy\('date','desc'\),limit\(61\)/);
});
