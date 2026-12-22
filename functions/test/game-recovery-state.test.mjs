import assert from "node:assert/strict";
import test from "node:test";
import {finalizeGameMutation} from "../lib/game-interruption/game-mutation.js";
import {applyRecoveryReport, beginRecoveryPause, expireRecoveryCauses, extendRecoveryCause,
  hasIndependentPlayerRecovery, registerRecoveryFailure, reportStaleController, requestPreparationReconnect,
  tryResumeRecovery} from "../lib/game-interruption/recovery-state.js";

function fixture(deadline = 20000) {
  const room = {roomInstanceId: "room-one", status: "playing", controllerUid: "t",
    controllerCurrentConnectionId: "ct", controllerConnectionSeq: 1,
    players: {}, connections: {},
    game: {public: {gameType: "liars_poker", phase: "playing", status: "playing", revision: 1,
      gameInstanceId: "game-one", phaseSeq: 1, turnSeq: 1, dataSeq: 1, resumeEpoch: 0,
      turnDeadlineAt: deadline, updatedAt: 0, players: {}}, private: {}, server: {}}};
  for (const uid of ["t", "a", "b"]) {
    room.connections[uid] = {[`c${uid}`]: {roomInstanceId: "room-one", connectionSeq: 1,
      connected: true, lastSeen: 0, ...(uid === "t" ? {} : {membershipId: `member-${uid}`})}};
    if (uid !== "t") {
      room.players[uid] = {status: "active", membershipId: `member-${uid}`,
        currentConnectionId: `c${uid}`, connectionSeq: 1};
      room.game.public.players[uid] = {status: "alive"};
      room.game.private[uid] = {hand: [], _context: {gameInstanceId: "game-one", phaseSeq: 1, turnSeq: 1, dataSeq: 1}};
    }
  }
  return room;
}
function report(room, uid, seq = 1, state = "ready", context = true, now = 5000) {
  const pub = room.game.public;
  return applyRecoveryReport(room, {uid, role: uid === "t" ? "controller" : "player",
    ...(room.presenceProtocol ? {presenceProtocol: room.presenceProtocol} : {}),
    roomInstanceId: "room-one", membershipId: `member-${uid}`, connectionId: `c${uid}`,
    connectionSeq: 1, reportSeq: seq, state, screenUsable: true, assetsReady: true,
    gameInstanceId: pub.gameInstanceId,
    ...(context ? {gameInstanceId: pub.gameInstanceId, phaseSeq: pub.phaseSeq,
      turnSeq: pub.turnSeq, dataSeq: pub.dataSeq, resumeEpoch: pub.resumeEpoch} : {})}, now);
}

test("최초 게임 준비는 모든 기기 ready까지 입력을 막고 initialReadiness로 표시한다", () => {
  const room = fixture(null);
  room.game.public.phase = "dealing";
  room.game.private = {};
  finalizeGameMutation(room, undefined, 1000, "new-game");
  assert.equal(room.game.public.recovery.purpose, "initialReadiness");
  report(room, "t"); report(room, "a");
  assert.equal(room.game.public.recovery.paused, true);
  report(room, "b");
  assert.equal(room.game.public.recovery.paused, false);
});

for (const gameType of [
  'liars_poker',
  'final_call',
  'mafia',
  'holdem',
  'yut',
  'strategy_yut',
  'strategy_yut_edition',
  'russian_roulette',
  'eleven',
]) {
  test(`${gameType}: new protocol-2 game isolates phones but preserves controller pause`, () => {
    const room = fixture();
    room.presenceProtocol = 2;
    room.game.public.gameType = gameType;
    finalizeGameMutation(room, undefined, 1000, 'independent-game');
    assert.equal(room.game.server.playerRecoveryPolicy, 'independent-v1');
    assert.equal(room.game.server.startupRecovery, undefined);
    assert.equal(room.game.public.recovery.paused, true);
    assert.equal(report(room, 't').paused, false);
    const deadline = room.game.public.turnDeadlineAt;
    const before = structuredClone(room.game.public);
    for (const uid of ['a', 'b']) {
      room.connections[uid][`c${uid}`].connected = false;
      assert.equal(registerRecoveryFailure(room, uid, 'player', 6000), 'localOnly');
    }
    assert.deepEqual(room.game.public, before);
    registerRecoveryFailure(room, 't', 'controller', 7000, 'preparationFailed');
    assert.equal(room.game.public.recovery.paused, true);
    assert.equal(report(room, 't', 2, 'ready', true, 8000).paused, false, 'offline phones do not block controller recovery');
    assert.equal(room.game.public.turnDeadlineAt, deadline + 1000);
    assert.ok(deadline > 0);
  });
}

