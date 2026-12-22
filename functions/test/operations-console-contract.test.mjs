import assert from "node:assert/strict";
import {existsSync, readFileSync} from "node:fs";
import test from "node:test";

test("operations console can switch between the two explicit Firebase projects", () => {
  const config = JSON.parse(readFileSync("../firebase.test.json", "utf8"));
  const page = ["index", "games", "notice", "maintenance", "alert", "automatic", "history"].map(name => readFileSync(`../public/operations/${name}.html`, "utf8")).join("\n") +
    readFileSync("../public/operations/console.js", "utf8") +
    readFileSync("../public/operations/console.css", "utf8") +
    readFileSync("../public/operations/usage.css", "utf8");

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
  assert.match(page, /id="firebase-console-link"/);
  assert.ok(page.indexOf('assets/github.png') < page.indexOf('assets/play-console-blue.png'));
  assert.match(page, /https:\/\/play\.google\.com\/console\//);
  assert.match(page, /https:\/\/appstoreconnect\.apple\.com\//);
  assert.match(page, /https:\/\/github\.com\/WarmhanDongne\/Mosigame_Management/);
  assert.match(page, /assets\/github\.png/);
  assert.doesNotMatch(page, /배포 사이트|warmhandongne\.github\.io\/Mosigame_Management/);
  assert.match(page, /com\.warmhandongne\.msg/);
  assert.match(page, /apps\.apple\.com\/kr\/app\/%EB%AA%A8%EC%8B%9C%EA%B2%9C-%EB%AA%A8%EC%9D%B4%EB%A9%B4-%EC%8B%9C%EC%9E%91%ED%95%98%EB%8A%94-%EA%B2%8C%EC%9E%84\/id6828464086/);
  assert.match(page, /serviceLinks\.firebase\[activeEnvironmentKey\]/);
  assert.match(page, /document\.addEventListener\('click',event=>/);
  assert.match(page, /history\.pushState\(\{panel:kind\}/);
  assert.match(page, /panel-enter/);
  assert.match(page, /<title>MOSIGAME<\/title>/);
  assert.match(page, /<link rel="icon" type="image\/png" href="\.\/assets\/mosigame-favicon\.png">/);
  assert.match(page, /document\.title='MOSIGAME'/);
  assert.ok(existsSync("../public/operations/assets/mosigame-favicon.png"));
  assert.ok(existsSync("../public/operations/assets/announcement-notice.svg"));
  assert.ok(existsSync("../public/operations/assets/announcement-maintenance.svg"));
  assert.ok(existsSync("../public/operations/preview-text.js"));
  assert.match(page, /from '\.\/preview-text\.js'/);
  assert.match(readFileSync("../public/operations/preview-text.js", "utf8"), /style:\{size:fontSize\*scale,weight:fontWeight,family\}/);
  assert.match(page, /fitBalancedText/);
  assert.match(page, /--balanced-scale/);
  assert.match(page, /app-announcement\{width:calc\(100% - 48px\);max-width:460px/);
  assert.match(page, /announcement-badge\{display:grid;place-items:center/);
  assert.match(page, /is-maintenance \.announcement-actions\{display:none\}/);
  assert.match(page, /preview-device\.preview-tablet \.tablet-screen\{width:100%;max-width:460px;min-height:0;height:auto;aspect-ratio:4 \/ 3/);
  assert.match(page, /\.form-layout\{grid-template-columns:minmax\(0,620px\) minmax\(560px,1fr\);justify-content:start/);
  assert.match(page, /\.device-preview-grid\{grid-template-columns:minmax\(0,1fr\) minmax\(150px,180px\);align-items:start/);
  assert.doesNotMatch(page, /동기화되었습니다/);
  assert.doesNotMatch(page, /TEST · ban-pick-simulator/);
  for (const phrase of ['평균 이용 시간은 세션당 시간입니다', '플레이 및 상점 진열 여부를 관리합니다', '최근 60일 안에 등록된 휴대폰', 'PUSH PREVIEW', 'SCREEN PREVIEW', '태블릿 · 공용 화면', '휴대폰 · 개인 화면', '앱 로비에 표시됩니다']) assert.doesNotMatch(page, new RegExp(phrase));
  assert.match(page, /usage-dashboard>\.usage-toolbar\{position:absolute;top:0;right:0/);
});

test("automatic game push status is readable only by operations admins", () => {
  const page = ["index", "games", "notice", "maintenance", "alert", "automatic", "history"].map(name => readFileSync(`../public/operations/${name}.html`, "utf8")).join("\n") +
    readFileSync("../public/operations/console.js", "utf8") +
    readFileSync("../public/operations/console.css", "utf8");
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

test("new console exposes all seven panels and gates catalog behind admin auth", () => {
 const page=readFileSync("../public/operations/index.html","utf8");
 const controller=readFileSync("../public/operations/console.js","utf8");
 for(const kind of ["usage","games","notice","maintenance","alert","automatic","history"]){
   const file=kind==='usage'?'index':kind;
   const entry=readFileSync(`../public/operations/${file}.html`,"utf8");
   assert.match(entry,new RegExp(`data-panel=\\"${kind}\\"`));
   assert.ok(entry.includes('id="'+kind+'-editor"'));
   assert.equal((entry.match(/<article id="[^"]+-editor"/g)??[]).length,7);
   assert.doesNotMatch(entry,/배포 사이트/);
 }
 assert.match(controller,/href = `\.\/\$\{entry\.kind === 'usage' \? 'index' : entry\.kind\}\.html`/);
 assert.ok(controller.indexOf('token.claims.operationsAdmin!==true')<controller.indexOf("collection(activeRuntime.db,'games')"));
 assert.match(controller,/updateOperationsGameVisibility/);
 assert.match(controller,/ticket===authGeneration/);
 assert.doesNotMatch(page,/preview.js|support.js|react-dom.js/);
});
