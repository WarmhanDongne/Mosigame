/* eslint-disable require-jsdoc, valid-jsdoc */
import {applicationDefault} from "firebase-admin/app";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {requireOperationsAdmin} from "./announcements.js";
import {FUNCTIONS_REGION} from "../common/regions.js";
import {DAY_MS, KST_OFFSET_MS, MINUTE_MS} from "../common/time.js";
import {requireUid} from "../common/request-checks.js";

const projects = ["ban-pick-simulator", "project0000-ec01e"];
/** 앱 `UsageTelemetry.games`, 운영페이지 `gameNames`와 같은 목록입니다. */
const games = ["final_call", "liars_poker", "russian_roulette", "eleven",
  "yut", "strategy_yut", "heavy_thirteen", "mafia"];
const dimensions = ["deviceCategory", "operatingSystem",
  "operatingSystemVersion", "appVersion", "mobileDeviceModel"];
const timeZone = "Asia/Seoul";
const cacheMs = 5 * MINUTE_MS;
const rowLimit = 10_000;

type Request = {
  auth?: {uid?: string; token?: Record<string, unknown>}; data?: unknown;
};
type Range = {startDate: string; endDate: string};
type Report = {
  rows?: {dimensionValues?: {value?: string}[];
    metricValues?: {value?: string}[]}[];
  rowCount?: number;
  dimensionHeaders?: {name: string}[];
  metricHeaders?: {name: string}[];
  metadata?: {timeZone?: string; subjectToThresholding?: boolean;
    dataLossFromOtherRow?: boolean; samplingMetadatas?: unknown[]};
};
type Query = Record<string, unknown>;
export type UsageDependencies = {
  projectId?: string; propertyId?: string; reader?: string;
  now: () => Date;
  query: (queries: Query[]) => Promise<Report[]>;
};

export function usageRanges(days: number, now: Date): Range[] {
  // Complete KST calendar days, excluding today's partial day.
  const today = new Date(now.getTime() + KST_OFFSET_MS)
    .toISOString().slice(0, 10);
  const day = (offset: number) => new Date(
    Date.parse(`${today}T00:00:00Z`) - offset * DAY_MS,
  ).toISOString().slice(0, 10);
  return [{startDate: day(days), endDate: day(1)},
    {startDate: day(days * 2), endDate: day(days + 1)}];
}

/** GA는 같은 한국 시각을 `Asia/Seoul`, `GMT+09:00`, `Etc/GMT-9`처럼 다르게 부릅니다. */
export function isKoreanTime(zone: string | undefined, at: Date): boolean {
  if (!zone) return false;
  try {
    return new Intl.DateTimeFormat("en-US", {
      timeZone: zone.replace(/^(?:GMT|UTC)(?=[+-])/, ""),
      timeZoneName: "longOffset",
    }).formatToParts(at).some(({type, value}) =>
      type === "timeZoneName" && value === "GMT+09:00");
  } catch {
    return false;
  }
}

export function usageQueries(range: Range): Query[] {
  const base = {
    dateRanges: [range], limit: String(rowLimit), returnPropertyQuota: true,
    dimensionFilter: {filter: {fieldName: "customEvent:telemetry_version",
      stringFilter: {matchType: "EXACT", value: "v1"}}},
  };
  const make = (dims: string[], metrics: string[]) => ({...base,
    dimensions: dims.map((name) => ({name})),
    metrics: metrics.map((name) => ({name})),
  });
  return [make([], ["activeUsers"]),
    make(["eventName", ...["game_id", "action", "source", "reason",
      "device_role"].map((key) => `customEvent:${key}`)],
    ["eventCount", "customEvent:duration_seconds", "customEvent:player_count"]),
    ...dimensions.map((dim) => make([dim], ["activeUsers"]))];
}