test('already running protocol-2 games retain the legacy barrier until a new game starts', () => {
  const room = fixture(); room.presenceProtocol = 2;
  registerRecoveryFailure(room, 'a', 'player', 1000);
  assert.equal(report(room, 't').paused, true);
  assert.equal(report(room, 'a').paused, true);
  assert.equal(report(room, 'b').paused, false);
  assert.equal(room.game.server.playerRecoveryPolicy, undefined);
});

test('Russian Roulette keeps the shared clock running when a player briefly disconnects', () => {
  const room = fixture();
  room.game.public.gameType = 'russian_roulette';
  room.game.server.playerRecoveryPolicy = 'independent-v1';
  assert.equal(hasIndependentPlayerRecovery(room), true);
  const deadline = room.game.public.turnDeadlineAt;
  assert.equal(registerRecoveryFailure(room, 'a', 'player', 1000), 'localOnly');
  assert.equal(room.game.public.recovery, undefined);
  assert.equal(room.game.public.turnDeadlineAt, deadline);
  assert.equal(registerRecoveryFailure(room, 't', 'controller', 1000), 'paused');
  assert.equal(room.game.public.recovery.paused, true);
});

test('startup readiness never revokes a healthy connection and legacy markers clear on lifecycle changes', () => {
  const room = fixture(); room.presenceProtocol = 2;
  finalizeGameMutation(room, undefined, 1000, 'first-game');
  report(room, 't');
  assert.equal(requestPreparationReconnect(room, {uid: 'a', role: 'player',
    membershipId: 'member-a', connectionId: 'ca', connectionSeq: 1}), false);
  assert.equal(room.connections.a.ca.connected, true);
  const marker = structuredClone(room.game.server.preparationReconnects);
  let before = structuredClone(room.game);
  room.game.public.round = 2;
  finalizeGameMutation(room, before, 6000, 'unused');
  assert.equal(room.game.server.playerRecoveryPolicy, 'independent-v1');
  assert.deepEqual(room.game.server.preparationReconnects, marker);
  before = structuredClone(room.game);
  room.game.public.startedAt = 7000;
  finalizeGameMutation(room, before, 7000, 'second-game');
  assert.equal(room.game.public.gameInstanceId, 'second-game');
  assert.equal(room.game.server.preparationReconnects, undefined);
  assert.equal(room.game.server.playerRecoveryPolicy, 'independent-v1');
  before = structuredClone(room.game);
  room.game.public.status = 'finished';
  finalizeGameMutation(room, before, 8000, 'unused');
  assert.equal(room.game.server.playerRecoveryPolicy, undefined);
  assert.equal(room.game.server.preparationReconnects, undefined);
});

for (const reason of ["disconnected", "preparationFailed"]) {
  test(`최초 준비 중 ${reason} 이후 원인이 해소돼도 recovery 목적은 보존한다`, () => {
    let room = fixture(null);
    room.game.public.phase = "dealing";
    room.game.private = {};
    finalizeGameMutation(room, undefined, 1000, "new-game");
    room = rtdbRoundTrip(room);
    registerRecoveryFailure(room, "a", "player", 2000, reason);
    assert.equal(room.game.public.recovery.purpose, "recovery");
    report(room, "a");
    assert.deepEqual(room.game.public.recovery.causes, {});
    assert.equal(room.game.public.recovery.paused, true);
    assert.equal(room.game.public.recovery.purpose, "recovery");
    report(room, "t"); report(room, "b");
    assert.equal(room.game.public.recovery.paused, false);
  });
}

test("다중 단절은 시간·마감을 한 번만 보관하고 마지막 필수 준비 뒤 재개한다", () => {
  const room = fixture();
  registerRecoveryFailure(room, "a", "player", 1000);
  const firstCause = structuredClone(room.game.public.recovery.causes["player:a"]);
  registerRecoveryFailure(room, "b", "player", 2000);
  registerRecoveryFailure(room, "t", "controller", 3000);
  assert.equal(room.game.server.recovery.timer.remainingMs, 19000);
  assert.deepEqual(room.game.public.recovery.causes["player:a"], firstCause);
  assert.equal(tryResumeRecovery(room, 4000), false, "connected만 true인 상태는 준비 증거 아님");
  report(room, "a"); report(room, "t");
  assert.equal(room.game.public.recovery.paused, true);
  report(room, "b");
  assert.equal(room.game.public.recovery.paused, false);
  assert.equal(room.game.public.turnDeadlineAt, 24000);
});

