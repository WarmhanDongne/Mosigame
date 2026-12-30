/* eslint-disable max-len */
import {PublicGameInterruption, ServerGameInterruption} from "../game-interruption/types.js";

/** 짐꾼 셋입니다. 칩 색과 하나씩 짝입니다. */
export type Porter = "crab" | "turtle" | "whale";
export type Chip = "red" | "green" | "blue" | "rainbow";
export type HeavyThirteenPhase = "picking" | "placing" | "finished";

export interface HeavyPick {
  /** 0~6 */
  stone: number;
  chip: Chip;
}

export interface HeavyPlayer {
  uid: string;
  nickname: string;
  characterId: string;
  seatIndex: number;
  status: "alive" | "eliminated";
}

export interface HeavyPlacement {
  uid: string;
  porter: Porter;
  stone: number;
  /** 돌을 놓은 뒤의 합입니다. 13 이상이면 가라앉습니다. */
  sum: number;
  sank: boolean;
  /** 가라앉아 받은 벌점(있던 돌의 수)입니다. */
  penalty: number;
  createdAt: number;
}

export interface HeavyThirteenPublicState {
  gameType: "heavy_thirteen";
  status: "playing" | "finished";
  finishReason?: "winner" | "manual" | "insufficientPlayers";
  phase: HeavyThirteenPhase;
  /** 1~14 */
  round: number;
  revision: number;
  turnUid: string | null;
  turnDeadlineAt: number | null;
  /** 지금 차례인 사람이 패스할 수 있는지입니다. */
  canPass: boolean;
  players: Record<string, HeavyPlayer>;
  /** 짐꾼마다 등에 쌓인 돌입니다. */
  loads: Record<Porter, number[]>;
  penalties: Record<string, number>;
  /** 이번 라운드에 고른 사람입니다. 무엇을 골랐는지는 공개 전까지 private에만 둡니다. */
  pickedUids: string[];
  /** 모두 고른 뒤 공개한 돌과 칩입니다. */
  picks: Record<string, HeavyPick>;
  /** 이번 라운드에 놓는 순서입니다. */
  order: string[];
  placedUids: string[];
  /** 패스한 사람입니다. 나중에 패스한 사람부터 다시 놓습니다. */
  passedUids: string[];
  lastPlacement: HeavyPlacement | null;
  lastPass: {uid: string; createdAt: number} | null;
  /** 벌점이 적은 순서입니다. 끝난 뒤에만 있습니다. */
  ranking: string[];
  winnerUid: string | null;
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

export interface HeavyPrivatePlayer {
  stones: number[];
  chips: Record<Chip, number>;
  pick: HeavyPick | null;
}

export interface HeavyThirteenState {
  public: HeavyThirteenPublicState;
  private: Record<string, HeavyPrivatePlayer>;
  server: {
    /** 같은 수의 돌은 이 사람부터 시계 방향으로 놓습니다. */
    firstUid: string;
    /** 벌점을 받은 순서입니다. 벌점이 같으면 먼저 받은 사람이 앞섭니다. */
    penaltySeq: Record<string, number>;
    interruption?: ServerGameInterruption;
  };
}
