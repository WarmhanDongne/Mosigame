import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import vm from 'node:vm';
import test from 'node:test';
import {withTransactionRandom} from '../lib/common/transaction-random.js';
import {runGameCommandTransaction} from '../lib/game-interruption/game-command-transaction.js';
import {excludeRecoveryPlayer, previewRecoveryExclusion, supportsRecoveryExclusion} from '../lib/game-interruption/game-adapters.js';
import {supportsInsufficientPlayerFinish} from '../lib/game-interruption/finish-now-resolution.js';
import {resolveRoomPlayerRange} from '../lib/room/room-seating-policy.js';
import {createElevenGame, pickElevenTile, completeElevenPhase, submitElevenTile,
  timeoutElevenTurn, finishElevenGame, normalizeElevenGame} from '../lib/eleven/game.js';

const players = [
  {uid: 'a', nickname: 'A', characterId: 'bear', seatIndex: 0},
  {uid: 'b', nickname: 'B', characterId: 'bee', seatIndex: 1},
];
const game = () => withTransactionRandom(Buffer.alloc(32, 3), () => createElevenGame(players, 1000));
function startFirstRound(state, now = 2000) {
  const [first, second] = state.public.draw.order;
  pickElevenTile(state, first, 0, now);
  assert.equal(state.public.phase, 'drawPick');
  assert.equal(state.public.draw.revealed, undefined);
  assert.equal(state.server.draw.slots.length, 11);
  assert.deepEqual([...state.server.draw.slots].sort((x, y) => x - y), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11]);
  assert.throws(() => pickElevenTile(state, second, 0, now + 1));
  pickElevenTile(state, second, 1, now + 2);
  assert.equal(state.public.phase, 'drawReveal');
  assert.equal(Object.keys(state.public.draw.revealed).length, 2);
  assert.equal(state.server.draw, undefined);
  assert.equal(completeElevenPhase(state, state.public.revision, now + 3), true);
  assert.equal(state.public.phase, 'firstSubmit');
}

test('two player draw reveals both numbers together without using either hand', () => {
  const state = game();
  assert.deepEqual(resolveRoomPlayerRange('eleven', 1, 12), {minPlayers: 2, maxPlayers: 2});
  assert.equal(state.private.a.tiles.length, 11);
  startFirstRound(state);
  assert.equal(state.private.a.tiles.length, 11);
  assert.equal(state.private.b.tiles.length, 11);
  assert.equal(state.public.turnDeadlineAt, 62003);
});

test('early second submission, duplicate tile and expired manual turn are rejected', () => {
  const state = game(); startFirstRound(state);
  const first = state.public.firstUid, second = state.public.secondUid;
  assert.throws(() => submitElevenTile(state, second, 1, 4, 2005));
  assert.throws(() => submitElevenTile(state, first, 2, 4, 2005));
  assert.throws(() => submitElevenTile(state, first, 1, 4, 62003));
  submitElevenTile(state, first, 1, 4, 2005);
  assert.equal(state.public.phase, 'secondSubmit');
  assert.equal(state.public.turnDeadlineAt, 62005);
  assert.equal(state.public.currentRound.firstColor, 'black');
  assert.equal(state.private[first].tiles.includes(4), false);
  assert.throws(() => submitElevenTile(state, first, 1, 5, 2006));
  assert.throws(() => submitElevenTile(state, second, 1, 10, 2006));
});

test('timeout picks remaining tile once, result hides numbers and advances on exact revision', () => {
  const state = game(); startFirstRound(state);
  const first = state.public.firstUid, second = state.public.secondUid;
  state.private[first].tiles = [4];
  assert.equal(timeoutElevenTurn(state, 1, 'firstSubmit', 62002), false);
  assert.equal(timeoutElevenTurn(state, 1, 'firstSubmit', 62003), true);
  assert.equal(timeoutElevenTurn(state, 1, 'firstSubmit', 62003), false);
  assert.equal(state.private[first].submission.value, 4);
  assert.equal(state.private[first].submission.auto, true);
  state.private[second].tiles = [8];
  assert.equal(timeoutElevenTurn(state, 1, 'secondSubmit', state.public.turnDeadlineAt), true);
  assert.equal(state.public.phase, 'roundResult');
  assert.equal(state.controller.history.length, 1);
  assert.equal(state.controller.history[0].colors[first], 'black');
  assert.equal(state.controller.history[0].colors[second], 'black');
  assert.equal(JSON.stringify(state.public).includes('"value"'), false);
  assert.equal(JSON.stringify(state.controller).includes('"value"'), false);
  assert.equal(state.public.history, undefined);
  // 4(선공) vs 8(후공): 합 12 → 작은 숫자 승리. 직전 라운드 결과만 공개한다.
  assert.deepEqual(state.public.lastRoundResult, {round: 1, winnerUid: first});
  assert.equal(completeElevenPhase(state, state.public.revision - 1, 123000), false);
  assert.equal(completeElevenPhase(state, state.public.revision, 123000), true);
  assert.equal(state.public.phase, 'firstSubmit');
  assert.equal(state.public.round, 2);
  assert.equal(state.private[first].submission, undefined);
  assert.deepEqual(state.public.lastRoundResult, {round: 1, winnerUid: first}, 'next round keeps the previous result');
});