type Row = Record<string, string | number>;
function rows(report: Report): Row[] {
  if ((report.rowCount ?? 0) > (report.rows?.length ?? 0)) {
    throw new HttpsError("resource-exhausted", "통계 행 제한을 초과했습니다.");
  }
  return (report.rows ?? []).map((row) => {
    const result: Row = {};
    report.dimensionHeaders?.forEach(({name}, i) => {
      result[name.replace("customEvent:", "")] =
        row.dimensionValues?.[i]?.value ?? "(not set)";
    });
    report.metricHeaders?.forEach(({name}, i) => {
      const raw = Number(row.metricValues?.[i]?.value);
      if (!Number.isFinite(raw) || raw < 0) {
        throw new HttpsError("internal", "통계 응답 형식이 올바르지 않습니다.");
      }
      result[name.replace("customEvent:", "")] = raw;
    });
    return result;
  });
}
const ratio = (a: number, b: number) => b > 0 ? a / b : null;
export function aggregateUsage(reports: Report[]) {
  if (reports.length !== 7) {
    throw new HttpsError("internal", "통계 응답이 누락되었습니다.");
  }
  const events = rows(reports[1]);
  const sum = (event: string, match: Row = {}, metric = "eventCount") =>
    events.filter((row) => row.eventName === event &&
      Object.entries(match).every(([k, v]) => row[k] === v))
      .reduce((total, row) => total + Number(row[metric] ?? 0), 0);
  const starts = sum("game_start");
  const completed = sum("game_finish");
  const abandoned = sum("game_abandon");
  return {
    summary: {
      activeUsers: Number(rows(reports[0])[0]?.activeUsers ?? 0),
      sessions: sum("session_start_custom"),
      averageSessionDuration: ratio(
        sum("session_end_custom", {}, "duration_seconds"),
        sum("session_end_custom")),
      gameStarts: starts, normalEndRate: ratio(completed, starts),
      abandonRate: ratio(abandoned, starts),
      replaySelections: sum("game_replay"),
    },
    games: Object.fromEntries(games.map((gameId) => {
      const match = {game_id: gameId};
      const count = (event: string) => sum(event, match);
      const starts = count("game_start");
      const complete = count("game_finish");
      const abandon = count("game_abandon");
      const replay = count("game_replay");
      const rulebook = count("rulebook_open");
      return [gameId, {
        starts, completed: complete, abandoned: abandon,
        normalEndRate: ratio(complete, starts),
        abandonRate: ratio(abandon, starts),
        averageDuration: ratio(
          sum("game_finish", match, "duration_seconds") +
          sum("game_abandon", match, "duration_seconds"), complete + abandon),
        averagePlayers: ratio(sum("game_start", match, "player_count"), starts),
        replaySelections: replay,
        replaySelectionRate: ratio(replay, count("game_result_view")),
        replaySuccessRate: ratio(count("game_replay_success"), replay),
        rulebookViews: rulebook, rulebookRate: ratio(rulebook, starts),
        phoneRulebookRate: ratio(sum("rulebook_open",
          {...match, device_role: "phone"}), rulebook),
        tabletRulebookRate: ratio(sum("rulebook_open",
          {...match, device_role: "tablet"}), rulebook),
      }];
    })),
    rooms: {
      ...Object.fromEntries(["create", "join"].map((action) => {
        const attempts = sum("room_attempt", {action});
        const success = sum(action === "create" ? "room_create" : "room_join");
        return [action, {attempts, success,
          failure: sum("room_action_failure", {action}),
          successRate: ratio(success, attempts)}];
      })),
      qrRate: ratio(sum("room_attempt", {action: "join", source: "qr"}),
        sum("room_attempt", {action: "join"})),
      codeRate: ratio(sum("room_attempt", {action: "join", source: "code"}),
        sum("room_attempt", {action: "join"})),
      failures: [...events.filter((r) => r.eventName === "room_action_failure")
        .reduce((map, row) => {
          const key = `${row.action}/${row.reason}`;
          const old = map.get(key);
          map.set(key, {action: row.action, reason: row.reason,
            count: (old?.count ?? 0) + Number(row.eventCount)});
          return map;
        }, new Map<string, {action: string | number;
          reason: string | number; count: number}>()).values()],
    },
    tutorials: games.flatMap((gameId) =>
      ["automatic", "manual"].map((source) => {
        const match = {game_id: gameId, source};
        const starts = sum("tutorial_start", match);
        const completed = sum("tutorial_complete", match);
        return {gameId, source, starts, completed,
          skipped: sum("tutorial_skip", match),
          completionRate: ratio(completed, starts)};
      })),
    distributions: Object.fromEntries(dimensions.map((dim, i) => {
      const data = rows(reports[i + 2]);
      const total = data.reduce((sum, r) => sum + Number(r.activeUsers), 0);
      return [dim, data.map((r) => ({label: r[dim],
        users: r.activeUsers, share: ratio(Number(r.activeUsers), total)}))
        .sort((a, b) => Number(b.users) - Number(a.users))];
    })),
  };
}

