// 게임 묶음 함수, 서버 판 수 집계, 튜토리얼 기록 규칙을 로컬 Emulator에서 끝까지 확인합니다.
// 실행: node tool/emulator/run.mjs game-commands.test.mjs
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {setTimeout as delay} from 'node:timers/promises';
import {fileURLToPath} from 'node:url';
import test, {after} from 'node:test';

const project = 'demo-mosigame-e13';
process.chdir(fileURLToPath(new URL('../../', import.meta.url)));
assert.equal(process.env.GCLOUD_PROJECT, project);
for (const [key, host] of Object.entries({FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099',
  FIREBASE_DATABASE_EMULATOR_HOST: '127.0.0.1:9000', FIRESTORE_EMULATOR_HOST: '127.0.0.1:8080'})) {
  assert.equal(process.env[key], host, `Missing local ${key}`);
}
const require = createRequire(new URL('../../functions/package.json', import.meta.url));
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getDatabase} = require('firebase-admin/database');
const {getFirestore} = require('firebase-admin/firestore');
const app = initializeApp({projectId: project, databaseURL: `https://${project}-default-rtdb.firebaseio.com`});
const db = getDatabase(), firestore = getFirestore();
after(async () => {
  await firestore.terminate();
  await deleteApp(app);
});

let sequence = 0;
const id = () => `grouped-operation-${++sequence}`;
const contextOf = pub => Object.fromEntries(['gameInstanceId', 'phaseSeq', 'turnSeq', 'dataSeq', 'resumeEpoch']
  .map(key => [key, pub[key]]));

async function post(url, token, body) {
  const response = await fetch(url, {method: 'POST', signal: AbortSignal.timeout(20000), body: JSON.stringify(body),
    headers: {'Content-Type': 'application/json', ...(token ? {Authorization: `Bearer ${token}`} : {})}});
  return {ok: response.ok, body: await response.json()};
}
async function callable(person, name, data, region = 'asia-northeast3') {
  const {body} = await post(`http://127.0.0.1:5001/${project}/${region}/${name}`, person.token,
    {data: {presenceProtocol: 2, ...data}});
  if (body.error) throw Object.assign(new Error(`${name}: ${body.error.message}`), {code: body.error.status});
  return body.result;
}
/** 새 앱이 보내는 모양입니다. */
const grouped = (person, command, data) => callable(person,
  command.startsWith('game_common_') ? 'game_common_command' : 'game_liars_poker_command', {...data, command}, 'asia-southeast1');

async function account(uid, claims) {
  const email = `${uid}@example.invalid`, password = 'LocalE13SyntheticOnly123!';
  await getAuth().createUser({uid, email, password});
  if (claims) await getAuth().setCustomUserClaims(uid, claims);
  const {ok, body} = await post('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=e13-demo',
    null, {email, password, returnSecureToken: true});
  assert.ok(ok);
  await firestore.collection('users').doc(uid).set({nickname: uid.slice(0, 8), ownedGames: []});
  await firestore.collection('userOnboarding').doc(uid).set({status: 'complete'});
  return {uid, token: body.idToken};
}
async function until(read, label) {
  for (const deadline = Date.now() + 15000; Date.now() < deadline; await delay(100)) {
    const value = await read();
    if (value) return value;
  }
  throw new Error(`Timed out waiting for ${label}`);
}

