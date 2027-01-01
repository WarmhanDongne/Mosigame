/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {getDatabase} from "firebase-admin/database";
import {CallableRequest, HttpsError, onCall} from "firebase-functions/v2/https";
import {leaveSessionRequest} from "../game-interruption/leave-request.js";
import {replayGameCommandFromRoom, runGameCommandTransaction} from "../game-interruption/game-command-transaction.js";
import {assertControllerSession} from "../room/controller-session.js";
import {runRoomGameMutation} from "./game-callable.js";
import {assertRestartPlayerCount, assertRoomCanRestart, compactSeatIndexes} from "./restart-players.js";
import {assertStartGameSnapshot, startGameFingerprint} from "./start-game-transaction.js";
import {FUNCTIONS_REGION} from "./regions.js";
import {parseRoomCode, requireUid} from "./request-checks.js";

// =========================================================================
// 게임마다 똑같은 시작·종료·나가기와, 참가자/태블릿 명령의 권한 검사입니다.
// 게임은 규칙(순수 함수)만 넘기고 자기만의 명령을 player·controller로 만듭니다.
// =========================================================================


export interface StartPlayer {
  uid: string;
  nickname: string;
  characterId: string;
  seatIndex: number;
}
type Data = Record<string, unknown> & {roomCode?: unknown; restart?: unknown; controllerSessionId?: unknown};
type PlayableGame = {public: {gameType: string; status: string}};
type GameRoom<Game> = {
  controllerUid?: string;
  controllerSessionId?: string;
  status?: string;
  selectedGame?: string;
  players?: Record<string, Record<string, unknown>>;
  game?: Game;
};

export interface RoomGameRules<Game extends PlayableGame> {
  gameId: string;
  /** 함수 이름의 앞부분입니다(`game_<이름>`). */
  prefix: string;
  create: (players: StartPlayer[], now: number) => Game;
  /** RTDB가 지운 빈 배열을 채웁니다. */
  normalize: (game: Game) => Game;
  /** 태블릿이 '게임 끝내기'를 눌렀을 때입니다. */
  finish: (game: Game, now: number) => void;
}

/** 방에 앉아 있는 활성 참가자를 자리 순서로 고릅니다. */
export function seatedPlayers(players: Record<string, Record<string, unknown>> | undefined): StartPlayer[] {
  return Object.entries(players ?? {})
    .filter(([, player]) => (player.role ?? "player") === "player" && (player.status ?? "active") === "active")
    .map(([uid, player]) => ({
      uid,
      nickname: String(player.nickname ?? "Player"),
      characterId: String(player.characterId ?? ""),
      seatIndex: Number(player.seatIndex),
    }))
    .filter((player) => Number.isInteger(player.seatIndex) && player.seatIndex >= 0)
    .sort((a, b) => a.seatIndex - b.seatIndex);
}

export function defineRoomGame<Game extends PlayableGame>(rules: RoomGameRules<Game>) {
  type Room = GameRoom<Game>;
  const {gameId, prefix} = rules;

  function requireGame(room: Room): Game {
    if (!room.game?.public || room.game.public.gameType !== gameId) {
      throw new HttpsError("failed-precondition", "게임이 시작되지 않았습니다.");
    }
    return rules.normalize(room.game);
  }

  async function mutate(
    request: CallableRequest<Data>, kind: string,
    action: (room: Room, uid: string, now: number, data: Data) => Record<string, unknown>,
  ) {
    const uid = requireUid(request.auth?.uid);
    const ref = getDatabase().ref(`rooms/${parseRoomCode(request.data?.roomCode)}`);
    const result = await runRoomGameMutation<Room>(ref, request, kind,
      (room, now) => action(room, uid, now, request.data ?? {}));
    return result.response;
  }

  /** 휴대폰 참가자의 명령입니다. */
  const player = (name: string, action: (game: Game, uid: string, now: number, data: Data) => Record<string, unknown> | void) =>
    onCall<Data>({region: FUNCTIONS_REGION}, (request) => mutate(request, `${prefix}_${name}`, (room, uid, now, data) => {
      if (!room.players?.[uid]) throw new HttpsError("permission-denied", "방 참가자만 조작할 수 있습니다.");
      return action(requireGame(room), uid, now, data) ?? {success: true};
    }));

  /** 진행하는 태블릿의 명령입니다. */
  const controller = (name: string, action: (game: Game, now: number, data: Data) => Record<string, unknown> | void) =>
    onCall<Data>({region: FUNCTIONS_REGION}, (request) => mutate(request, `${prefix}_${name}`, (room, uid, now, data) => {
      assertControllerSession(room, uid, data.controllerSessionId);
      return action(requireGame(room), now, data) ?? {success: true};
    }));

  const start = onCall<Data>({region: FUNCTIONS_REGION}, async (request) => {
    const kind = `${prefix}_start_game`;
    const uid = requireUid(request.auth?.uid);
    const roomCode = parseRoomCode(request.data?.roomCode);
    const ref = getDatabase().ref(`rooms/${roomCode}`);
    const snapshot = (await ref.get()).val() as Room | null;
    const replay = replayGameCommandFromRoom(snapshot as never, request, kind);
    if (replay) return replay;
    if (!snapshot) throw new HttpsError("not-found", "방을 찾을 수 없습니다.");
    const restart = request.data?.restart === true;
    const fingerprint = startGameFingerprint(snapshot as never);
    const check = (room: Room) => {
      assertControllerSession(room, uid, request.data?.controllerSessionId);
      // 결과 화면 퇴장으로 방이 이미 대기실로 돌아갔으면 새 판을 만들지 않습니다.
      if (restart) assertRoomCanRestart(room);
      if (room.selectedGame !== gameId) throw new HttpsError("failed-precondition", "선택한 게임과 일치하지 않습니다.");
      if (!restart && room.status !== "seating") throw new HttpsError("failed-precondition", "자리 배치를 먼저 완료해주세요.");
      // 설정의 '다시 시작'은 진행 중에도 누를 수 있습니다.
      if (restart && room.game?.public.gameType !== gameId) {
        throw new HttpsError("failed-precondition", "다시 시작할 게임을 찾을 수 없습니다.");
      }
    };
    check(snapshot);
    const transaction = await runGameCommandTransaction(ref, request, kind, (raw, now) => {
      if (!raw) return raw;
      const room = raw as Room;
      check(room);
      assertStartGameSnapshot(fingerprint, room as never);
      const players = seatedPlayers(room.players);
      // 다시 하기는 자리 배치를 건너뛰므로 남은 사람의 자리 번호를 빈틈없이 다시 매깁니다.
      if (restart) assertRestartPlayerCount(gameId, players.length);
      room.game = rules.create(restart ? compactSeatIndexes(players) : players, now);
      return room;
    }, () => ({success: true, roomCode}));
    if (!transaction.committed) throw new HttpsError("aborted", "게임을 시작하지 못했습니다.");
    return transaction.operationResult ?? {success: true};
  });

  return {
    start,
    player,
    controller,
    end: controller("end_game", (game, now) => rules.finish(game, now)),
    leave: onCall({region: FUNCTIONS_REGION}, leaveSessionRequest),
  };
}