/** Authorization and target validation always run BEFORE cache/query access. */
export async function readOperationsUsage(
  request: Request, dependencies: UsageDependencies,
) {
  requireUid(request.auth?.uid);
  requireOperationsAdmin(request);
  const {projectId, propertyId, reader, now, query} = dependencies;
  if (!projects.includes(projectId ?? "")) {
    throw new HttpsError("failed-precondition", "허용되지 않은 프로젝트입니다.");
  }
  const data = request.data as {days?: unknown} | undefined;
  if (!data || ![7, 30].includes(data.days as number) ||
      Object.keys(data).some((key) => key !== "days")) {
    throw new HttpsError("invalid-argument", "조회 기간은 7일 또는 30일입니다.");
  }
  if (!propertyId || !reader) {
    return {status: "not_configured", warnings: [
      "서버의 GA 속성 ID와 조회 서비스 계정을 설정해야 합니다.",
    ]};
  }
  if (!/^\d+$/.test(propertyId) ||
      !reader.endsWith(`@${projectId}.iam.gserviceaccount.com`)) {
    throw new HttpsError("failed-precondition", "Analytics 환경 설정 오류입니다.");
  }
  const ranges = usageRanges(data.days as number, now());
  const reports = await query(ranges.flatMap(usageQueries));
  if (reports.length !== 14) {
    throw new HttpsError("internal", "통계 응답이 누락되었습니다.");
  }
  const wrongZone = reports.find((r) =>
    !isKoreanTime(r.metadata?.timeZone, now()));
  if (wrongZone) {
    throw new HttpsError("failed-precondition",
      "GA 시간대를 Asia/Seoul로 설정해주세요. " +
      `(지금 값: ${wrongZone.metadata?.timeZone ?? "없음"})`);
  }
  const current = aggregateUsage(reports.slice(0, 7));
  const previous = aggregateUsage(reports.slice(7));
  const warnings = [
    "동의한 계정만 집계합니다. 게임 수는 진행 태블릿 기준이며 전체 이용자 수가 아닙니다.",
    "완료된 한국 시간 날짜만 조회합니다. 앱 강제 종료·오프라인 손실은 기록되지 않을 수 있습니다.",
    "새 수집 버전(v1) 데이터만 표시하며 과거 누락 이벤트는 복원하지 않습니다.",
  ];
  if (reports.some((r) => r.metadata?.subjectToThresholding ||
      r.metadata?.dataLossFromOtherRow ||
      r.metadata?.samplingMetadatas?.length)) {
    warnings.push("GA 개인정보 임곗값·샘플링·행 통합으로 일부 수치가 제한될 수 있습니다.");
  }
  return {status: current.summary.activeUsers || current.summary.sessions ||
    current.summary.gameStarts ? "ok" : "empty",
  fetchedAt: now().toISOString(), timeZone, period: ranges[0],
  previousPeriod: ranges[1], current, previous, warnings};
}