test("늦게 감지한 단절은 마지막 성공 heartbeat부터 타이머를 멈춘다", () => {
  const room = fixture(20000);
  registerRecoveryFailure(room, "a", "player", 15000, "disconnected", 2000);
  assert.equal(room.game.server.recovery.startedAt, 15000);
  assert.equal(room.game.public.recovery.pausedAt, 15000);
  assert.equal(room.game.server.recovery.timer.remainingMs, 18000);
});

for (const [gameType, phase, limit] of [
  ["liars_poker", "playing", 30000],
  ["liars_poker", "lastCardChallenge", 10000],
  ["final_call", "playing", 30000],
  ["final_call", "finalTurns", 30000],
]) {
  test(`${gameType}/${phase}: 이전 턴 heartbeat가 현재 제한 시간을 늘리지 않는다`, () => {
    const room = fixture(limit + 2000);
    Object.assign(room.game.public, {gameType, phase});
    registerRecoveryFailure(room, "a", "player", 5000, "disconnected", 0);
    assert.equal(room.game.server.recovery.timer.remainingMs, limit);
    registerRecoveryFailure(room, "b", "player", 6000, "disconnected", 5000);
    assert.equal(room.game.server.recovery.timer.remainingMs, limit, "추가 단절은 최초 보관 값을 유지");
    report(room, "a"); report(room, "b"); report(room, "t");
    assert.equal(room.game.public.recovery.paused, false);
    assert.equal(room.game.public.turnDeadlineAt, 5000 + limit);
  });
}

test("다른 게임의 긴 단계 시간과 이미 지난 마감은 그대로 보존한다", () => {
  const longPhase = fixture(92000);
  Object.assign(longPhase.game.public, {gameType: "mafia", phase: "discussion"});
  beginRecoveryPause(longPhase, 5000, 2000);
  assert.equal(longPhase.game.server.recovery.timer.remainingMs, 90000);
  const expired = fixture(1000);
  beginRecoveryPause(expired, 5000, 2000);
  assert.equal(expired.game.server.recovery.timer.remainingMs, 0);
});

test("추가 단절은 정상 기기의 같은 barrier 준비를 무효화하지 않는다", () => {
  const room = fixture(); beginRecoveryPause(room, 1000); report(room, "a");
  const epoch = room.game.public.resumeEpoch;
  registerRecoveryFailure(room, "b", "player", 2000);
  assert.equal(room.game.public.resumeEpoch, epoch);
  report(room, "b"); report(room, "t");
  assert.equal(room.game.public.recovery.paused, false);
});

test("failed는 최신 데이터 없이 수락하고 늦은 ready와 잘못된 높은 ready를 막는다", () => {
  const room = fixture();
  report(room, "a", 3, "failed", false);
  assert.equal(report(room, "a", 2).status, "ignored");
  assert.equal(report(room, "a", 4, "ready", false).status, "staleContext");
  assert.ok(room.game.public.recovery.causes["player:a"]);
  assert.equal(report(room, "a", 3).status, "ignored");
  report(room, "a", 5); report(room, "b"); report(room, "t");
  assert.equal(room.game.public.recovery.paused, false);
});

test("만료는 선택 상태만 만들고 한 번 연장은 서버 수락 시점에서 30초다", () => {
  const room = fixture(); registerRecoveryFailure(room, "a", "player", 1000);
  const incident = room.game.public.recovery.causes["player:a"].incidentId;
  assert.equal(expireRecoveryCauses(room, 61000), 1);
  assert.equal(room.game.public.status, "playing");
  assert.ok(room.players.a);
  assert.deepEqual(extendRecoveryCause(room, "a", incident, 70000), {status: "extended", deadlineAt: 100000});
  assert.equal(extendRecoveryCause(room, "a", incident, 100001).status, "notAllowed");
  assert.equal(expireRecoveryCauses(room, 100000), 1);
  assert.ok(room.players.a);
});

test("0과 마감 없음은 서로 다르게 보존되며 finished는 재개하지 않는다", () => {
  for (const deadline of [0, null, undefined]) {
    const room = fixture(deadline === undefined ? null : deadline);
    if (deadline === undefined) delete room.game.public.turnDeadlineAt;
    beginRecoveryPause(room, 1000);
    report(room, "a"); report(room, "b"); report(room, "t");
    assert.equal(room.game.public.turnDeadlineAt, deadline === 0 ? 5000 : null);
    room.game.public.status = "finished";
    assert.equal(tryResumeRecovery(room, 9000), false);
  }
});

