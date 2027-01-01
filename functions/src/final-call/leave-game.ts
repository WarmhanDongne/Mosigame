import {onCall} from "firebase-functions/v2/https";
import {leaveSessionRequest} from "../game-interruption/leave-request.js";
import {FUNCTIONS_REGION} from "../common/regions.js";

export const game_final_call_leave_game = onCall(
  {region: FUNCTIONS_REGION}, leaveSessionRequest,
);
