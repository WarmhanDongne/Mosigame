/* eslint-disable max-len, valid-jsdoc */
import {HttpsError} from "firebase-functions/v2/https";

/**
 * 결과 화면에서 바로 다시 시작할 수 있는 게임별 인원입니다.
 *
 * 다시 하기는 자리 배치 단계를 건너뛰므로, 방에 남아 있는 참가자만으로
 * 새 판을 만들 수 있는지를 이 표 하나로 판정합니다. 결과 화면 퇴장 뒤
 * 로비 복귀 판정도 같은 표를 사용해야 두 판정이 어긋나지 않습니다.
 */
const RESTARTABLE_PLAYER_COUNTS: Readonly<Record<string, (count: number) => boolean>> = {
  liars_poker: (count) => count >= 2 && count <= 6,
  russian_roulette: (count) => count >= 2 && count <= 8,
  eleven: (count) => count === 2,
  heavy_thirteen: (count) => count >= 4 && count <= 7,
  mafia: (count) => count >= 5 && count <= 8,
  final_call: (count) => count === 4 || count === 6,
};

/** 다시 하기를 인원 때문에 거부할 때의 서버 메시지입니다(로그 확인용). */
export const RESTART_INSUFFICIENT_PLAYERS_MESSAGE = "인원이 부족해 다시 시작할 수 없습니다.";

/** 이 게임이 다시 시작 가능 인원 정책을 갖고 있는지입니다. */
export function hasRestartPlayerPolicy(gameId: unknown): boolean {
  return typeof gameId === "string" &&
    Object.prototype.hasOwnProperty.call(RESTARTABLE_PLAYER_COUNTS, gameId);
}

/** 정책이 있는 게임에서 이 인원으로 다시 시작할 수 있는지입니다. */
export function canRestartWithPlayerCount(gameId: string, count: number): boolean {
  const rule = RESTARTABLE_PLAYER_COUNTS[gameId];
  if (!rule) throw new Error(`다시 시작 인원 정책이 없는 게임입니다: ${gameId}`);
  return rule(count);
}

/** 다시 시작할 수 없는 인원이면 공통 메시지로 거부합니다. */
export function assertRestartPlayerCount(gameId: string, count: number): void {
  if (!canRestartWithPlayerCount(gameId, count)) {
    throw new HttpsError("failed-precondition", RESTART_INSUFFICIENT_PLAYERS_MESSAGE, {
      reason: "insufficientPlayers",
    });
  }
}

/**
 * 앉은 순서를 유지한 채 자리 번호를 0부터 빈틈없이 다시 매깁니다.
 *
 * 퇴장은 나간 사람만 지우므로 남은 자리 번호에 빈틈이 생깁니다(0, 2, 3, 4).
 * 다시 하기는 이 값을 그대로 쓰므로 새 판을 만들기 전에 0, 1, 2, 3으로
 * 바꿉니다. 같은 번호가 있으면 uid 순으로 정해 결과가 항상 같습니다.
 * 입력 객체는 바꾸지 않고 새 객체를 돌려줍니다.
 */
export function compactSeatIndexes<T extends {uid: string; seatIndex: number}>(players: readonly T[]): T[] {
  return [...players]
    .sort((left, right) => left.seatIndex - right.seatIndex || left.uid.localeCompare(right.uid))
    .map((player, seatIndex) => ({...player, seatIndex}));
}

/**
 * 다시 하기가 새 판에 넣을 방 참가자 수입니다.
 *
 * 각 게임의 시작 함수가 고르는 대상(활성 상태의 player)과 같아야 합니다.
 * 결과 화면 퇴장 뒤 로비 복귀 판정이 이 값을 씁니다.
 */
export function restartCandidateCount(players: unknown): number {
  if (!players || typeof players !== "object") return 0;
  return Object.values(players as Record<string, unknown>).filter((value) => {
    const player = value as {role?: unknown; status?: unknown} | null;
    return player?.role === "player" && player.status === "active";
  }).length;
}

/** 방이 대기실로 돌아가 다시 하기를 거부할 때의 서버 메시지입니다(로그 확인용). */
export const RESTART_ROOM_RETURNED_MESSAGE = "방이 대기실로 돌아가 다시 시작할 수 없습니다.";

/**
 * 다시 하기 직전에 방이 아직 게임 중이거나 결과 화면인지 확인합니다.
 *
 * 결과 화면 퇴장으로 방이 대기실로 돌아가면 이전 판의 데이터가 지워집니다.
 * 그 뒤 도착한 다시 하기는 새 판을 만들지 않고 같은 이유로 거부합니다.
 * 사전 조회와 트랜잭션 안에서 모두 부릅니다.
 */
export function assertRoomCanRestart(room: {status?: unknown; game?: unknown} | null | undefined): void {
  const status = room?.status;
  const gameStatus = (room?.game as {public?: {status?: unknown}} | undefined)?.public?.status;
  const returned = status === "waiting" || status === "closed" || status === "terminal" ||
    (gameStatus !== "playing" && gameStatus !== "finished");
  if (returned) {
    throw new HttpsError("failed-precondition", RESTART_ROOM_RETURNED_MESSAGE, {
      reason: "roomReturnedToWaiting",
    });
  }
}
