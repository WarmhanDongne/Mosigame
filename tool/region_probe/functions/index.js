const {initializeApp} = require("firebase-admin/app");
const {getDatabase} = require("firebase-admin/database");
const {onRequest} = require("firebase-functions/v2/https");
const {PROBE_PROJECT, runProbe} = require("./probe.js");

initializeApp();

// 로그인한 운영자(gcloud)만 부를 수 있게 비공개로 올립니다.
const probe = (region, name) => onRequest(
  {region, invoker: "private", maxInstances: 1, timeoutSeconds: 30},
  async (request, response) => {
    const project = process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT;
    if (project !== PROBE_PROJECT) {
      response.status(403).json({error: "TEST 프로젝트에서만 실행합니다."});
      return;
    }
    try {
      response.json(await runProbe(getDatabase(), name, request.body ?? {}));
    } catch (error) {
      response.status(400).json({error: error instanceof Error ? error.message : String(error)});
    }
  },
);

exports.regionProbeSeoul = probe("asia-northeast3", "seoul");
exports.regionProbeSingapore = probe("asia-southeast1", "singapore");
