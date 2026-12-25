import assert from 'node:assert/strict';
import {readFileSync, readdirSync} from 'node:fs';
import {createRequire} from 'node:module';
import test from 'node:test';

const require = createRequire(import.meta.url);
process.env.GCLOUD_PROJECT ??= 'demo-mosigame';
process.env.FIREBASE_CONFIG ??= JSON.stringify({projectId: 'demo-mosigame',
  databaseURL: 'https://demo-mosigame-default-rtdb.firebaseio.com'});
const index = require('../lib/index.js');
const {GAME_COMMANDS, runGameCommand} = require('../lib/game-commands.js');
const root = new URL('../../', import.meta.url);
const read = path => readFileSync(new URL(path, root), 'utf8');
const callable = name => index[name].__endpoint?.callableTrigger !== undefined;

test('예전 게임 함수는 모두 같은 이름으로 묶음 함수에 들어 있다', () => {
  const legacy = Object.keys(index).filter(name =>
    name.startsWith('game_') && !name.endsWith('_command') && callable(name)).sort();
  const grouped = Object.values(GAME_COMMANDS).flatMap(commands => Object.keys(commands)).sort();
  assert.deepEqual(grouped, legacy);
  for (const [group, commands] of Object.entries(GAME_COMMANDS)) {
    const prefix = group.replace(/command$/, '');
    for (const [name, handler] of Object.entries(commands)) {
      assert.ok(name.startsWith(prefix), `${name}이 ${group}에 들어 있습니다`);
      assert.equal(handler, index[name], name);
    }
  }
});

test('묶음 함수는 DB 옆에, 예전 함수는 그대로 서울에 있다', () => {
  for (const [group, commands] of Object.entries(GAME_COMMANDS)) {
    assert.deepEqual(index[group].__endpoint.region, ['asia-southeast1'], group);
    for (const name of Object.keys(commands)) {
      assert.deepEqual(index[name].__endpoint.region, ['asia-northeast3'], name);
    }
  }
});

test('앱이 아는 묶음과 앱이 부르는 명령이 서버에 모두 있다', () => {
  const router = read('packages/game_kit/lib/services/game_callable_router.dart');
  const groups = [...router.match(/groups = \{([^}]*)\}/)[1].matchAll(/'(game_\w+)'/g)].map(match => `${match[1]}_command`);
  assert.deepEqual(groups.sort(), Object.keys(GAME_COMMANDS).sort());

  const known = new Set(Object.values(GAME_COMMANDS).flatMap(commands => Object.keys(commands)));
  const called = new Set();
  for (const pkg of readdirSync(new URL('packages/', root))) {
    if (!pkg.startsWith('game_') || pkg === 'game_template') continue;
    const lib = new URL(`packages/${pkg}/lib/`, root);
    for (const file of readdirSync(lib, {recursive: true}).filter(name => name.endsWith('.dart'))) {
      const source = readFileSync(new URL(file, lib), 'utf8');
      for (const match of source.matchAll(/(?:invoke\(\s*|_router\.call\(\s*|static const \w+ = )'(game_[a-z]+_\w+)'/g)) called.add(match[1]);
    }
  }
  assert.ok(called.size > 40, `명령을 ${called.size}개만 찾았습니다`);
  assert.deepEqual([...called].filter(name => !known.has(name)), []);
});

test('command만 떼고 요청을 그대로 넘겨 옛 앱의 재전송과 같은 요청이 된다', async () => {
  const seen = [];
  const commands = {game_test_act: {run: request => {
    seen.push(request);
    return {success: true};
  }}};
  const auth = {uid: 'phone', token: {}};
  const result = await runGameCommand(commands, {auth, rawRequest: {}, data: {command: 'game_test_act', roomCode: 'ABCDE', commandId: 'command-1'}});
  assert.deepEqual(result, {success: true});
  assert.deepEqual(seen[0].data, {roomCode: 'ABCDE', commandId: 'command-1'});
  assert.equal(seen[0].auth, auth);
});

test('모르는 명령은 실행하지 않는다', async () => {
  const run = data => runGameCommand(GAME_COMMANDS.game_final_call_command, {data});
  for (const data of [undefined, {}, {command: 'toString'}, {command: 'game_eleven_start_game'}, {command: 3}]) {
    await assert.rejects(run(data), {code: 'unimplemented'});
  }
  // 로그인 검사는 옛 함수가 그대로 합니다.
  await assert.rejects(run({command: 'game_final_call_draw_card', roomCode: 'ABCDE'}), {code: 'unauthenticated'});
});
