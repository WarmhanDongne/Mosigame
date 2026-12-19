/* eslint-disable max-len, valid-jsdoc */
import {
  canRestartWithPlayerCount,
  hasRestartPlayerPolicy,
  restartCandidateCount,
} from "../common/restart-players.js";
import {applyWaitingGameSelection} from "./room-seating-policy.js";

/** 서버가 결과 화면의 방을 대기실로 되돌린 이유입니다. */
export const ROOM_RETURN_REASON_INSUFFICIENT_PLAYERS = "insufficientPlayers";

export type FinishedReturnRoom = {
  status?: string;
  selectedGame?: string;
  game?: unknown;
  players?: unknown;
  finishedAt?: number;
  retainUntil?: number;
  lastReturnReason?: string;
  updatedAt?: number;
};

/** 퇴장을 반영하기 전, 방이 결과 화면(게임 종료) 상태인지입니다. */
export function isRoomShowingResult(room: FinishedReturnRoom | null | undefined): boolean {
  const gameStatus = (room?.game as {public?: {status?: unknown}} | undefined)?.public?.status;
  return gameStatus === "finished" &&
    room?.status !== "waiting" && room?.status !== "seating" &&
    room?.status !== "closed" && room?.status !== "terminal";
}

/**
 * 결과 화면에서 퇴장이 반영된 뒤, 남은 인원으로 다시 시작할 수 없으면 방을
 * 대기실로 즉시 되돌립니다. 퇴장과 같은 트랜잭션 안에서 부릅니다.
 *
 * `wasShowingResult`는 퇴장을 반영하기 **전** 상태입니다. 게임 중 퇴장으로
 * 게임이 끝난 경우는 기존 인원 부족 종료 흐름(안내 뒤 화면 닫기)의 몫이므로
 * 여기서 되돌리지 않습니다.
 *
 * @returns 대기실로 되돌렸으면 true.
 */
export function returnFinishedRoomIfInsufficient(
  room: FinishedReturnRoom,
  wasShowingResult: boolean,
  now: number,
): boolean {
  if (!wasShowingResult || !isRoomShowingResult(room)) return false;
  if (!hasRestartPlayerPolicy(room.selectedGame)) return false;
  if (canRestartWithPlayerCount(room.selectedGame as string, restartCandidateCount(room.players))) {
    return false;
  }
  applyWaitingGameSelection(room, null);
  room.lastReturnReason = ROOM_RETURN_REASON_INSUFFICIENT_PLAYERS;
  room.updatedAt = now;
  return true;
}