test("dealing의 private 부재·죽은 참가자는 전체 barrier를 막지 않는다", () => {
  const room = fixture(); room.game.public.phase = "dealing"; room.game.private = {};
  room.game.public.players.b.status = "eliminated";
  assert.equal(registerRecoveryFailure(room, "b", "player", 1000), "localOnly");
  beginRecoveryPause(room, 1000); report(room, "a"); report(room, "t");
  assert.equal(room.game.public.recovery.paused, false);
});

function rtdbRoundTrip(value) {
  if(value===null||value===undefined)return undefined;
  if(typeof value!=='object')return value;
  const next=Object.fromEntries(Object.entries(value).map(([key,item])=>[key,rtdbRoundTrip(item)]).filter(([,item])=>item!==undefined));
  return Object.keys(next).length?next:undefined;
}
test('RTDB removal of null and empty maps preserves the initial barrier and timer none/zero distinction',()=>{
  for(const deadline of [null,1000]){
    let room=fixture(deadline);room.game.server.other='keep';beginRecoveryPause(room,1000);
    room=rtdbRoundTrip(room);
    assert.equal(room.game.public.recovery.causes,undefined);assert.equal(room.game.server.recovery.ready,undefined);
    assert.equal(tryResumeRecovery(room,2000),false);
    report(room,'t');room=rtdbRoundTrip(room);report(room,'a');room=rtdbRoundTrip(room);report(room,'b');
    assert.equal(room.game.public.recovery.paused,false);
    assert.equal(room.game.public.turnDeadlineAt,deadline===null?null:5000);
  }
});
test('RTDB missing cause/ready maps accept a later disconnect and preserve the original timer',()=>{
  let room=fixture();beginRecoveryPause(room,1000);room=rtdbRoundTrip(room);
  assert.equal(registerRecoveryFailure(room,'a','player',2000),'paused');
  assert.equal(room.game.server.recovery.timer.remainingMs,19000);
  assert.ok(room.game.public.recovery.causes['player:a']);
});

test('오래된 현재 controller heartbeat만 서버 중단으로 확정한다',()=>{
  const room=fixture();
  room.controllerConnected=true;
  room.controllerPresence={connected:true,lastSeen:1000};
  room.connections.t.ct.lastSeen=1000;
  assert.equal(reportStaleController(room,1000,21000).status,'notStale');
  assert.equal(reportStaleController(room,1000,21001).status,'disconnected');
  assert.equal(room.controllerPresence.connected,false);
  assert.equal(room.connections.t.ct.connected,false);
  assert.equal(room.game.public.recovery.paused,true);
  assert.ok(room.game.public.recovery.causes['controller:t']);
});

test('새 heartbeat와 새 controller 접속은 이전 stale 보고를 무시한다',()=>{
  const heartbeat=fixture();
  heartbeat.controllerConnected=true;
  heartbeat.controllerPresence={connected:true,lastSeen:2000};
  heartbeat.connections.t.ct.lastSeen=2000;
  assert.equal(reportStaleController(heartbeat,1000,30000).status,'staleContext');
  assert.equal(heartbeat.game.public.recovery,undefined);

  const connection=fixture();
  connection.controllerConnected=true;
  connection.controllerCurrentConnectionId='new';
  connection.controllerConnectionSeq=2;
  connection.controllerPresence={connected:true,lastSeen:3000};
  connection.connections.t.new={roomInstanceId:'room-one',connectionSeq:2,connected:true,lastSeen:3000};
  assert.equal(reportStaleController(connection,0,30000).status,'staleContext');
  assert.equal(connection.game.public.recovery,undefined);
});

test("러시안 룰렛 첫 턴 준비 대기는 시작 연출 시간까지 보관하고 이후 대기는 30초로 제한한다", () => {
  const first = fixture(1000 + 4380 + 30000);
  Object.assign(first.game.public, {gameType: "russian_roulette", phase: "selecting", round: 1});
  beginRecoveryPause(first, 1000, 1000, "initialReadiness");
  assert.equal(first.game.server.recovery.timer.remainingMs, 4380 + 30000);

  const later = fixture(1000 + 4380 + 30000);
  Object.assign(later.game.public, {gameType: "russian_roulette", phase: "selecting", round: 1});
  beginRecoveryPause(later, 1000, 1000, "recovery");
  assert.equal(later.game.server.recovery.timer.remainingMs, 30000);
});
