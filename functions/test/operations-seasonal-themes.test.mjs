import assert from 'node:assert/strict';
import test from 'node:test';

import {parseSeasonalThemes} from '../lib/operations/seasonal-themes.js';

const defaults=()=>({
  christmas:{enabled:true,override:null},
  halloween:{enabled:true,override:null},
  'new-year':{enabled:true,override:null},
});

const off={enabled:false,override:null};
const parsed=themes=>({...themes,seollal:off,chuseok:off,spring:off});

test('an older console that only sends three holidays is accepted',()=>{
  assert.deepEqual(parseSeasonalThemes(defaults()),parsed(defaults()));
});

test('all six holidays can be on together',()=>{
  const on={enabled:true,override:null};
  const themes={...defaults(),seollal:on,chuseok:on,spring:on};
  assert.deepEqual(parseSeasonalThemes(themes),themes);
});

test('manual period ending on next year is accepted',()=>{
  const themes=defaults();
  themes.christmas.override={year:2026,startDate:'2026-12-20',endDate:'2026-12-27'};
  assert.deepEqual(parseSeasonalThemes(themes),parsed(themes));
});

test('overlap across different center years is rejected',()=>{
  const themes=defaults();
  themes.christmas.override={year:2026,startDate:'2026-12-29',endDate:'2027-01-02'};
  assert.throws(()=>parseSeasonalThemes(themes),/겹칩니다/);
});

test('invalid calendar day is rejected',()=>{
  const themes=defaults();
  themes.halloween.override={year:2026,startDate:'2026-02-29',endDate:'2026-03-01'};
  assert.throws(()=>parseSeasonalThemes(themes),/존재하지 않는 날짜/);
});
