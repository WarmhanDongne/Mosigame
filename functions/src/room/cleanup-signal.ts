/* eslint-disable require-jsdoc, valid-jsdoc, max-len */
import {currentPresence} from "./current-presence.js";
import type {SessionRoom} from "./session-contract.js";
import {HOUR_MS, MINUTE_MS} from "../common/time.js";

export const ABANDONED_ROOM_RETENTION_MS = 30 * MINUTE_MS;
export const ABANDONED_PLAYING_RETENTION_MS = 2 * HOUR_MS;
export const FINISHED_ROOM_RETENTION_MS = 15 * MINUTE_MS;

export interface CleanupSignal {
  roomInstanceId: string; allocationGeneration: number; revision: number;
  planKey: string; nextCheckAt: number | null;
}
export type CleanupDeadlineRoom = SessionRoom & {allocationGeneration: number; cleanupSignal?: CleanupSignal;
  cleanupAt?: number; retainUntil?: number; cleanupPending?: boolean; terminalAt?: number};

type CleanupPresence = {key: string; connected: boolean | null; lastSeen?: number};

function validSeen(value: unknown): number | undefined {
  return typeof value === "number" && Number.isFinite(value) && value >= 0 ? value : undefined;
}

/** Canonical current connections are the only destructive-cleanup evidence for protocol 2 rooms. */
function cleanupPresences(room: CleanupDeadlineRoom): CleanupPresence[] {
  const controllerUid = room.controllerUid;
  const controller = controllerUid ? currentPresence(room, controllerUid, "controller") : undefined;
  const values: CleanupPresence[] = [{
    key: `controller:${controllerUid ?? "missing"}`,
    connected: controller?.connected ?? (room.presenceProtocol === 2 ? null :
      typeof room.controllerPresence?.connected === "boolean" ? room.controllerPresence.connected : null),
    lastSeen: controller?.lastSeen ?? (room.presenceProtocol === 2 ? undefined : validSeen(room.controllerPresence?.lastSeen)),
  }];
  for (const [uid, player] of Object.entries(room.players ?? {}).sort(([left], [right]) => left.localeCompare(right))) {
    if (player.status !== "active" || (player.role ?? "player") !== "player") continue;
    const current = currentPresence(room, uid, "player");
    values.push({
      key: `player:${uid}`,
      connected: current?.connected ?? (room.presenceProtocol === 2 ? null :
        typeof player.isConnected === "boolean" ? player.isConnected : null),
      lastSeen: current?.lastSeen ?? (room.presenceProtocol === 2 ? undefined : validSeen(player.lastSeen)),
    });
  }
  return values;
}

function disconnectedAt(presences: CleanupPresence[]): number | null {
  if (presences.length === 0 || presences.some((presence) =>
    presence.connected !== false || validSeen(presence.lastSeen) === undefined)) return null;
  return Math.max(...presences.map((presence) => presence.lastSeen!));
}

/** Timestamp changes while connected do not revise the cleanup plan. */
function cleanupPresencePlan(room: CleanupDeadlineRoom): unknown[] {
  return cleanupPresences(room).map((presence) => presence.connected === false ?
    [presence.key, false, presence.lastSeen ?? null] : [presence.key, presence.connected]);
}

export function cleanupDeadline(room: CleanupDeadlineRoom): number | null {
  if (room.status === "terminal") return room.cleanupPending ? room.terminalAt ?? 0 : null;
  if (room.status === "closed") return room.cleanupAt ?? 0;
  const presences = cleanupPresences(room);
  if (room.status === "waiting") {
    // Only current clients have the generation-bound connection evidence needed
    // to distinguish an abandoned room from a temporarily backgrounded host.
    if (room.presenceProtocol !== 2) return null;
    const allDisconnectedAt = disconnectedAt(presences);
    return allDisconnectedAt === null ? null : allDisconnectedAt + ABANDONED_ROOM_RETENTION_MS;
  }
  if (room.status === "seating") {
    if (room.presenceProtocol !== 2) return null;
    const controllerDisconnectedAt = disconnectedAt(presences.slice(0, 1));
    return controllerDisconnectedAt === null ? null :
      controllerDisconnectedAt + ABANDONED_ROOM_RETENTION_MS;
  }
  if (room.status === "playing") {
    if (room.presenceProtocol !== 2) return null;
    const allDisconnectedAt = disconnectedAt(presences);
    return allDisconnectedAt === null ? null :
      allDisconnectedAt + ABANDONED_PLAYING_RETENTION_MS;
  }
  if (room.status === "finished") {
    const allDisconnectedAt = disconnectedAt(presences);
    if (allDisconnectedAt === null) return null;
    return Math.max(validSeen(room.retainUntil) ?? 0, allDisconnectedAt + FINISHED_ROOM_RETENTION_MS);
  }
  // Unknown or legacy states are never destructive-cleanup evidence.
  return null;
}

/** Called INSIDE every room-root CAS. Timestamp-only changes do not change this plan. */
export function refreshCleanupSignal(raw: unknown, previous?: CleanupSignal): unknown {
  if (!raw || typeof raw !== "object") return raw;
  const room = raw as CleanupDeadlineRoom;
  if (!room.roomInstanceId || !Number.isSafeInteger(room.allocationGeneration)) return raw;
  // Preserve the pre-existing minimal terminal tombstone once reconciliation finishes.
  if (room.status === "terminal" && room.cleanupPending === false) {
    delete room.cleanupSignal;
    return raw;
  }
  const planKey = JSON.stringify([room.roomInstanceId, room.allocationGeneration, room.status ?? null,
    room.controllerUid ?? null, room.controllerCurrentConnectionId ?? null, room.controllerConnectionSeq ?? null,
    cleanupPresencePlan(room),
    room.cleanupAt ?? null, room.retainUntil ?? null, room.cleanupPending ?? null, room.terminalAt ?? null]);
  if (room.cleanupSignal?.planKey === planKey) return raw;
  room.cleanupSignal = {roomInstanceId: room.roomInstanceId, allocationGeneration: room.allocationGeneration,
    revision: Math.max(room.cleanupSignal?.revision ?? 0, previous?.revision ?? 0) + 1, planKey, nextCheckAt: cleanupDeadline(room)};
  return raw;
}
