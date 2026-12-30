// 게임 명령 하나와 같은 DB 일을 한 번 하고 걸린 시간을 돌려줍니다.
//
// 실제 게임 명령은 `functions/src/room/room-transaction.ts`의 `runPrimedTransaction`으로
// 방을 한 번 받은 뒤 transaction으로 고칩니다. 여기서도 같은 순서로 합니다.
const PROBE_PROJECT = "ban-pick-simulator";
const PROBE_ROOT = "regionProbe";
const MAX_KILOBYTES = 200;

/** 방 하나만 한 가짜 데이터입니다. 실제 방이나 사람 정보는 쓰지 않습니다. */
function sampleRoom(kilobytes) {
  const row = "x".repeat(100);
  return {revision: 0, rows: Array.from({length: kilobytes * 10}, () => row)};
}

function parseKilobytes(value) {
  const kilobytes = Number(value ?? 40);
  if (!Number.isInteger(kilobytes) || kilobytes < 1 || kilobytes > MAX_KILOBYTES) {
    throw new Error(`kilobytes는 1부터 ${MAX_KILOBYTES}까지입니다.`);
  }
  return kilobytes;
}

async function primedTransaction(ref, update) {
  let listener;
  const first = new Promise((resolve, reject) => {
    listener = resolve;
    ref.on("value", listener, reject);
  });
  try {
    await first;
    return await ref.transaction(update);
  } finally {
    ref.off("value", listener);
  }
}

async function runProbe(database, region, body, now = () => performance.now()) {
  const ref = database.ref(`${PROBE_ROOT}/${region}`);
  if (body.action === "prepare") {
    await ref.set(sampleRoom(parseKilobytes(body.kilobytes)));
    return {region, prepared: true};
  }
  if (body.action === "cleanup") {
    await ref.remove();
    return {region, removed: true};
  }
  if (body.action !== "measure") throw new Error("action은 prepare, measure, cleanup 중 하나입니다.");
  const startedAt = now();
  const result = await primedTransaction(ref, (room) => {
    if (!room) return room;
    room.revision += 1;
    return room;
  });
  return {region, databaseMs: now() - startedAt, revision: result.snapshot.val()?.revision ?? null};
}

module.exports = {PROBE_PROJECT, PROBE_ROOT, runProbe};
