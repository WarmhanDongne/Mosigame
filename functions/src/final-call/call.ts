import {
  runGameCommandTransaction,
} from "../game-interruption/game-command-transaction.js";
/* eslint-disable max-len, brace-style, block-spacing */

import {getDatabase} from "firebase-admin/database";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {finalCallProcessed, recordFinalCallCommand} from "./commands.js";
import {
  continueFinalCallTurn,
  orderedAlivePlayers,
  resolveFinalCallFourCardCall,
  resolveFinalCallRound,
} from "./game.js";
import {FinalCallRoom} from "./types.js";
import {assertFinalCallTurn, requireFinalCallGame} from "./validation.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {
  parseCommandId,
  parseRoomCode,
  requireUid,
} from "../common/request-checks.js";

type Data = {
  roomCode?: unknown;
  commandId?: unknown;
  /** 콜드스타트를 미리 없애기 위한 예열 호출입니다. */
  warmup?: unknown;
};

export const game_final_call_declare = onCall<Data>({region: FUNCTIONS_REGION}, async (request) => {
  // 예열 호출은 아무것도 하지 않고 즉시 돌아갑니다. 첫 조작이 느려지지 않게
  // 게임 진입 때 미리 한 번 부릅니다(라이어스 포커와 같은 방식).
  if (request.data?.warmup === true) {
    return {success: true, type: "warmup"};
  }
  const uid = requireUid(request.auth?.uid);
  const roomCode = parseRoomCode(request.data?.roomCode);
  const commandId = parseCommandId(request.data?.commandId);
  const roomRef = getDatabase().ref(`rooms/${roomCode}`);
  let response: Record<string, unknown> | null = null;
  const transaction = await runGameCommandTransaction(roomRef, request, "game_final_call_declare", (raw, transactionNow) => {
    if (raw === null) return raw;
    const room = raw as FinalCallRoom;
    const game = requireFinalCallGame(room);
    const previous = finalCallProcessed(game, commandId);
    if (previous) { response = previous; return room; }
    assertFinalCallTurn(game, uid);
    // Realtime Database는 null 필드를 저장하지 않아 읽을 때 undefined가 됩니다.
    if (game.public.phase !== "playing" || game.public.pendingDrawUid) {
      throw new HttpsError("failed-precondition", "현재 CALL을 선언할 수 없습니다.");
    }
    const pending = orderedAlivePlayers(game.public.players)
      .map((player) => player.uid).filter((playerUid) => playerUid !== uid);
    const now = transactionNow;
    // 포카드로 CALL하면 다른 사람의 마지막 교체·최종 제출 없이 바로
    // 선언자의 네 장만 공개하고 정산한 뒤 다음 라운드로 넘어갑니다.
    if (resolveFinalCallFourCardCall(game, uid, now)) {
      response = {success: true, type: "fourCardCalled", callerUid: uid,
        turnUid: game.public.turnUid};
      recordFinalCallCommand(game, commandId, uid, "fourCardCalled", now, response);
      return room;
    }
    game.public.callerUid = uid;
    game.public.finalTurnPendingUids = pending;
    if (pending.length === 0) {
      resolveFinalCallRound(game, now, false);
    } else {
      // CALL과 선언자의 최종 조합 선택도 한 턴이라 남은 시간을 이어 씁니다.
      continueFinalCallTurn(game, "callerSubmit", uid, now);
    }
    response = {success: true, type: "called", callerUid: uid,
      turnUid: game.public.turnUid};
    recordFinalCallCommand(game, commandId, uid, "called", now, response);
    return room;
  }, () => response);
  response = transaction.operationResult ?? response;
  if (!transaction.committed || !response) {
    throw new HttpsError("aborted", "CALL을 처리하지 못했습니다.");
  }
  return response;
});
