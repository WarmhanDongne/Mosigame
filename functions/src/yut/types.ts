/* eslint-disable max-len */
import {PublicGameInterruption, ServerGameInterruption} from "../game-interruption/types.js";

export type YutGameId = "yut" | "strategy_yut";
export type YutTeam = "blue" | "white" | "east" | "south" | "west" | "north";
export type YutPhase = "rolling" | "selecting" | "moving" | "finished";
export type YutResultName = "backDo" | "do" | "gae" | "geol" | "yut" | "mo";

export interface YutPlayer {
  uid: string;
  nickname: string;
  characterId: string;
  seatIndex: number;
  team: YutTeam;
  status: "alive" | "eliminated";
}

export interface YutPiece {
  id: number;
  /**
   * -1 is the start yard, 0–28 are board nodes and 29 is home.
   * Node 0 is the start corner; see `advancePath` for the network.
   */
  position: number;
  path: number[];
  status: "ready" | "onBoard" | "finished";
}

export interface YutRoll {
  name: YutResultName;
  steps: number;
  /** 둥근 앞면(× 세 개)이 위로 나온 윷 수. 결과는 4 - upCount(평평한 뒷면 수)로 정합니다. */
  upCount: number;
  /** 윷마다 true = 둥근 앞면, false = 평평한 뒷면. 일반판 [0]은 뒷면에 로고가 찍힌 빽도 윷입니다. */
  stickUps: boolean[];
  backDo: boolean;
  createdAt: number;
  actorUid: string | null;
  /** Strategy only: each player's revealed side, `true` is the front. */
  revealedChoices?: Record<string, boolean>;
}

/** One unused throw result waiting to be applied to a piece on the tablet. */
export interface YutPoolEntry {
  name: YutResultName;
  steps: number;
}

export interface YutMoveRecord {
  owner: string;
  pieceIds: number[];
  /** Nodes visited, starting with the origin (-1 when entering). */
  path: number[];
  result: YutResultName;
  captured: {owner: string; pieceIds: number[]}[];
  extraThrow: boolean;
  /** 전략판: 천국(바로 남) 또는 지옥(처음부터)에 멈췄습니다. */
  fate?: YutFate;
  createdAt: number;
}

export type YutFate = "heaven" | "hell";

/** 낙: 3초 넘게 흔들어 윷이 판 밖으로 나간 기록입니다. */
export interface YutFallRecord {
  actorUid: string;
  createdAt: number;
}

/** 휴대폰에서 고르는 중인 말과 결과입니다. 태블릿이 도착 칸을 미리 보여 줍니다. */
export interface YutMovePreview {
  pieceId: number;
  poolIndex: number;
}

export interface YutPublicState {
  gameType: YutGameId;
  status: "playing" | "finished";
  finishReason?: "winner" | "manual" | "insufficientPlayers";
  phase: YutPhase;
  round: number;
  revision: number;
  turnUid: string | null;
  turnTeam: YutTeam | null;
  turnDeadlineAt: number | null;
  choiceCount: number;
  /** 전략판: 이번에 고른 사람입니다. 무엇을 골랐는지는 공개 전까지 private에만 둡니다. */
  choiceUids?: string[];
  players: Record<string, YutPlayer>;
  /** Classic mode keys pieces by player UID; strategy mode keys by team. */
  pieces: Record<string, YutPiece[]>;
  /** Results thrown this turn and not yet used. Yut and mo throw again. */
  pool: YutPoolEntry[];
  lastRoll: YutRoll | null;
  lastMove: YutMoveRecord | null;
  history: YutRoll[];
  winnerUid: string | null;
  winningTeam: YutTeam | null;
  /** 일반판: 말을 모두 내보낸 순서입니다. 끝나면 꼴찌까지 들어 있습니다. */
  finishOrder?: string[];
  /** 일반판: 지금 윷을 흔들기(누르기) 시작한 시각입니다. */
  throwStartedAt?: number | null;
  lastFall?: YutFallRecord | null;
  preview?: YutMovePreview | null;
  interruption?: PublicGameInterruption;
  startedAt: number;
  updatedAt: number;
  gameInstanceId?: string;
  phaseSeq?: number;
  turnSeq?: number;
  dataSeq?: number;
  resumeEpoch?: number;
  recovery?: Record<string, unknown>;
}

export interface YutPrivatePlayer {
  choiceSubmitted: boolean;
  choice?: boolean;
}

export interface YutGameState {
  public: YutPublicState;
  private: Record<string, YutPrivatePlayer>;
  server: {
    interruption?: ServerGameInterruption;
  };
}

export interface YutRoom {
  controllerUid?: string;
  controllerSessionId?: string;
  hostUid?: string;
  status?: string;
  selectedGame?: string;
  players?: Record<string, Record<string, unknown>>;
  game?: YutGameState;
}