/** 속성에 등록하지 않은 맞춤 정의는 이름을 알려 줍니다. 나머지 원문은 숨깁니다. */
export function upstreamMessage(body: string): string {
  const missing = /customEvent:(\w+) is not a valid (?:dimension|metric)/
    .exec(body)?.[1];
  return missing ?
    `Analytics 속성에 맞춤 정의 ${missing} 등록이 필요합니다.` :
    "GA 설정·권한 또는 조회 제한을 확인해주세요.";
}

/** Keyless read-only GA credentials. Upstream bodies/tokens stay private. */
async function post(url: string, token: string, body: unknown) {
  let response: Response;
  try {
    response = await fetch(url, {method: "POST",
      headers: {"Authorization": `Bearer ${token}`,
        "Content-Type": "application/json"},
      body: JSON.stringify(body), signal: AbortSignal.timeout(12000)});
  } catch {
    throw new HttpsError("unavailable", "통계 서버 응답을 기다리지 못했습니다.");
  }
  if (!response.ok) {
    const upstreamBody = await response.text();
    console.error("Analytics upstream request failed", {
      status: response.status,
      endpoint: new URL(url).pathname,
      body: upstreamBody.slice(0, 1000),
    });
    const code = response.status === 429 ? "resource-exhausted" :
      response.status === 401 || response.status === 403 ? "permission-denied" :
        response.status === 400 || response.status === 404 ?
          "failed-precondition" : "unavailable";
    throw new HttpsError(code, upstreamMessage(upstreamBody));
  }
  return response.json();
}

const cache = new Map<string, {expires: number; value: Promise<Report[]>}>();
async function queryGa(property: string, reader: string, queries: Query[]) {
  const key = JSON.stringify([property, reader, queries]);
  const existing = cache.get(key);
  if (existing && existing.expires > Date.now()) return existing.value;
  // Two periods only; expired entries must not grow across calendar days.
  for (const [k, item] of cache) {
    if (item.expires <= Date.now()) cache.delete(k);
  }
  const value = (async () => {
    const base = await applicationDefault().getAccessToken();
    const delegated = await post(
      `https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${reader}:generateAccessToken`,
      base.access_token, {scope: ["https://www.googleapis.com/auth/analytics.readonly"],
        lifetime: "600s"},
    ) as {accessToken?: string};
    if (!delegated.accessToken) {
      throw new HttpsError("internal", "통계 인증을 완료하지 못했습니다.");
    }
    const reports: Report[] = [];
    for (let i = 0; i < queries.length; i += 5) {
      const result = await post(
        `https://analyticsdata.googleapis.com/v1beta/properties/${property}:batchRunReports`,
        delegated.accessToken, {requests: queries.slice(i, i + 5)},
      ) as {reports?: Report[]};
      if (!result.reports ||
          result.reports.length !== queries.slice(i, i + 5).length) {
        throw new HttpsError("internal", "통계 응답이 누락되었습니다.");
      }
      reports.push(...result.reports);
    }
    return reports;
  })();
  cache.set(key, {expires: Date.now() + cacheMs, value});
  try {
    return await value;
  } catch (error) {
    cache.delete(key); throw error;
  }
}

export const getOperationsUsage = onCall(
  {region: FUNCTIONS_REGION, timeoutSeconds: 60, maxInstances: 2},
  (request) => readOperationsUsage(request, {
    projectId: process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT,
    propertyId: process.env.ANALYTICS_PROPERTY_ID,
    reader: process.env.ANALYTICS_READER_SERVICE_ACCOUNT,
    now: () => new Date(),
    query: (queries) => queryGa(process.env.ANALYTICS_PROPERTY_ID!,
      process.env.ANALYTICS_READER_SERVICE_ACCOUNT!, queries),
  }),
);
