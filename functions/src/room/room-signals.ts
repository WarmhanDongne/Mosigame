/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {randomUUID} from "node:crypto";
import {getDatabase} from "firebase-admin/database";
import {getFirestore} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {assertControllerSession, ControllerSessionRoom} from "./controller-session.js";
import {getGameCatalog, runtimeGameId} from "./game-catalog.js";
import {runPrimedTransaction} from "./room-transaction.js";
import {assertRoomTarget, SessionRoom} from "./session-contract.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {MINUTE_MS, SECOND_MS} from "../common/time.js";
import {parseRoomCode, requireUid} from "../common/request-checks.js";

// =========================================================================
// 휴대폰과 태블릿이 방 안에서 주고받는 짧은 신호입니다.
//
//   rooms/{code}/seatSignals/{uid}      내 자리 보기를 누른 시각 → 태블릿이 읽음
//   rooms/{code}/payRequests/{payerUid} 태블릿이 부탁한 결제 → 그 사람만 읽음
// =========================================================================

/** 연달아 눌러도 태블릿이 계속 흔들리지 않게 합니다. */
export const SEAT_SIGNAL_COOLDOWN_MS = 1 * SECOND_MS;
export const PAY_REQUEST_LIFETIME_MS = 3 * MINUTE_MS;

export type PayRequestStatus = "sent" | "paying" | "done" | "declined" | "failed" | "canceled";
export interface PayRequest {
  id: string;
  gameId: string;
  status: PayRequestStatus;
  createdAt: number;
  expiresAt: number;
  updatedAt: number;
}
export type SignalRoom = SessionRoom & ControllerSessionRoom & {
  seatSignals?: Record<string, number>;
  payRequests?: Record<string, PayRequest>;
};

function assertActivePlayer(room: SignalRoom, uid: string): void {
  const player = room.players?.[uid] as {role?: string; status?: string} | undefined;
  if (!player || (player.role ?? "player") !== "player" || (player.status ?? "active") !== "active") {
    throw new HttpsError("permission-denied", "현재 방 참가 자격이 없습니다.");
  }
}

/** 자리를 맞추는 동안 태블릿에서 내 캐릭터를 흔들어 달라고 알립니다. */
export function applySeatSignal(room: SignalRoom, uid: string, now: number): boolean {
  assertActivePlayer(room, uid);
  if (room.status !== "seating") {
    throw new HttpsError("failed-precondition", "자리를 맞추는 중이 아닙니다.");
  }
  if (now - (room.seatSignals?.[uid] ?? 0) < SEAT_SIGNAL_COOLDOWN_MS) return false;
  room.seatSignals = {...room.seatSignals, [uid]: now};
  return true;
}

const OPEN = new Set<PayRequestStatus>(["sent", "paying"]);

function isOpen(request: PayRequest | undefined, now: number): request is PayRequest {
  return !!request && OPEN.has(request.status) && request.expiresAt > now;
}

/** 한 번에 한 사람에게만 부탁합니다. 앞선 부탁이 남아 있으면 거둡니다. */
export function openPayRequest(
  room: SignalRoom, input: {id: string; gameId: string; payerUid: string; now: number},
): PayRequest {
  const {id, gameId, payerUid, now} = input;
  assertActivePlayer(room, payerUid);
  if (room.status !== "waiting" && room.status !== "finished") {
    throw new HttpsError("failed-precondition", "대기실에서만 결제를 부탁할 수 있습니다.");
  }
  const requests = {...room.payRequests};
  for (const [uid, request] of Object.entries(requests)) {
    if (request.status === "paying" && request.expiresAt > now) {
      throw new HttpsError("failed-precondition", "이미 결제가 진행 중입니다.");
    }
    if (OPEN.has(request.status)) requests[uid] = {...request, status: "canceled", updatedAt: now};
  }
  const request: PayRequest = {
    id, gameId, status: "sent", createdAt: now, updatedAt: now, expiresAt: now + PAY_REQUEST_LIFETIME_MS,
  };
  room.payRequests = {...requests, [payerUid]: request};
  return request;
}

/** 부탁받은 사람이나 태블릿이 상태를 바꿉니다. 끝난 부탁은 되살리지 않습니다. */
export function updatePayRequest(
  room: SignalRoom, input: {id: string; payerUid: string; status: PayRequestStatus; now: number},
): PayRequest {
  const current = room.payRequests?.[input.payerUid];
  if (!current || current.id !== input.id) {
    throw new HttpsError("not-found", "결제 요청을 찾을 수 없습니다.");
  }
  if (current.status === input.status) return current;
  if (!isOpen(current, input.now)) {
    throw new HttpsError("failed-precondition", "이미 끝난 결제 요청입니다.");
  }
  const next = {...current, status: input.status, updatedAt: input.now};
  room.payRequests = {...room.payRequests, [input.payerUid]: next};
  return next;
}

