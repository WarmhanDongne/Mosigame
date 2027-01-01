/* eslint-disable valid-jsdoc, require-jsdoc */

import {HttpsError} from "firebase-functions/v2/https";

import {isSafeRecordKey} from "../../common/own-entry.js";
import {assertControllerSession} from "../../room/controller-session.js";
import {LiarsPokerGameState, RealtimeRoom} from "./types.js";
import {CLIENT_ID_PATTERN} from "../../common/request-checks.js";


/** 한 턴에 제출할 고유 카드 ID 1~3개를 검증합니다. */
export function parseCardIds(value: unknown): string[] {
  if (!Array.isArray(value) || value.length < 1 || value.length > 3) {
    throw new HttpsError(
      "invalid-argument",
      "카드는 한 번에 1~3장 제출해야 합니다.",
    );
  }
  const cardIds = value.map((cardId) => {
    if (typeof cardId !== "string" || !CLIENT_ID_PATTERN.test(cardId) ||
        !isSafeRecordKey(cardId)) {
      throw new HttpsError("invalid-argument", "올바르지 않은 카드 ID입니다.");
    }
    return cardId;
  });
  if (new Set(cardIds).size !== cardIds.length) {
    throw new HttpsError("invalid-argument", "같은 카드를 중복 제출했습니다.");
  }
  return cardIds;
}

/** 진행 중인 게임 상태를 반환합니다. */
export function requireGame(
  room: RealtimeRoom,
  options: {allowInterruption?: boolean} = {},
): LiarsPokerGameState {
  if (!room.game) {
    throw new HttpsError("failed-precondition", "진행 중인 게임이 없습니다.");
  }
  if (room.game.public.interruption && !options.allowInterruption) {
    throw new HttpsError(
      "failed-precondition",
      "플레이어 연결 확인 중에는 게임을 진행할 수 없습니다.",
    );
  }
  return room.game;
}

/** 현재 기기가 이 방을 만든 아이패드 컨트롤러인지 확인합니다. */
export function assertController(
  room: RealtimeRoom,
  uid: string,
  controllerSessionId: unknown,
): void {
  assertControllerSession(room, uid, controllerSessionId);
}

export function assertRoomExists(room: unknown): void {
  if (!room) {
    throw new HttpsError(
      "not-found",
      "방을 찾을 수 없습니다.",
    );
  }
}

export function assertPlayerExists(player: unknown): void {
  if (!player) {
    throw new HttpsError(
      "not-found",
      "플레이어를 찾을 수 없습니다.",
    );
  }
}

export function assertPlayerAlive(
  status: string,
): void {
  if (status !== "alive") {
    throw new HttpsError(
      "failed-precondition",
      "탈락한 플레이어입니다.",
    );
  }
}

export function assertPlayerTurn(
  turnUid: string,
  uid: string,
): void {
  if (turnUid !== uid) {
    throw new HttpsError(
      "failed-precondition",
      "현재 턴이 아닙니다.",
    );
  }
}

export function assertGameStatus(
  currentStatus: string,
  expectedStatus: string,
): void {
  if (currentStatus !== expectedStatus) {
    throw new HttpsError(
      "failed-precondition",
      `현재 게임 상태는 '${expectedStatus}'가 아닙니다.`,
    );
  }
}
