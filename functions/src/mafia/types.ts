/* eslint-disable max-len */
import {PublicGameInterruption, ServerGameInterruption} from "../game-interruption/types.js";

export type MafiaRole = "mafia" | "police" | "doctor" | "citizen";
export type MafiaSide = "mafia" | "citizen";
/** role: 신분 확인 → night: 밤 → dawn: 아침 소식 → meet: 회의 → vote: 투표 → verdict: 공개 */
export type MafiaPhase = "role" | "night" | "dawn" | "meet" | "vote" | "verdict" | "finished";

export interface MafiaPlayer {
  uid: string;
  nickname: string;
  characterId: string;
  seatIndex: number;
  /** 탈락한 사람과 나간 사람은 eliminated입니다. */
  status: "alive" | "eliminated";
}

/** 아침에 알려 주는 밤사이 일입니다. 누가 살렸는지, 무슨 역할인지는 알려 주지 않습니다. */
export interface MafiaDawn {
  /** safe: 의사가 살림, split: 마피아가 한 사람을 정하지 못함 */
  kind: "death" | "safe" | "split";
  uid: string | null;
}

export interface MafiaVerdict {
  /** 받은 표 수입니다. */
  tally: Record<string, number>;
  /** 나가는 사람입니다. 동점이거나 표가 없으면 null입니다. */
  uid: string | null;
  role: MafiaRole | null;
}

export interface MafiaPublicState {
  gameType: "mafia";
  status: "playing" | "finished";
  finishReason?: "winner" | "manual" | "insufficientPlayers";
  phase: MafiaPhase;
  /** 며칠째인지입니다. 첫 번째 밤이 1입니다. */
  round: number;
  revision: number;
  turnUid: string | null;
  turnDeadlineAt: number | null;
  players: Record<string, MafiaPlayer>;
  mafiaCount: number;
  /** 신분을 확인한 사람(role) 또는 투표하러 가자고 누른 사람(meet)입니다. */
  readyUids: string[];
  /** 투표를 마친 사람입니다. 누구에게 했는지는 알려 주지 않습니다. */
  votedUids: string[];
  dawn: MafiaDawn | null;
  verdict: MafiaVerdict | null;
  /** 투표로 나가며 밝혀진 역할과, 끝난 뒤 모두의 역할입니다. */
  revealed: Record<string, MafiaRole>;
  winningSide: MafiaSide | null;
  winnerUids: string[];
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

export interface MafiaPrivatePlayer {
  role: MafiaRole;
  /** 오늘 밤 고른 사람입니다. 마피아는 확정 전 의견도 여기에 둡니다. */
  target: string | null;
  /** 더는 바꿀 수 없게 확정했는지입니다. */
  locked: boolean;
  /** 마피아에게만: 살아 있는 동료와 그 의견(고르기 전이면 "")입니다. */
  mates?: Record<string, string>;
  /** 경찰에게만: 지금까지 조사한 사람이 마피아였는지입니다. */
  checked?: Record<string, boolean>;
}

export interface MafiaGameState {
  public: MafiaPublicState;
  private: Record<string, MafiaPrivatePlayer>;
  server: {
    roles: Record<string, MafiaRole>;
    votes: Record<string, string>;
    interruption?: ServerGameInterruption;
  };
}