test('eleven tied rounds finish as a draw with no round numbers published', () => {
  const state = game(); startFirstRound(state);
  for (let round = 1; round <= 11; round++) {
    assert.equal(state.public.round, round);
    const first = state.public.firstUid, second = state.public.secondUid;
    const value = state.private[first].tiles[0];
    assert.equal(state.private[second].tiles[0], value);
    submitElevenTile(state, first, round, value, 10000 + round * 1000);
    submitElevenTile(state, second, round, value, 10001 + round * 1000);
    assert.equal(state.public.phase, 'roundResult');
    assert.equal(state.controller.history.at(-1).winnerUid, null);
    assert.deepEqual(state.public.lastRoundResult, {round, winnerUid: null});
    assert.equal(completeElevenPhase(state, state.public.revision, 10002 + round * 1000), true);
  }
  assert.equal(state.public.phase, 'finished');
  assert.equal(state.private.a.tiles.length, 0);
  assert.equal(state.private.b.tiles.length, 0);
  assert.equal(state.public.status, 'finished');
  assert.equal(state.public.finishReason, 'draw');
  assert.equal(state.public.finishDetail, 'allRounds');
  assert.equal(state.public.winnerUid, null);
  assert.equal(state.public.draw, undefined);
  assert.equal(state.controller.history.length, 11);
  assert.equal(state.public.history, undefined);
  assert.equal(state.server.submissions && Object.keys(state.server.submissions).length, 0);
});

test('tablet kick supports eleven and ends a 2-player game without a winner', () => {
  // 태블릿 설정의 강퇴(removeRealtimeRoomPlayer)는 이 목록에 있는 게임만 진행 중 제외를 허용한다.
  // 다른 게임과 같이 eleven도 제외 → 인원 부족 종료로 이어져야 한다(2026-11-29 V17).
  assert.equal(supportsRecoveryExclusion('eleven'), true);
  const state = game();
  const preview = previewRecoveryExclusion({selectedGame: 'eleven', game: state}, 'b', 3000);
  assert.equal(preview.canContinue, false);
  assert.equal(preview.reason, 'insufficientPlayers');
  assert.equal(state.public.status, 'playing', 'preview must not change the real game');
});

test('finish and common exclusion never assign a winner to a departing player', () => {
  const state = game();
  const room = {selectedGame: 'eleven', game: state};
  assert.equal(supportsInsufficientPlayerFinish('eleven'), true);
  excludeRecoveryPlayer(room, 'a', 3000);
  assert.equal(state.public.status, 'finished');
  assert.equal(state.public.finishReason, 'insufficientPlayers');
  assert.equal(state.public.winnerUid, null);
  assert.equal(state.private.a, undefined);
  finishElevenGame(state, 4000);
  assert.equal(state.public.finishReason, 'insufficientPlayers');
});

test('controller history rule denies phones, outsiders, unauthenticated users and game parent reads', () => {
  const rules = JSON.parse(readFileSync(new URL('../../database.rules.json', import.meta.url), 'utf8')).rules;
  const root = {child: (key) => ({child: (code) => ({child: (field) => ({val: () =>
    key === 'rooms' && code === 'ABCDE' && field === 'controllerUid' ? 'tablet' : null})})})};
  const rule = rules.rooms.$roomCode.game.controller['.read'];
  const allowed = (uid) => vm.runInNewContext(rule, {auth: uid ? {uid} : null, root, $roomCode: 'ABCDE'});
  assert.equal(allowed('tablet'), true);
  for (const uid of ['a', 'b', 'outsider', null]) assert.equal(allowed(uid), false);
  assert.equal(rules.rooms.$roomCode.game['.read'], false);
  assert.equal(rules.rooms.$roomCode.game['.write'], false);
  assert.equal(rules.rooms.$roomCode.game.server['.read'], false);
  assert.equal(rules.rooms.$roomCode.game.private.$playerUid['.read'], 'auth != null && auth.uid == $playerUid');
});

