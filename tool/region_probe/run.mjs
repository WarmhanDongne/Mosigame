#!/usr/bin/env node
// 서울과 싱가포르 함수를 번갈아 불러 같은 DB 일을 비교합니다. 사용법은 README.md에 있습니다.
import {execFileSync} from 'node:child_process';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';

const PROJECT = 'ban-pick-simulator';
export const REGIONS = {
  seoul: `https://asia-northeast3-${PROJECT}.cloudfunctions.net/regionProbeSeoul`,
  singapore: `https://asia-southeast1-${PROJECT}.cloudfunctions.net/regionProbeSingapore`,
};

export function percentile(values, rate) {
  if (values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.max(0, Math.ceil(sorted.length * rate) - 1)];
}

export function summarize(samples) {
  return Object.fromEntries(Object.keys(REGIONS).map(region => {
    const own = samples.filter(sample => sample.region === region);
    const stat = key => ({
      median: percentile(own.map(sample => sample[key]), .5),
      p90: percentile(own.map(sample => sample[key]), .9),
    });
    return [region, {count: own.length, total: stat('totalMs'), database: stat('databaseMs')}];
  }));
}

/** 앞쪽 [warmup]번은 함수가 켜지는 시간이라 버립니다. 순서는 매번 바꿉니다. */
export async function measure(call, {rounds, warmup}) {
  const samples = [];
  for (let round = 0; round < warmup + rounds; round++) {
    const order = Object.keys(REGIONS);
    if (round % 2) order.reverse();
    for (const region of order) {
      const startedAt = performance.now();
      const {databaseMs} = await call(region, {action: 'measure'});
      const totalMs = performance.now() - startedAt;
      if (round >= warmup) samples.push({region, totalMs, databaseMs});
    }
  }
  return samples;
}

async function main() {
  const [rounds = 60, kilobytes = 40] = process.argv.slice(2).map(Number);
  if (!Number.isInteger(rounds) || rounds < 1 || rounds > 200) throw new Error('횟수는 1부터 200까지입니다.');
  const token = execFileSync('gcloud', ['auth', 'print-identity-token'], {encoding: 'utf8'}).trim();
  const call = async (region, body) => {
    const response = await fetch(REGIONS[region], {method: 'POST', body: JSON.stringify(body),
      headers: {'Authorization': `Bearer ${token}`, 'Content-Type': 'application/json'},
      signal: AbortSignal.timeout(30000)});
    if (!response.ok) throw new Error(`${region} ${response.status}: ${(await response.text()).slice(0, 200)}`);
    return response.json();
  };
  const regions = Object.keys(REGIONS);
  await Promise.all(regions.map(region => call(region, {action: 'prepare', kilobytes})));
  try {
    const summary = summarize(await measure(call, {rounds, warmup: 5}));
    console.table(Object.fromEntries(Object.entries(summary).map(([region, value]) => [region, {
      '횟수': value.count,
      '전체 중앙값(ms)': Math.round(value.total.median), '전체 p90(ms)': Math.round(value.total.p90),
      'DB 중앙값(ms)': Math.round(value.database.median), 'DB p90(ms)': Math.round(value.database.p90),
    }])));
  } finally {
    await Promise.all(regions.map(region => call(region, {action: 'cleanup'})));
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) await main();
