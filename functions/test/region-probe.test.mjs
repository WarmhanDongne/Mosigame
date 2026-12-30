import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import test from 'node:test';
import {CleanupDatabase} from './fake-cleanup-database.mjs';
import {measure, percentile, summarize} from '../../tool/region_probe/run.mjs';

const require = createRequire(import.meta.url);
const {PROBE_PROJECT, runProbe} = require('../../tool/region_probe/functions/probe.js');

test('측정은 가짜 데이터만 고치고 끝나면 지운다', async () => {
  const database = new CleanupDatabase();
  database.put('rooms/ABCDE', {status: 'playing'});
  const ref = database.ref.bind(database);
  database.ref = path => ({...ref(path), remove: async () => database.put(path, null)});
  await runProbe(database, 'seoul', {action: 'prepare', kilobytes: 2});
  assert.ok(JSON.stringify(database.value('regionProbe/seoul')).length >= 2000);
  const result = await runProbe(database, 'seoul', {action: 'measure'});
  assert.equal(result.revision, 1);
  assert.ok(result.databaseMs >= 0);
  await runProbe(database, 'seoul', {action: 'cleanup'});
  assert.equal(database.value('regionProbe/seoul'), null);
  assert.deepEqual(database.value('rooms/ABCDE'), {status: 'playing'});
  await assert.rejects(runProbe(database, 'seoul', {action: 'prepare', kilobytes: 9999}));
  await assert.rejects(runProbe(database, 'seoul', {}));
});

test('켜지는 시간은 버리고 두 지역을 같은 횟수로 번갈아 잰다', async () => {
  const order = [];
  const samples = await measure(async region => {
    order.push(region);
    return {databaseMs: region === 'seoul' ? 200 : 20};
  }, {rounds: 4, warmup: 1});
  assert.deepEqual(order.slice(0, 4), ['seoul', 'singapore', 'singapore', 'seoul']);
  const summary = summarize(samples);
  assert.equal(summary.seoul.count, 4);
  assert.equal(summary.singapore.count, 4);
  assert.equal(summary.seoul.database.median, 200);
  assert.equal(summary.singapore.database.p90, 20);
  assert.equal(percentile([5, 1, 3], .5), 3);
  assert.equal(percentile([], .5), null);
});

test('비교 함수는 TEST 전용·비공개이고 앱 함수와 따로 배포된다', () => {
  const read = path => readFileSync(new URL(`../../${path}`, import.meta.url), 'utf8');
  assert.equal(PROBE_PROJECT, 'ban-pick-simulator');
  assert.match(read('tool/region_probe/functions/index.js'), /invoker: "private"/);
  assert.equal(JSON.parse(read('tool/region_probe/firebase.json')).functions[0].codebase, 'region-probe');
  for (const config of ['firebase.json', 'firebase.test.json']) {
    assert.ok(!read(config).includes('region_probe'), `${config}에 비교 함수가 섞였습니다`);
  }
  assert.ok(!read('functions/src/index.ts').includes('regionProbe'));
});