test('same command ID replays a committed draw without consuming a second tile', async () => {
  const session = '11111111-1111-4111-8111-111111111111';
  const state = game();
  const room = {roomInstanceId: 'room-one', controllerUid: 'tablet', controllerSessionId: session,
    controllerCurrentConnectionId: 'ct', controllerConnectionSeq: 1, status: 'playing', selectedGame: 'eleven',
    connections: {tablet: {ct: {roomInstanceId: 'room-one', connectionSeq: 1, connected: true}}},
    players: {}, game: state};
  state.public.gameInstanceId = 'game-one'; state.public.phaseSeq = 1; state.public.turnSeq = 1;
  const ref = {value: room, on(_event, cb) {cb({val: () => this.value});}, off() {},
    async transaction(update) {this.value = update(structuredClone(this.value)); return {committed: true, snapshot: {val: () => this.value}};}};
  const request = {auth: {uid: 'tablet'}, data: {roomCode: 'ABCDE', roomInstanceId: 'room-one',
    role: 'controller', controllerSessionId: session, connectionId: 'ct', connectionSeq: 1,
    commandId: 'pick-one', gameInstanceId: 'game-one', phaseSeq: 1, turnSeq: 1,
    pickerUid: state.public.draw.order[0], slotIndex: 0}};
  const kind = 'game_eleven_pick_draw_tile';
  const apply = (raw, now) => {pickElevenTile(raw.game, request.data.pickerUid, 0, now); return raw;};
  const first = await runGameCommandTransaction(ref, request, kind, apply, () => ({success: true}));
  const replay = await runGameCommandTransaction(ref, request, kind, () => {throw Error('duplicate mutation');});
  assert.equal(first.committed, true);
  assert.deepEqual(replay.operationResult, first.operationResult);
  assert.equal(Object.keys(ref.value.game.public.draw.picks).length, 1);
});

/** RTDB는 빈 객체·빈 배열을 저장하지 않습니다. 저장 후 다시 읽은 모양을 흉내 냅니다. */
function rtdbRoundTrip(value) {
  if (Array.isArray(value)) {
    const items = value.map(rtdbRoundTrip).filter((item) => item !== undefined);
    return items.length ? items : undefined;
  }
  if (value && typeof value === 'object') {
    const entries = Object.entries(value)
      .map(([key, item]) => [key, rtdbRoundTrip(item)])
      .filter(([, item]) => item !== undefined);
    return entries.length ? Object.fromEntries(entries) : undefined;
  }
  return value;
}

test('draws stored in RTDB without empty picks still accept the first pick', () => {
  // 2026-11-23 로컬 에뮬레이터 한 판 검증에서 발견: 시작 직후 picks가 사라져 첫 선택이 거절됨.
  const stored = rtdbRoundTrip(game());
  assert.equal(stored.public.draw.picks, undefined);
  const state = normalizeElevenGame(stored);
  const [first, second] = state.public.draw.order;
  pickElevenTile(state, first, 3, 2000);
  const afterFirst = normalizeElevenGame(rtdbRoundTrip(state));
  pickElevenTile(afterFirst, second, 4, 2001);
  assert.equal(afterFirst.public.phase, 'drawReveal');
});

test('legacy final tie draw is settled as a draw after RTDB storage', () => {
  const state = game();
  state.public.phase = 'drawPick';
  state.public.draw = {purpose: 'finalTie', order: ['a', 'b'], picks: {}, nextPickerUid: 'a'};
  state.server.draw = {purpose: 'finalTie', slots: [1, 2, 3, 4, 5, 6, 7, 8, 9]};
  // 11라운드 직후: 남은 타일은 없고 마지막 제출 기록만 남습니다.
  state.private.a.tiles = [];
  state.private.a.submission = {round: 11, value: 4, auto: false};
  const stored = normalizeElevenGame(rtdbRoundTrip(state));
  assert.deepEqual(stored.private.a.tiles, []);
  pickElevenTile(stored, 'a', 0, 3000);
  assert.equal(stored.public.finishReason, 'draw');
  assert.equal(stored.public.finishDetail, 'allRounds');
  assert.equal(stored.public.winnerUid, null);
  assert.equal(stored.public.draw, undefined);
  assert.equal(stored.server.draw, undefined);
});

