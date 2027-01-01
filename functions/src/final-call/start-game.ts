import {
  replayGameCommandFromRoom,
  runGameCommandTransaction,
} from "../game-interruption/game-command-transaction.js";
/* eslint-disable max-len */

import {getDatabase} from "firebase-admin/database";
import {HttpsError, onCall} from "firebase-functions/v2/https";

import {createFinalCallPlayers, createInitialFinalCallGame} from "./game.js";
import {FinalCallRoom} from "./types.js";
import {assertFinalCallController} from "./validation.js";
import {
  assertStartGameSnapshot,
  startGameFingerprint,
} from "../common/start-game-transaction.js";
import {assertRoomCanRestart} from "../common/restart-players.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {parseRoomCode, requireUid} from "../common/request-checks.js";

type StartData = {
  roomCode?: unknown;
  restart?: unknown;
  controllerSessionId?: unknown;
};

export const game_final_call_start_game = onCall<StartData>(
  {region: FUNCTIONS_REGION},
  async (request) => {
    const uid = requireUid(request.auth?.uid);
    const roomCode = parseRoomCode(request.data?.roomCode);
    const restart = request.data?.restart === true;
    const roomRef = getDatabase().ref(`rooms/${roomCode}`);
    const room = (await roomRef.get()).val() as FinalCallRoom | null;
    const replay = replayGameCommandFromRoom(room, request, "game_final_call_start_game");
    if (replay) return replay;
    if (!room) throw new HttpsError("not-found", "방을 찾을 수 없습니다.");
    const startFingerprint = startGameFingerprint(room);
    assertFinalCallController(room, uid, request.data?.controllerSessionId);
    // 결과 화면 퇴장으로 방이 이미 대기실로 돌아갔으면 새 판을 만들지 않습니다.
    if (restart) assertRoomCanRestart(room);
    if (room.selectedGame !== "final_call") {
      throw new HttpsError("failed-precondition", "Final Call이 선택되지 않았습니다.");
    }
    if (!restart && room.status !== "seating") {
      throw new HttpsError(
        "failed-precondition",
        "자리 배치를 시작한 뒤 게임을 시작해주세요.",
      );
    }
    const players = await createFinalCallPlayers(room.players, {restart});
    const game = createInitialFinalCallGame(players, Date.now());
    const transaction = await runGameCommandTransaction(roomRef, request, "game_final_call_start_game", (current) => {
      if (current === null) return current;
      const currentRoom = current as FinalCallRoom;
      assertFinalCallController(
        currentRoom,
        uid,
        request.data?.controllerSessionId,
      );
      if (restart) assertRoomCanRestart(currentRoom);
      assertStartGameSnapshot(startFingerprint, currentRoom);
      if (currentRoom.game?.public?.status === "playing" && !restart) return;
      currentRoom.game = game;
      return currentRoom;
    }, () => ({success: true, roomCode, turnUid: game.public.turnUid}));
    if (!transaction.committed) {
      throw new HttpsError("already-exists", "이미 게임이 진행 중입니다.");
    }
    return transaction.operationResult ?? {success: true, roomCode, turnUid: game.public.turnUid};
  },
);
