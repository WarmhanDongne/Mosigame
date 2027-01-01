import {
  runGameCommandTransaction,
} from "../game-interruption/game-command-transaction.js";
import {getDatabase} from "firebase-admin/database";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {
  recordLiarsPokerTransition,
} from "../game-interruption/transition-diagnostics.js";

import {RealtimeRoom, TURN_DURATION_MS} from "./common/types.js";
import {
  hasIndependentPlayerRecovery, RecoveryRoom,
} from "../game-interruption/recovery-state.js";
import {
  assertController,
  assertGameStatus,
  assertRoomExists,
  requireGame,
} from "./common/validator.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {parseRoomCode, requireUid} from "../common/request-checks.js";

type CompleteDealingData = {
  roomCode?: unknown;
  controllerSessionId?: unknown;
};

/** 태블릿 카드 배분 연출이 끝난 뒤 휴대폰의 첫 턴을 엽니다. */
export const game_liars_poker_complete_dealing = onCall<CompleteDealingData>(
  {region: FUNCTIONS_REGION},
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const roomCode = parseRoomCode(request.data?.roomCode);
    const roomRef = getDatabase().ref(`rooms/${roomCode}`);
    let response: Record<string, unknown> | null = null;

    const transaction = await runGameCommandTransaction(
      roomRef, request, "game_liars_poker_complete_dealing",
      (rawRoom, transactionNow) => {
        assertRoomExists(rawRoom);
        const room = rawRoom as RealtimeRoom;
        assertController(room, uid, request.data?.controllerSessionId);

        const game = requireGame(room);
        assertGameStatus(game.public.status, "playing");

        // 네트워크 재시도로 같은 완료 요청이 들어와도 성공으로 처리합니다.
        if (game.public.phase === "playing") {
          response = {
            success: true,
            type: "dealingAlreadyCompleted",
            revision: game.public.revision,
            turnUid: game.public.turnUid,
          };
          return room;
        }

        if (game.public.phase !== "dealing") {
          throw new HttpsError(
            "failed-precondition",
            "카드 배분을 완료할 수 있는 단계가 아닙니다.",
          );
        }

        const pendingHands = game.server.pendingHands;
        if (!pendingHands || Object.keys(pendingHands).length === 0) {
          throw new HttpsError(
            "failed-precondition",
            "배분할 플레이어 손패가 없습니다.",
          );
        }

        const now = transactionNow;
        // 손패 공개와 플레이 시작 상태를 같은 트랜잭션에서 반영합니다.
        game.private = pendingHands;
        delete game.server.pendingHands;
        game.public.phase = "playing";
        // A backgrounded first player cannot leave everyone without a deadline.
        // ready_turn remains idempotent and must not restart this clock later.
        const independent = hasIndependentPlayerRecovery(
          room as unknown as RecoveryRoom,
        );
        game.public.turnDeadlineAt = independent ?
          now + TURN_DURATION_MS : null;
        game.public.isFirstTurnReady = independent;
        game.public.revision += 1;
        game.public.updatedAt = now;

        response = {
          success: true,
          type: "dealingCompleted",
          revision: game.public.revision,
          turnUid: game.public.turnUid,
        };
        return room;
      }, () => response);
    response = transaction.operationResult ?? response;

    if (!transaction.committed || !response) {
      throw new HttpsError("aborted", "카드 배분을 완료하지 못했습니다.");
    }
    recordLiarsPokerTransition(
      "completeDealing", request.data, response,
      () => transaction.snapshot.val(),
    );
    return response;
  },
);