function parseText(value: unknown, pattern: RegExp, message: string): string {
  if (typeof value !== "string" || !pattern.test(value)) throw new HttpsError("invalid-argument", message);
  return value;
}
const parseGame = (value: unknown) => runtimeGameId(parseText(value, /^[a-z0-9_-]{1,64}$/, "올바른 게임 ID가 아닙니다."));
const parsePayer = (value: unknown) => parseText(value, /^[A-Za-z0-9_-]{1,128}$/, "결제할 사람을 골라주세요.");
const parseRequestId = (value: unknown) => parseText(value, /^[0-9a-f-]{36}$/, "결제 요청을 확인해주세요.");

async function changeRoom<T>(data: Record<string, unknown> | undefined, action: (room: SignalRoom, now: number) => T): Promise<T> {
  const roomCode = parseRoomCode(data?.roomCode);
  const now = Date.now();
  let value: {result: T} | null = null;
  const written = await runPrimedTransaction(getDatabase().ref(`rooms/${roomCode}`), (raw) => {
    value = null;
    if (!raw) throw new HttpsError("not-found", "방을 찾을 수 없습니다.");
    const room = raw as SignalRoom;
    assertRoomTarget(room, data?.roomInstanceId, data?.presenceProtocol);
    if (room.status === "closed" || room.status === "terminal") {
      throw new HttpsError("failed-precondition", "종료된 방입니다.");
    }
    value = {result: action(room, now)};
    return room;
  });
  if (!written.committed || !value) throw new HttpsError("aborted", "요청을 저장하지 못했습니다.");
  return (value as {result: T}).result;
}

/**
 * 남의 보유 게임을 보기 전에 부른 태블릿과 결제할 사람이 이 방에 맞는지 확인합니다.
 * 방과 무관한 사람이 누가 무엇을 샀는지 알아낼 수 없게 합니다.
 */
async function assertPaymentTarget(data: Record<string, unknown> | undefined, uid: string, payerUid: string): Promise<void> {
  const room = (await getDatabase().ref(`rooms/${parseRoomCode(data?.roomCode)}`).get()).val() as SignalRoom | null;
  if (!room) throw new HttpsError("not-found", "방을 찾을 수 없습니다.");
  assertRoomTarget(room, data?.roomInstanceId, data?.presenceProtocol);
  assertControllerSession(room, uid, data?.controllerSessionId);
  assertActivePlayer(room, payerUid);
}

async function ownsGame(uid: string, gameId: string): Promise<boolean> {
  const owned = (await getFirestore().collection("users").doc(uid).get()).data()?.ownedGames;
  return Array.isArray(owned) && owned.includes(gameId);
}

export const showRealtimeRoomSeat = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const shown = await changeRoom(request.data, (room, now) => applySeatSignal(room, uid, now));
  return {success: true, shown};
});

export const requestRealtimeRoomPayment = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const gameId = parseGame(request.data?.gameId);
  const payerUid = parsePayer(request.data?.payerUid);
  const game = (await getGameCatalog(gameId)).data();
  if (!game || game.accessType !== "paid" || game.storeVisible !== true) {
    throw new HttpsError("failed-precondition", "살 수 있는 게임이 아닙니다.");
  }
  await assertPaymentTarget(request.data, uid, payerUid);
  if (await ownsGame(payerUid, gameId)) {
    throw new HttpsError("already-exists", "이미 가지고 있는 게임입니다.");
  }
  const id = randomUUID();
  const created = await changeRoom(request.data, (room, now) => {
    assertControllerSession(room, uid, request.data?.controllerSessionId);
    return openPayRequest(room, {id, gameId, payerUid, now});
  });
  return {success: true, request: created};
});

export const cancelRealtimeRoomPayment = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const payerUid = parsePayer(request.data?.payerUid);
  const id = parseRequestId(request.data?.requestId);
  const updated = await changeRoom(request.data, (room, now) => {
    assertControllerSession(room, uid, request.data?.controllerSessionId);
    // 이미 결제 창을 연 사람의 결제는 태블릿에서 되돌리지 않습니다.
    if (room.payRequests?.[payerUid]?.status === "paying") {
      throw new HttpsError("failed-precondition", "결제가 진행 중이라 취소할 수 없습니다.");
    }
    return updatePayRequest(room, {id, payerUid, status: "canceled", now});
  });
  return {success: true, request: updated};
});

/** 부탁받은 휴대폰의 답입니다. `done`은 서버의 보유 게임을 확인한 뒤에만 받습니다. */
export const respondRealtimeRoomPayment = onCall({region: FUNCTIONS_REGION}, async (request) => {
  const uid = requireUid(request.auth?.uid);
  const id = parseRequestId(request.data?.requestId);
  const status = request.data?.status;
  if (!["paying", "declined", "failed", "done"].includes(status)) {
    throw new HttpsError("invalid-argument", "결제 요청 상태를 확인해주세요.");
  }
  const owned = status === "done" ?
    (await getFirestore().collection("users").doc(uid).get()).data()?.ownedGames : null;
  const updated = await changeRoom(request.data, (room, now) => {
    assertActivePlayer(room, uid);
    if (status === "done" && !(Array.isArray(owned) && owned.includes(room.payRequests?.[uid]?.gameId))) {
      throw new HttpsError("failed-precondition", "아직 구매가 확인되지 않았습니다.");
    }
    return updatePayRequest(room, {id, payerUid: uid, status, now});
  });
  return {success: true, request: updated};
});