test('public lastRoundResult is absent before the first judgement and never carries numbers', () => {
  const state = game();
  assert.equal(state.public.lastRoundResult, undefined);
  startFirstRound(state);
  assert.equal(state.public.lastRoundResult, undefined);
  const first = state.public.firstUid, second = state.public.secondUid;
  submitElevenTile(state, first, 1, 9, 3000);
  submitElevenTile(state, second, 1, 11, 3001);
  assert.deepEqual(Object.keys(state.public.lastRoundResult).sort(), ['round', 'winnerUid']);
  assert.deepEqual(state.public.lastRoundResult, {round: 1, winnerUid: second});
  const published = JSON.stringify(state.public.lastRoundResult);
  for (const leaked of ['9', '11', '20', 'sum20', 'reason']) assert.equal(published.includes(leaked), false, leaked);
});

test('draw slot index accepts 0 and 10 but rejects 11', () => {
  const state = game();
  const [first, second] = state.public.draw.order;
  assert.throws(() => pickElevenTile(state, first, 11, 2000));
  pickElevenTile(state, first, 0, 2000);
  pickElevenTile(state, second, 10, 2001);
  assert.equal(state.public.draw.picks[first], 0);
  assert.equal(state.public.draw.picks[second], 10);
});

test('an in-progress nine-slot first-player draw keeps its original range', () => {
  const state = game();
  state.server.draw.slots = [1, 2, 3, 4, 5, 6, 7, 8, 9];
  const [first, second] = state.public.draw.order;
  assert.throws(() => pickElevenTile(state, first, 9, 2000));
  pickElevenTile(state, first, 8, 2000);
  pickElevenTile(state, second, 0, 2001);
  assert.equal(state.public.phase, 'drawReveal');
});

test('legacy final tie draw can be settled by complete_phase in pick or reveal', () => {
  for (const phase of ['drawPick', 'drawReveal']) {
    const state = game();
    state.public.phase = phase;
    state.public.round = 11;
    state.public.draw = {purpose: 'finalTie', order: ['a', 'b'], picks: {}, nextPickerUid: 'a'};
    state.server.draw = {purpose: 'finalTie', slots: [1, 2, 3, 4, 5, 6, 7, 8, 9]};
    assert.equal(completeElevenPhase(state, state.public.revision - 1, 3000), false);
    assert.equal(completeElevenPhase(state, state.public.revision, 3000), true);
    assert.equal(state.public.finishReason, 'draw');
    assert.equal(state.public.finishDetail, 'allRounds');
    assert.equal(state.public.winnerUid, null);
    assert.equal(state.public.draw, undefined);
    assert.equal(state.server.draw, undefined);
  }
});

test('played records direct and timeout submissions in order and resets on restart', () => {
  const state = game();
  assert.deepEqual(state.private.a.played, []);
  assert.deepEqual(state.private.b.played, []);
  startFirstRound(state);
  const first = state.public.firstUid, second = state.public.secondUid;
  submitElevenTile(state, first, 1, 4, 3000);
  assert.deepEqual(state.private[first].played, [4]);
  assert.deepEqual(state.private[second].played, []);
  state.private[second].tiles = [8];
  timeoutElevenTurn(state, 1, 'secondSubmit', state.public.turnDeadlineAt);
  assert.deepEqual(state.private[second].played, [8]);
  completeElevenPhase(state, state.public.revision, 63000);
  const nextFirst = state.public.firstUid, nextSecond = state.public.secondUid;
  state.private[nextFirst].tiles = [3];
  state.private[nextSecond].tiles = [5];
  timeoutElevenTurn(state, 2, 'firstSubmit', state.public.turnDeadlineAt);
  submitElevenTile(state, nextSecond, 2, 5, state.public.turnDeadlineAt - 1);
  assert.deepEqual(state.private[first].played, first === nextFirst ? [4, 3] : [4, 5]);
  assert.deepEqual(state.private[second].played, second === nextFirst ? [8, 3] : [8, 5]);
  assert.equal(JSON.stringify(state.public).includes('played'), false);
  const restarted = game();
  assert.deepEqual(restarted.private.a.played, []);
  assert.deepEqual(restarted.private.b.played, []);
  const stored = normalizeElevenGame(rtdbRoundTrip(restarted));
  assert.deepEqual(stored.private.a.played, []);
  assert.deepEqual(stored.private.b.played, []);
});