test('묶음 함수로 한 판을 끝까지 하고 옛 함수의 재전송과 한 번만 처리한다', {timeout: 60000}, async () => {
  await firestore.collection('games').doc('liars_poker').set({enabled: true, accessType: 'free', minPlayers: 2, maxPlayers: 6});
  const tablet = await account('grouped-tablet');
  const created = await callable(tablet, 'createRealtimeRoom', {operationId: id()});
  const controller = {roomCode: created.roomCode, roomInstanceId: created.roomInstanceId, ...created, role: 'controller'};
  const room = db.ref(`rooms/${created.roomCode}`);
  const read = async path => (await room.child(path).get()).val();
  const phones = [];
  for (const [index, characterId] of ['frog', 'cat'].entries()) {
    const phone = await account(`grouped-phone-${index}`);
    const target = {roomCode: created.roomCode, roomInstanceId: created.roomInstanceId};
    phone.session = {...target, role: 'player', ...await callable(phone, 'joinRealtimeRoom',
      {...target, nickname: `P${index}`, characterId, operationId: id(), expectedConnectionSeq: 0})};
    phones.push(phone);
  }
  await callable(tablet, 'selectRealtimeRoomGame', {...controller, gameId: 'liars_poker'});
  await callable(tablet, 'beginRealtimeRoomSeating', controller);
  await callable(tablet, 'saveRealtimePlayerSeatIndexes', {...controller,
    seatIndexesByUid: Object.fromEntries(phones.map((phone, index) => [phone.uid, index]))});

  const start = {...controller, commandId: id()};
  await grouped(tablet, 'game_liars_poker_start_game', start);
  const gameInstanceId = await read('game/public/gameInstanceId');
  // 같은 요청이 옛 앱의 경로로 다시 와도 새 판을 시작하지 않습니다.
  await callable(tablet, 'game_liars_poker_start_game', start);
  assert.equal(await read('game/public/gameInstanceId'), gameInstanceId);
  assert.equal((await grouped(tablet, 'game_common_operation_status', {...controller, operationId: start.commandId})).status, 'applied');

  for (const person of [...phones, tablet]) {
    await grouped(person, 'game_common_recovery_report', {...(person.session ?? controller),
      ...contextOf(await read('game/public')), state: 'ready', screenUsable: true, assetsReady: true, reportSeq: 1, commandId: id()});
  }
  assert.equal(await read('game/public/recovery/paused'), false);
  const dealing = {...controller, ...contextOf(await read('game/public')), commandId: id()};
  assert.equal((await grouped(tablet, 'game_liars_poker_complete_dealing', dealing)).success, true);
  await assert.rejects(grouped(tablet, 'game_liars_poker_nope', controller), {code: 'UNIMPLEMENTED'});
  await grouped(tablet, 'game_liars_poker_end_game', {...controller, ...contextOf(await read('game/public')), commandId: id()});
  assert.equal(await read('game/public/status'), 'finished');

  const day = await until(async () => {
    const days = await firestore.collection('gameStatsDaily').get();
    const games = days.docs.map(doc => doc.data().games?.liars_poker ?? {});
    return games.some(game => game.abandoned) && Object.assign({}, ...games);
  }, 'server game count');
  assert.equal(day.starts, 1);
  assert.equal(day.players, 2);
  assert.equal(day.abandoned, 1);
  assert.equal(day.completed, undefined);
});

const documents = `projects/${project}/databases/(default)/documents`;
const firestoreUrl = path => `http://127.0.0.1:8080/v1/${documents}${path}`;
const readable = async (person, path) => (await fetch(firestoreUrl(path), {signal: AbortSignal.timeout(10000),
  headers: {Authorization: `Bearer ${person.token}`}})).ok;
const save = async (person, uid, version, {source = 'room', extra = {}, serverTime = true} = {}) => (await post(
  `http://127.0.0.1:8080/v1/${documents}:commit`, person.token, {writes: [{
    update: {name: `${documents}/tutorialProgress/${uid}/games/eleven`, fields: {
      version: {integerValue: String(version)}, source: {stringValue: source}, ...extra,
      ...(serverTime ? {} : {completedAt: {timestampValue: '2020-01-01T00:00:00Z'}})}},
    ...(serverTime ? {updateTransforms: [{fieldPath: 'completedAt', setToServerValue: 'REQUEST_TIME'}]} : {}),
  }]})).ok;

test('튜토리얼 기록은 본인만 쓰고 판 수는 운영자만 읽는다', {timeout: 60000}, async () => {
  const me = await account('rules-me'), other = await account('rules-other');
  const operator = await account('rules-operator', {operationsAdmin: true});
  assert.equal(await save(me, me.uid, 2), true);
  assert.equal(await save(me, me.uid, 3, {source: 'migration'}), true);
  assert.equal(await save(me, me.uid, 1), false, '버전을 낮출 수 없습니다');
  assert.equal(await save(other, me.uid, 9), false);
  assert.equal(await save(me, me.uid, 4, {source: 'hack'}), false);
  assert.equal(await save(me, me.uid, 4, {extra: {note: {stringValue: 'x'}}}), false);
  assert.equal(await save(me, me.uid, 4, {serverTime: false}), false);
  assert.equal(await readable(me, `/tutorialProgress/${me.uid}/games/eleven`), true);
  assert.equal(await readable(other, `/tutorialProgress/${me.uid}/games/eleven`), false);

  await firestore.doc('gameStatsDaily/2026-01-01').set({date: '2026-01-01', games: {}});
  await firestore.doc('gameStatsRecent/probe').set({keys: []});
  assert.equal(await readable(operator, '/gameStatsDaily/2026-01-01'), true);
  assert.equal(await readable(me, '/gameStatsDaily/2026-01-01'), false);
  assert.equal(await readable(operator, '/gameStatsRecent/probe'), false);
});
