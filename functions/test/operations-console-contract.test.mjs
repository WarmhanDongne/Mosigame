import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";

test("operations console can switch between the two explicit Firebase projects", () => {
  const config = JSON.parse(readFileSync("../firebase.test.json", "utf8"));
  const page = readFileSync("../public/operations/index.html", "utf8");

  assert.equal(config.hosting.site, "mosigame-operations-test");
  assert.equal(config.hosting.public, "public");
  assert.match(page, /projectId:'ban-pick-simulator'/);
  assert.match(page, /projectId:'project0000-ec01e'/);
  assert.match(page, /data-environment="test"/);
  assert.match(page, /data-environment="production"/);
  assert.match(page, /mosigameOperationsEnvironment/);
  assert.match(page, /signInWithPopup/);
  assert.match(page, /login-state-unauthorized/);
  assert.match(page, /로그인은 완료됐지만/);
  assert.match(page, /login-account-email/);
  assert.match(page, /updatePlatformAnnouncement/);
  assert.match(page, /id="notice-store-button"/);
  assert.match(page, /switch-row store-button-setting/);
  assert.match(page, /showStoreButton:kind==='notice'/);
  assert.match(page, /data-preview-actions="notice"/);
  assert.match(page, /is-close-only/);
  assert.match(page, /sendOperationsPushNotification/);
  assert.match(page, /operationsPushDispatches/);
  assert.match(page, /TEST 알림 발송/);
  assert.match(page, /등록된 휴대폰이 없습니다/);
  assert.match(page, /앱 기기 등록 함수와 최신 앱 설치 상태/);
  assert.doesNotMatch(page, /알림 전송 · 성공 여부 미연동/);
  assert.match(page, /operationsAdmin/);
});

test("automatic game push status is readable only by operations admins", () => {
  const page = readFileSync("../public/operations/index.html", "utf8");
  const rules = readFileSync("../firestore.rules", "utf8");
  const collector = readFileSync("src/notifications/push-delivery-status.ts", "utf8");

  assert.match(
    page,
    /onSnapshot\(doc\(activeRuntime\.db,'pushDeliveryStatus','current'\)/,
  );
  assert.match(page, /FCM API의 수락·거절과 요청 자체의 실패/);
  assert.match(collector, /collection\("pushDeliveryStatus"\)\.doc\("current"\)/);
  assert.match(rules, /match \/pushDeliveryStatus\/\{documentId\} \{[\s\S]*?operationsAdmin == true;[\s\S]*?allow list, write: if false;/);
});
