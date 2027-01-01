<a id="eleven-01"></a>
# ELEVEN-01

2인 숫자 추리 게임 ELEVEN(기획명 '흑과 백 리버스') 신규 개발.

[작업 목록으로 돌아가기](../TASKS.md) · [관리 방법](../TASK_MANAGEMENT.md)

현재 분류·상태·다음 행동은 작업 목록을 기준으로 확인한다. 아래 날짜가 붙은 상태·결정은 당시 기록이다.

## 목적과 범위

- 제품 결정 원본: 노션 ELEVEN 페이지와 하위 '게임 룰 및 정책', '정보 공개 정책',
  '기기별 UX·UI', '개발 계획·검증·출시'.
- 화면 참고(2026-11-25 갱신): Claude 디자인 캔버스 'ELEVEN · 화면 디자인'(아티팩트
  6ea11ac6-e281-491d-9726-f891fca89aa7)의 시안 A 느와르 — 태블릿 T01–T13·T13-B, 휴대폰
  P01–P11·G1–G8, 모션 키트 · 시안 A, 느와르 프로토타입 ①~⑧. 보라·흑백 화면과 다른 시안은
  구현 대상이 아니다. 저장소 기준 사본: `docs/design/eleven/`.
- 작업 방식(S5–S7 병렬·Codex 운영) 원본: 노션 'ELEVEN S5–S7 작업 방식 · Claude·Codex 병렬
  운영 · 2026-11-25'. 지시문: `docs/planning/eleven-lanes/`.
- 구현 계약: [ELEVEN 게임 계약](../../engineering/ELEVEN_GAME_CONTRACT.md).
- 단계: 노션 '개발 계획·검증·출시' 5절의 S0–S9. 저장소와 노션 모두 이 작업 ID 하나로
  단계를 기록한다(2026-11-23 노션의 가칭 BWR-S0~S9 표기를 ELEVEN-01로 정리).
- 인계: [ELEVEN 인계](../ELEVEN_HANDOFF.md).

## 승인 경계

- 데이터 계약·state machine([계약](../../engineering/ELEVEN_GAME_CONTRACT.md))은 사용자
  승인 대상이다. 노션 '개발 계획·검증·출시' S1에 2026-11-23 승인 완료가 기록됐고,
  이번 사용자의 S3 진행 요청에 따라 해당 범위의 서버 구현을 진행했다.
- TEST·운영 배포, 카탈로그 등록·공개, 새 dependency는 각각 별도 승인.
- 공통 복구 코드(`game-adapters.ts`, `finish-now-resolution.ts`) 연결은 S3 범위다.

## 완료 조건

- S0–S9 각 단계의 노션 완료 기준.
- 최종: 관련 테스트와 `validate --full` PASS, D01–D17 실기기 통과, 결함 기준 0건.

## 기록

<a id="s1-s2-20261123"></a>
### 2026-11-23 S1 계약 초안·S2 순수 규칙

- 사용자 요청으로 S1과 S2를 이어서 진행했다. S0의 브랜치 정리는 하지 않았다:
  현재 브랜치 `feature/black-and-white-ui`(HEAD `cb13e579`)에 사용자 미커밋 변경
  (`ios/*`, `pubspec.yaml`, 목업 HTML)이 있어 그대로 보존하고, 새 파일만 추가했다.
- S1: [계약 초안](../../engineering/ELEVEN_GAME_CONTRACT.md) 작성. 기존 러시안 룰렛·파이널콜
  명명에 맞춰 시간 초과는 `game_eleven_timeout_turn`, 다음 단계는
  `game_eleven_complete_phase`로 정했다(노션의 'force_timeout 방식'과 동작은 같다).
  정상 승부 종료는 `finishReason: "winner"` + `finishDetail`로 두어 공용
  `isNaturalGameResult`를 그대로 쓴다.
- S2: `functions/src/eleven/rules.ts` 순수 규칙(판정·색·타일 소모·다음 선공·조기 종료·
  최종 동점 순서·시간 초과 무작위·공용 뽑기)과 `functions/test/eleven-rules.test.mjs`
  17개 테스트. 무작위는 `gameRandomInt` 기본값에 테스트용 주입을 허용한다.
- 검증(작업 폴더 `functions/`):
  - `npx tsc` exit 0
  - `node --test test/eleven-rules.test.mjs` 17/17 PASS, exit 0
  - `node --test test/*.test.mjs` 625/625 PASS, exit 0
  - `npm run lint` exit 0
  - 실행 전후 `git status` 비교: 빌드로 인한 tracked/unignored 변경 없음
  - `dart run :mosigame validate --full`은 실행하지 않았다(사용자 승인 대기).
- 테스트 작성 중 기대값 하나를 잘못 적었다(5라운드 후 0:6은 남은 6라운드라 계속이 맞다).
  구현이 아닌 테스트 기대값을 고쳤고, 경계 사례를 별도 단언으로 추가했다.
- 미정: 계약 승인, zh 표시 이름, `server.roundLog` 보관 여부.

<a id="s3-server-20261123"></a>
### 2026-11-23 S3 서버 상태 전이·명령 후보

- [Notion S3 실행 계획](https://app.notion.com/p/42109716f87e813e8792e3cb4b41feb1)을
  '개발 계획·검증·출시' 아래에 먼저 만들었다. Notion S1은 계약 승인 완료·지난 라운드
  기록의 `game/controller/history` 분리를 명시하므로 로컬 초안의 `public/history`
  설명을 바로잡았다. 종료 후 실제 숫자 기록(Q23)은 현재 범위 밖이라 보관하지 않는다.
- `functions/src/eleven/`의 상태·명령·타입을 추가하고, `index.ts` export·2인 자리 배치·
  공통 중단 adapter·인원 부족 즉시 종료·60초 복구 타이머를 연결했다. RTDB rules에는
  controller UID만 읽는 `game/controller` 경로를 추가했다. game 경로 클라이언트 쓰기는
  계속 금지한다. 명령 재시도는 기존 공통 `sessionOperations` 멱등 처리를 사용한다.
- 단위 테스트는 11라운드 동점→최종 뽑기, 제출·타임아웃, 이중 처리, 비밀 기록 분리,
  인원 부족 종료를 확인한다. RTDB 에뮬레이터는 demo project에서 controller 기록 읽기,
  참가자·외부 사용자 거절, private/server 차단과 직접 쓰기 거절을 확인했다.
  실제 callable도 태블릿·휴대폰의 동시 시간 초과 중 한 번만 반영하고, 이전 접속 ID로
  같은 commandId를 재시도해도 결과를 재생하며, 외부 참가자의 제출을 거절하는지 확인했다.
- 검증(모두 exit 0): `functions/`에서 `npm run build`, `npm run lint`,
  `node --test test/*.test.mjs` 634/634 PASS;
  `dart run :mosigame test session` 5단계 PASS(Flutter 264/Functions 217);
  `dart run :mosigame test auth` 5단계 PASS(Functions 38 포함);
  저장소 루트에서 `PATH='/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin':$PATH functions/node_modules/.bin/firebase emulators:exec --only database --project demo-eleven --config firebase.test.json 'node functions/emulator-tests/eleven-rules.mjs'` PASS.
- 에뮬레이터의 최초 시도는 Java PATH 부족(exit 2), 다음은 sandbox localhost 포트 거부
  (exit 2)였다. 동시 시간 초과 검사 첫 시도는 RTDB가 빈 `server` 객체를 저장하지 않아
  `TypeError`로 FAIL(exit 1)이었고, 명령 시 누락된 빈 슬롯을 복원하도록 수정한 뒤
  최종 PASS했다. Android Studio 포함 Java를 PATH에 넣고 로컬 포트 실행을 승인받아
  수행했다. 생성된 untracked `database-debug.log`는 제거했고, 기존 iOS·pubspec·
  목업 사용자 변경은 보존했다.
- `dart run :mosigame validate --full`은 2026-11-23 사용자가 건너뛰도록 지시해
  실행하지 않았다. 따라서 최종 Definition of Done은 충족하지 않은 검증 대기 후보다.
  TEST/운영 배포·카탈로그 접근·S4 앱 구현은 하지 않았다.

<a id="s4-app-skeleton-20261123"></a>
### 2026-11-23 S4 앱 골격

- 요청에 적힌 `claude/HANDOFF_20261123.md`는 저장소에 없어
  [ELEVEN 인계](../ELEVEN_HANDOFF.md)를 기준으로 진행했다. 이 세션의 Notion 연결은 다른
  workspace라 S3 계획 페이지가 404였다. 따라서 Notion S4 완료 기준은 대조하지 못했고,
  범위는 계약 1·4·5·7절과 [새 게임 가이드](../../engineering/NEW_GAME_GUIDE.md) 2.2–2.3으로 잡았다.
- `packages/game_eleven` 추가: `ElevenGame`(gameId `eleven`, 고정 2인, 번들,
  `requiredAssetVersion` 0), 공개·개인·controller 기록 순수 파서, callable 7개 이름과 1:1인
  명령 서비스, `GameSessionController` 상속 컨트롤러(휴대폰 = 공개+본인 private,
  태블릿 = 공개+`game/controller/history`, 태블릿은 private 미구독).
- 휴대폰 단계 P01–P11, 태블릿 단계 T01–T13을 순수 resolver로 번역하고 board에서 실제
  화면을 반환한다. 태블릿: 공용 뽑기 입력, 공개 0.6초·결과 2초 뒤 `complete_phase`,
  마감 1초 뒤 `timeout_turn`(`GameProgressCommand` 재시도), T09 0.8초 겹침 안내(입력·
  deadline 비차단). 휴대폰: 타일 선택·제출, P03 미리 선택 유지, P06·P09 안내, 마감 3초 뒤
  예비 `timeout_turn`. 제출은 요청 중·실패 UI 없이 성공 응답일 때만 완료 표시한다.
  `PhoneGameShell` 미사용 이유는 `phone_board.dart` 머리 주석에 남겼다.
- 앱 연결: 루트 `pubspec.yaml` workspace/dependency 두 줄(사용자 미커밋 version·공백
  변경 보존), `GameRegistry`, `check_package_boundaries.py` 번들 목록, Project CLI
  package test manifest와 그 계약 테스트(7→8), `GameCommandService` 진단 이름 4개.
- 시각 디자인·에셋·소리·상점/상세 미리보기 아트(`MosiGameArt`)·zh 문구 확정은 하지 않았다.
  Firestore 카탈로그, 배포, 실기기 검증도 하지 않았다.
- 검증(모두 exit 0):
  - `packages/game_eleven`: `flutter analyze` No issues, `flutter test` 24/24 PASS
  - 루트: `python3 tool/check_package_boundaries.py` 위반 0건
  - 루트: `flutter analyze lib test tool packages/game_kit/lib` No issues
  - 루트: `flutter test test/eleven_integration_test.dart test/mosigame_cli/package_test_manifest_test.dart` PASS
  - 루트: registry 소비 테스트 5개 파일(lobby·asset prepare·room leave·bundled free·roulette) 48 PASS
  - `dart run :mosigame test session` 5단계 PASS(Functions 217), working-tree mutation 없음
  - `dart run :mosigame validate --full`은 사용자 승인 전이라 실행하지 않았다.

<a id="s4-notion-review-20261123"></a>
### 2026-11-23 S4 Notion 대조·수정

- 내장 브라우저로 Notion '개발 계획·검증·출시', '게임 룰 및 정책', '정보 공개 정책',
  '기기별 UX·UI'를 읽고 코드와 대조했다. 서버(S2·S3) 판정·점수·선공·조기 종료·최종
  뽑기·시간·데이터 경계는 기획과 일치했다.
- S4 앱에서 기획과 달랐던 네 가지를 고쳤다.
  1. 휴대폰 방향: 개발 계획 "휴대폰은 시안의 가로 플레이 화면"(목업 비율 약 2.08:1)에 맞춰
     `phoneOrientation`을 `landscapeOnly`로 바꾸고, 왼쪽 안내·시간 / 오른쪽 손패·제출의
     가로 배치로 바꿨다. 손패는 폭·높이 중 작은 쪽에 맞춘다.
  2. 태블릿 종료 복귀: 승부 없는 종료(퇴장·수동 종료·인원 부족)는 사유 안내 1초 뒤
     `exitGameRoute`로 기존 방에 돌아간다(UX '종료 후', D13). 정상 승부 결과는 유지한다.
  3. 진동: UX 문서상 "휴대폰 진동은 미정"이라 `GameFeedback` 호출을 모두 뺐다.
  4. 문구: S4·Q64대로 번역 키(getter)는 두고 화면 문구는 한국어 임시 표시로 바꿨다.
     en·zh 번역은 S7. 게임 이름만 계약 1절 값 유지.
- 남은 차이(이번에 고치지 않음): S4 완료 기준인 에뮬레이터 한 판 진행 미검증. P08 휴대폰
  '내 승패·점수 변화'는 public에 라운드 승자 필드가 없어 계약 변경 판단 필요. 공통
  `TabletGameMenuOverlay`·연결 띠·태블릿 90° 배치·T07 +1·T09 선후공 강조·P04/P07 본인 숫자
  표시는 S5·S6.
- 검증(모두 exit 0): `packages/game_eleven` analyze 0건, test 25/25 PASS; 경계 검사 위반 0건;
  루트 registry·manifest 테스트 PASS; `dart run :mosigame test session` 5단계 PASS,
  working-tree mutation 없음. `validate --full` 미실행.

<a id="s4-emulator-e2e-20261123"></a>
### 2026-11-23 S4 로컬 에뮬레이터 한 판 검증

- 환경: `node tool/emulator/local.mjs start`(demo-mosigame-e13, 운영 접근 없음), iOS 시뮬레이터
  iPad Pro 11(태블릿)·iPhone 17 2대(휴대폰), `flutter build ios --simulator --debug
  --dart-define=MOSIGAME_BACKEND=local` exit 0. 게스트 계정 2개와 태블릿 게스트 계정을 썼다.
- 사전 조치(저장소 변경 없음): 로컬 Firestore에만 `games/eleven`(enabled·free) 문서를 추가했다.
  `tool/emulator/functions.cjs`가 RTDB 트리거를 5개로 고정 검사하는데 현재 코드는 6개
  (`syncRealtimeRoomJoinPreview`, 2026-11-12 `1135425a` 추가)라 Functions 로드가 실패했다.
  ELEVEN과 무관한 기존 결함이며, 이번에는 ignored `build/e13-runtime/index.cjs`만 6으로
  바꿔 진행했다. tracked 파일 수정은 별도 판단이 필요하다.
- 결과(PASS): 방 생성→2인 참가→ELEVEN 선택→자리 배치→`start_game`→첫 선공 뽑기 2회→
  공개·자동 `complete_phase`→R1 선공 제출·후공 미리 선택·후공 60초 시간 초과(태블릿
  `timeout_turn` 1회만 반영, 무작위 자동 제출)→R2 동점(점수 유지·선공 유지)→R3–R7 승리→
  6:0, 남은 4라운드로 `earlyEnd` 종료. R6 뒤 5:0·남은 5라운드에서는 계속(경계 확인).
  태블릿 T01·T02·T04·T05·T10/T13(조기 종료 이유·기록 색만), 휴대폰 P01·P02·P03·P04·P05·P08·
  P10·P11을 화면으로 확인했다. 휴대폰은 가로로 표시됐다. 다시 하기(`restart`)도 새 판을 만들었다.
- 발견·수정(S3 서버 결함): RTDB가 빈 객체를 저장하지 않아 시작 직후 `public.draw.picks`가
  사라지고 첫 뽑기가 "뽑기 순서 또는 타일 위치가 올바르지 않습니다"로 거절됐다.
  `normalizeElevenGame`에서 `draw.picks`와 플레이어 `tiles`를 복원하도록 고치고 RTDB 저장
  모양을 흉내 낸 회귀 테스트 2개를 추가했다. `npm run build`·`npm run lint` exit 0,
  `node --test test/*.test.mjs` 636/636 PASS. 수정 뒤 같은 판에서 뽑기가 정상 진행됐다.
- 미확인·후속:
  - 다시 하기 직후 태블릿 설정의 '게임 종료'가 서버를 호출하지 않았다. 새 게임 인스턴스로
    구독을 다시 묶으며 `run()`의 `commandInFlight`가 해제되지 않았을 가능성이 높다(추정,
    미확인). 라이어스포커는 이 플래그를 직접 해제한다. 그래서 수동 종료·퇴장 시 방 복귀(수정 2)는
    이번에 실기 확인하지 못했다.
  - 결과·공개 연출(T03·T06·T07·T08·T09, P06)은 0.6–2초라 화면 포착 전 지나갔다. 서버 상태로는
    자동 제출·동점·승자 기록을 확인했다.
  - 운영과 무관한 관찰: 첫 `selectRealtimeRoomGame` 콜드 스타트가 6.8초라 시작 버튼이 멈춘 것처럼
    보였다. 휴대폰 제출 버튼의 비활성 상태가 어두운 배경에서 거의 보이지 않는다(S5 디자인).
- 작업 트리: 빌드 전후 `ios/` tracked diff 해시와 swiftpm `Package.resolved` 해시가 같았다.
  새 변경은 `functions/src/eleven/game.ts`, `functions/test/eleven-game.test.mjs`뿐이다.
  `validate --full`은 실행하지 않았다.


<a id="s4-restart-end-followup-20261123"></a>
### 2026-11-23 S4 다시 하기 뒤 종료 후속

- 원인 확인: `GameSessionController.run()`이 명령 중 `retrySession()`으로 구독 세대가
  바뀌면 응답을 무시하면서 `finally`의 `commandInFlight` 해제도 건너뛰었다. 재구독 후에도
  같은 컨트롤러가 살아 있어 뒤이은 `end_game`이 시작 전에 거절될 수 있었다.
- 공통 컨트롤러에서 이전 구독의 응답·오류는 계속 무시하되, 완료된 명령의 진행 잠금은
  컨트롤러가 살아 있는 한 해제하도록 고쳤다. 재구독 전후 요청 순서를 재현한
  `game_session_controller_test.dart` 회귀 테스트를 추가했다. 수정 전에는 플래그가
  `true`로 남아 FAIL(exit 1), 수정 뒤 7/7 PASS(exit 0)였다.
- 로컬 에뮬레이터 도구의 RTDB trigger 수를 실제 export 6개로 맞췄다. smoke의 카탈로그
  기대값 4개도 현재 fixture 8개와 달라, fixture의 ID 목록과 직접 비교하도록 고쳤다.
  `node tool/emulator/local.mjs check`는 첫 실행에서 카탈로그 기대값으로 FAIL(exit 1),
  수정 뒤 1/1 PASS(exit 0), Functions와 RTDB trigger 6개 로드, 포트 해제를 확인했다.
- 관련 검증(모두 exit 0): `dart run :mosigame test session` 5단계 PASS(루트 Flutter
  264개, Functions 217개), `packages/game_kit` `flutter test --no-pub` 155/155,
  `packages/game_eleven` `flutter test --no-pub` 25/25, Functions ELEVEN 규칙·게임
  26/26, 수정 파일 `flutter analyze` 0건, 패키지 경계 위반 0건, `git diff --check` 0건.
  `flutter build ios --simulator --debug --dart-define=MOSIGAME_BACKEND=local`도 exit 0.
  빌드 전후 `ios/` tracked diff와 SwiftPM `Package.resolved` 해시는 동일했다.
- demo 로컬 에뮬레이터와 iPad 1대·iPhone 2대에서 앱을 설치·실행했지만, 화면 조작
  도구가 Simulator 창을 열지 못해 '다시 하기 → 수동 종료'와 휴대폰 퇴장 뒤 방 복귀는
  이번에는 직접 확인하지 못했다. 에뮬레이터와 시뮬레이터 3대는 종료했다.
- `validate --full`은 사용자 지시로 실행하지 않았다. 운영 접근, 배포, 커밋, push 없음.
  다음은 해당 화면 흐름의 수동 재검증이며, 결과를 확인하기 전에는 종료·방 복귀를
  실기 통과로 기록하지 않는다.


<a id="s4-manual-end-leave-20261123"></a>
### 2026-11-23 S4 종료·퇴장 수동 재검증 결과

- 사용자가 로컬 백엔드와 iOS 시뮬레이터에서 앞서 남은 두 테스트 영역
  (`다시 하기 → 게임 종료`, `진행 중 휴대폰 퇴장`) 모두 성공했다고 보고했다.
  이 결과는 사용자 수동 확인이며, 이번 기록에서 서버 상태나 화면 영상을 별도로 재조회하지 않았다.
- 기본 iPhone 17에는 이전 앱 빌드가 설치되어 로컬 방 코드를 찾지 못했다.
  동일한 `MOSIGAME_BACKEND=local` 빌드를 기본 iPhone 17에 설치·실행하고 실행 파일
  해시가 Player 2·Player 3·iPad와 일치함을 확인한 뒤 재검증했다.
- `validate --full`은 사용자 지시대로 미실행이다. 커밋·push·배포도 하지 않았다.

<a id="s5-0a-20261125"></a>
### 2026-11-25 S5 계획 병렬화 · D0 디자인 기준 · S5-0a 계약·서버 (Claude, Cowork)

- 노션 5절 S5·S6·S7을 병렬 레인 구조로 수정하고 작업 방식 하위 페이지를 만들었다.
  하준 확인 지점: ① S5-0 기준 커밋 승인 ② 병합 후 스크린샷 검토 ③ validate --full 승인·결과.
- `lib/gen/*.gen.dart` 기존 수정 원인: 이미 등록된 자산·글꼴을 build_runner가 다시 만든 결과
  (2026-11-25 02:19 KST, 수동 수정 흔적 없음).
- 루트 `pubspec.yaml`에 `StardosStencil`(Bold, weight 700) 등록. 생성은 S5-0b에서.
- D0: 디자인 캔버스 버전 1795541629-f371에서 `docs/design/eleven/` 생성(화면 PNG, screens.md,
  motion.md, motion-frames, data). Playwright 렌더링, 숫자 글꼴은 Stardos 미로드라 PNG의 숫자
  모양은 screens.md 토큰 기준. 시안의 공용 뽑기 카드는 모두 1–9 9장.
- S5-0a 계약 변경(2026-11-25 하준 승인): 공용 뽑기 1–9 9장·slotIndex 0–8,
  `public.lastRoundResult: {round, winnerUid}` 추가. 계약 문서 2·4.1·4.2·4.4·5·7·9절,
  `functions/src/eleven/{rules,game,callables,types}.ts`, 테스트 2개 파일 수정.
  RTDB rules는 game/public 필드 검증이 없어 변경 없음.
- 검증(작업 폴더 `functions/`, Cowork 리눅스 VM에서 맥 node_modules 사용):
  - `npx tsc` exit 0
  - `node --test test/eleven-rules.test.mjs test/eleven-game.test.mjs` 28/28 PASS
  - `node --test test/*.test.mjs` 673/673 PASS, exit 0
  - `npm run lint` exit 0
  - `python3 tool/check_package_boundaries.py` 위반 0건, exit 0
  - validate --full 미실행(승인 대상). 커밋 없음.
- 다음: S5-0b(맥 Claude Code, `docs/planning/eleven-lanes/S5-0B.md`).

<a id="s5-0b-20261125"></a>
### 2026-11-25 S5-0b 앱 공통 기반 (Claude Code, 맥 로컬)

- 지시: `docs/planning/eleven-lanes/S5-0B.md`. 브랜치 `feature/black-and-white-ui`, HEAD
  `5db37ff1`, 기존 미커밋 변경과 `stash@{0}` 보존. 새 Issue·브랜치는 만들지 않았다(지시문이
  이 작업 트리에서 진행하도록 정함). 커밋 없음.
- 생성: 루트에서 `dart run build_runner build --delete-conflicting-outputs` exit 0(옵션 무시
  경고만), `flutter pub get` exit 0. `lib/gen/fonts.gen.dart`에 `FontFamily.stardosStencil`
  생성 확인. 패키지는 앱 `lib/gen`을 import할 수 없어 `ElevenNoirFonts.number = 'StardosStencil'`
  문자열 상수를 쓴다.
- 앱 계약 반영(`packages/game_eleven`):
  - `tiles.dart`: `elevenDrawSlotCount` 11 → 9, `elevenDrawTiles = [1..9]`,
    `elevenIsDrawSlot(0–8)`. 공개된 뽑기 카드 색은 손패 규칙(짝수 흑, 홀수 백, 결정 4).
  - `public_state_mapper.dart`: `ElevenRoundResult`(`lastRoundResult` 키 없음 → null,
    `winnerUid` 없음·null·빈 값 → 동점), `ElevenRoundOutcome{win,lose,tie}`,
    `ElevenDrawView.canPick`(범위 밖·이미 고른 위치 false). 숫자·합·판정 유형 필드 없음.
  - `game_state.dart`: P08용 `currentRoundResult`(현재 라운드 결과만), `roundOutcomeFor(uid)`.
- 공통 디자인 부품(`lib/shared/`). 토큰 폴더 이름은 `noir/`다. 루트 `.gitignore` 59행
  `design/`이 모든 `design` 폴더를 무시해 `lib/shared/design/`은 git에 올라가지 않기 때문이다
  (`.gitignore`는 바꾸지 않음).
  - `noir/noir_tokens.dart`(screens.md 1절 색·반경·테두리·그림자·흐림·간격),
    `noir/noir_text.dart`(글자 단계, 숫자 StardosStencil 700·결정 8, 본문 400 → 500),
    `noir/noir_motion.dart`(MotionKit 1–9·프로토타입 흐름 시점·`Cubic` 곡선),
    `noir/noir_toast_schedule.dart`(T01–T12 토스트 문구·유지·색 시간표).
  - `widgets/noir_tile.dart`(흑/백/뒷면/빈 자리 × 보통·선택·사용함·잠김·흐림·승리·패배·고름,
    손패·패널·안내·슬롯·뽑기 카드·전적칸 크기), `widgets/noir_toast.dart`(8px 떠오름·
    한 번만 재생·동작 줄이기 시 투명도만·재접속 시 최종 상태).
- `timing.dart` 변경(motion.md 기준, 값은 noir_motion.dart에서 계산):
  roundResult 2000 → 3200ms(프로토타입 ④ 새 라운드 전환), drawReveal 600 → 4700ms(①·⑧ 두 번째
  선택 → 판 전환), roundIntro 800 → 1400ms(T09 토스트 0.2+1.0+0.2), submit 300 → 350ms
  (MotionKit 3 딜). finalWin 1500ms 유지. 지금 S4 태블릿 골격의 `complete_phase`·T09 겹침
  시간도 이 값으로 바뀐다.
- 화면 문구: `game_copy.dart`에 `ElevenScreenCopy` 추가(T01–T13·T13-B, P01–P11, G1–G8 원문).
  `test/shared/screen_copy_test.dart`가 screens.md 표와 화면별로 양방향 비교한다.
- 화면 ID: `ElevenPhoneScreen`·`resolveElevenPhoneScreen`(P01–P11·G1–G8),
  `ElevenTabletScreen`·`resolveElevenTabletScreen`(T01–T13·T13-B)을 기존 `game_stage.dart`에
  추가. 시간 연출로 갈리는 화면(G6→P08, G7→P10/P11, T06→T07, T10→T13, T09)은 레인이 넘기는
  `roundResultRevealed`·`gameEndRevealed`·`roundIntroActive`로 고른다. 기존 Stage enum은 유지.
- 디자인 가드 `test/shared/design_guard_test.dart`: `lib/phone/**`, `lib/tablet/**`에서
  `Color(0x`, `Colors.`, `fontFamily:`, `TextStyle(`, 숫자 `Duration(`, `Curves.`, `Cubic(`
  금지. 기존 위반 20줄(S4 골격 `TextStyle(` 18, `Color(0x99000000)` 1, `Duration(200ms)` 1)은
  레인 범위 화면이라 허용 목록(파일·규칙·줄 내용·이유)에 두었고, 사라지면 테스트가 허용 목록
  정리를 요구한다.
- 골든 3개(`test/shared/goldens/`): 휴대폰 손패 상태, 태블릿 슬롯·뽑기 카드·전적칸, 토스트 글자.
  macOS에서만 비교(다른 OS는 group skip). 테스트에는 한글 글꼴이 없어 한글은 상자로 그려진다.
- 검증(작업 폴더 `packages/game_eleven`):
  - `flutter test --no-pub` 111/111 PASS, exit 0
  - 루트 `flutter analyze --no-pub packages/game_eleven` No issues, exit 0
  - `dart format --output=none --set-exit-if-changed packages/game_eleven/lib packages/game_eleven/test` exit 0
  - 루트 `python3 tool/check_package_boundaries.py --max 0` 위반 0건, exit 0
  - 실행 전후 `git status --porcelain` 비교: 이번 작업 파일 외 tracked/unignored 변경 없음
    (pubspec.lock 변화 없음). functions는 손대지 않아 생략. validate --full 미실행(승인 대상).
- 하준 확인 필요:
  1. 본문 글꼴 Noto Sans KR은 앱에 번들되어 있지 않아 기기 글꼴로 대체된다. 번들은 새 asset.
  2. P08은 시안에 “내가 이겼어요! +1”과 선공 안내 “내가 먼저 내요”만 있다. 진 경우·동점·후공
     문구가 없어 키를 만들지 않았다.
  3. 카드 모서리 점은 측정 자료에 첫 점 위치만 있어 나머지 두 점 간격은 기준 PNG를 보고 맞췄다.
  4. `game_theme.dart`의 S4 임시 색(`ElevenColors`)은 가드 규칙 밖이라 남겨 두었다. 게임 목록
     테이블 색(`ElevenColors.table` #111111)도 바꾸지 않았다.

<a id="s5-lanes-setup-20261125"></a>
### 2026-11-25 S5 레인 준비 (Claude Code, 맥 로컬)

- 하준 지시로 S5-0 기준 커밋을 승인받아 진행. 커밋: `6e6a1ede`(S5-0a), `06cb21cf`(S5-0b),
  `678104e5`(디자인 기준 자료 추적), 이 항목의 레인 준비 커밋.
- 디자인 기준 자료: `.gitignore` 59행 `design/`이 `docs/design/eleven`을 무시해 레인 worktree에 없고
  `screen_copy_test`가 다른 checkout에서 실패하는 문제를 고쳤다. `!docs/design/` 예외로 추적하고, 모션
  프레임은 긴 변 1080px·JPEG 품질 60으로 줄였다(45MB → 10MB, 원본 PNG는 git 밖
  `motion-frames-full/`). 추적 용량 약 19MB.
- 레인이 같은 파일을 고치지 않도록: 디자인 가드 허용 목록을 `test/phone/`·`test/tablet/`의 레인 소유 파일로
  나눴고, `test/widgets_test.dart`를 `test/shared/entry_test.dart`·`test/phone/tile_rack_test.dart`·
  `test/tablet/draw_grid_test.dart`로 나눴다(뽑기 테스트 값을 1–9로 정정).
- 검수 스크린샷 도우미 `test/support/eleven_test_support.dart`: 숫자 StardosStencil, 한글은 저장소의
  IBMPlexSansKR을 “Noto Sans KR” 이름으로 등록해 실제 글자로 그린다. `ELEVEN_REVIEW=1`일 때만
  `review_out/<레인>/`에 저장(`.gitignore`에 `review_out/` 추가). 골든 3개를 이 글꼴로 다시 만들었다.
- 지시문: `docs/planning/eleven-lanes/LANES-COMMON.md`, `LANE-A.md`, `LANE-B.md`, `LANE-C.md`.
  스크립트: `scripts/eleven_lanes.sh`(worktree `~/Developer/projects/project00-lanes/lane-{a,b,c}`,
  브랜치 `eleven/lane-a-phone`·`eleven/lane-b-tablet`·`eleven/lane-c-integration`).
- 레인 표시 결정(Claude): 문구의 사람 이름은 실제 닉네임, 아바타·A/B 표식 글자는 좌석 표시(seatIndex 0 = A).
  P08 패배·동점·후공 문구는 하준 결정 전까지 만들지 않고 레인 A가 요청으로 남긴다.
- 검증: `packages/game_eleven` `flutter test --no-pub` 111/111 PASS exit 0, `flutter analyze --no-pub
  packages/game_eleven` exit 0, `dart format --set-exit-if-changed` exit 0, 패키지 경계 0건 exit 0,
  `bash -n scripts/eleven_lanes.sh` exit 0. validate --full 미실행.

<a id="s5-lane-a-review1-20261125"></a>
### 2026-11-25 레인 A 검수 1회차 · 공통 부품 보강 (Claude Code)

- 레인 A 검수 판정 FIX(`project00-lanes/lane-a/docs/planning/eleven-lanes/REVIEW-A.md`). 레인 검증
  재실행: 패키지 테스트 131 통과(캡처 33 skip), analyze·format·경계 PASS, 디자인 가드 허용 목록 비움.
- 공통 부품 보강(REVIEW-A B1–B6): `ElevenNoirDashedBox`·`ElevenDashedBorderPainter`(점선 상자),
  `ElevenNoirIcon`(나가기·규칙·설정 선 아이콘), `ElevenNoirTiltedBadge`·`ElevenNoirBadgeLayout`,
  `ElevenNoirIconSpec`, 안내 카드 간격·요약줄 토큰, 타일 `placeholder` 면·`guideWin`/`guideLose` 상태·
  `phoneSummaryMini` spec·`phoneGuide` 모서리 숫자, `ElevenPhoneEndMotion`(프로토타입 ⑥ 휴대폰 레이어),
  문구 `pickTilePrompt`·`emptyValue`·`preselectPrompt`(프로토타입 ② 원문), 룰북 본문 초안
  `rulebookMarkdown`(계약 2절 요약, 하준 확인 대상). B7(P08 패배·동점·후공 문구)은 하준 결정 대기.
- 검증: 패키지 테스트 119/119 PASS exit 0, analyze exit 0, format exit 0, 경계 0건 exit 0. 골든
  `phone_parts.png` 추가.
- P08 문구 하준 결정(2026-11-25, Claude 제안 말투 채택): 진 경우 “상대가 이겼어요”, 동점 “동점이에요! +0”,
  후공 표식 “후공”, 후공 안내 “상대 다음에 내요”. `ElevenScreenCopy.roundOpponentWon`·`roundTieStatus`·
  `secondMark`·`iPlayAfterOpponent` 추가. REVIEW-A B7 해제. 룰북 본문 초안은 아직 하준 확인 전.

<a id="s5-lane-bc-review1-20261125"></a>
### 2026-11-25 레인 B·C 검수 1회차 · 공통 부품 보강 2 (Claude Code)

- 레인 B 판정 FIX(REVIEW-B.md, A1–A12), 레인 C 판정 FIX 가벼움(REVIEW-C.md, A1–A5). 재실행: 레인 B
  analyze No issues·테스트 126 통과 2 skip, 레인 C functions build·lint exit 0·테스트 680 통과 1 skip 0 실패.
- 레인 C 에뮬레이터 BLOCKED 원인: 이 맥에 Java 런타임 없음(`java -version` 실패 확인). 설치는 새 도구라 하준 승인 대상.
- 공통 부품 보강(REVIEW-B B1–B4): `ElevenNoirCrown`(svg path, 태블릿 54×34·휴대폰 76×44),
  `ElevenNoirSpark`·`ElevenNoirSparkBurst`(10×10·테두리 2·반경 2, 크림·경고 빨강 번갈아, `kESp0–5` 원자료),
  `ElevenNoirStage`(`.stage` 사선 배경), `historyCell` 모서리 점(1.2, 7/10.2), `historyTie`·`historyTieMark` 글자 스타일.
  조각 시간 해석 정정: `sparkTravel` 980ms 안에 처음 140ms 동안 나타난다(kNSp 770→910→1750).
- 검증: 패키지 테스트 123/123 PASS exit 0, analyze·format·경계 exit 0. 골든 `tablet_parts.png` 추가.

<a id="s6-m-20261125"></a>
### 2026-11-25 S6-M 병합 (Claude Code)

- 레인 검수 최종: A 3회차 PASS, B 2회차 PASS, C 2회차 PASS(각 `docs/planning/eleven-lanes/REVIEW-*.md`).
- 레인 커밋: `6eb440d4`(A 휴대폰), `e68ab7a9`(B 태블릿), `c6014223`(C 통합 준비). 기능 브랜치에 A → B → C 순서로
  `--no-ff` 병합(`fcf837c2`, `7970d2e6`, `946583aa`), 충돌 없음. 세 레인 모두 `02e43e77`에서 출발.
- 공유 파일 요청: 레인 검수 중 공통 부품 커밋(`dbd9922d`, `6dce2b69`, `02e43e77`)으로 모두 반영해 병합 시 남은 요청 없음.
- 시스템 맵(`docs/engineering/MOSIGAME_SYSTEM_MAP.html`) 갱신: 확인일 2026.11.25, ELEVEN 게임 정보·8단계·
  Functions 7개 설명·그룹·카탈로그 상태·게임 화면 안내(규칙·장면·단계별 캡처 16장 JPEG)를 레인 C 초안 기준으로 추가.
  캡처는 `docs/engineering/screenshots/system-map/eleven_*.jpg`(sips가 WebP를 쓰지 못해 JPEG, 약 1MB). 템플릿이
  확장자가 있는 캡처 이름을 그대로 쓰도록 이미지 경로 한 줄을 바꿨다(기존 .webp 캡처는 그대로). `node --check` 통과.
- 검증(병합 결과):
  - `packages/game_eleven` `flutter test --no-pub` 159 PASS·37 skip(검수 캡처), exit 0
  - 루트 `flutter analyze --no-pub` No issues, exit 0
  - `dart format --set-exit-if-changed packages/game_eleven/lib packages/game_eleven/test` exit 0
  - `python3 tool/check_package_boundaries.py --max 0` 위반 0건, exit 0
  - `functions/` `npm run build` exit 0, `npm run lint` exit 0, `node --test test/*.test.mjs` 681 PASS·1 skip·0 FAIL
  - validate --full 미실행(S7 승인 대상). 에뮬레이터 시나리오는 Java 21 부재로 미실행.
- 스크린샷 묶음: `packages/game_eleven/review_out/S6-M.html`(git 제외) — 시안과 구현 캡처를 화면 ID별로 나란히 둠.
  하준 확인 ②(휴대폰·태블릿 스크린샷 검토) 대기.
- 레인 worktree·브랜치(`project00-lanes/lane-{a,b,c}`, `eleven/lane-*`)는 지우지 않았다(하준 확인 뒤 정리).

<a id="s6-m-review2-20261125"></a>
### 2026-11-25 S6-M 스크린샷 검토 ② 반영 (하준 → Claude Code)

- 하준 검토 결과 수정 2건:
  1. G6: 그림 줄이 뒷면 카드·회색 카드로 나왔다. 시안은 이번 라운드에 낸 두 타일의 **색**(숫자 없음, 안쪽선·모서리 점)이고
     이긴 쪽 빨간 외곽선(4px, offset 3), 진 쪽 투명도 .4다. `currentRound` 색과 `lastRoundResult`로 그리게 고쳤다
     (왼쪽 나, 오른쪽 상대, 동점은 둘 다 그대로). 공통 spec `ElevenTileSpec.phoneGuideColor` 추가.
  2. 뒷면 카드(P01·G1·G2·G8 그림 줄, 태블릿 뒷면 슬롯)에 안쪽 1px 선이 없었다. 측정값(`.back::before` inset 5/9,
     잉크 55%)대로 공통 타일이 뒷면에도 안쪽선을 그린다.
- 하준 결정(시안과 다르게 유지): ① 글꼴은 사전에 합의한 글꼴(숫자 StardosStencil, 본문 대체)을 쓴다.
  ② 카드 **앞면** 테두리는 구현 결과가 더 낫다고 판단해 현재 구현을 유지한다.
- 검증: `packages/game_eleven` `flutter test --no-pub` 159 PASS·37 skip exit 0(G6 색·외곽선·흐림 위젯 테스트 추가),
  analyze·format·경계 exit 0. 골든 `tablet_tiles.png`, 검수 캡처, 시스템 맵 캡처 16장 갱신.

<a id="s7-20261125"></a>
### 2026-11-25 S7 진행 (Claude Code)

- 하준 결정: Java 21 설치 진행, zh-Hans·zh-Hant 게임 이름 `ELEVEN`(계약 1절·10절 갱신), 번역은 Claude가 직접.
- Java: `brew install openjdk@21` exit 0(21.0.13.1, keg-only). `~/.zshrc`·시스템 Java 링크는 바꾸지 않고 명령마다
  `PATH=/opt/homebrew/opt/openjdk@21/bin:$PATH`로 쓴다.
- S7(가) 에뮬레이터: `node tool/emulator/local.mjs start` → BLOCKED. `tool/emulator/functions.cjs`가 RTDB 트리거를
  6개로 고정 검사하는데 현재 8개다(추가 2개 `pushGameStatus`·`pushGameTurn`은 develop 병합 `a582cd1d` 푸시 알림,
  ELEVEN과 무관). 공용 도구 파일이라 수정하지 않고 하준 승인 대기. 에뮬레이터는 내렸고 포트 해제 확인.
- S7(나) 번역: `game_copy.dart`의 `_ko` 임시 표시 160개를 `GameLocale.select(ko, en, zhHans, zhHant)`로 바꿨다
  (룰북 본문 포함). 한국어는 그대로(시안 원문 테스트 통과). `test/shared/copy_locale_test.dart` 추가: en·zh 값에
  한글 없음, locale 전환 시 문구 변경, 룰북 5개 항목 유지. 실기기에서 언어별 길이·잘림은 S8 확인 대상.
- 검증: `packages/game_eleven` `flutter test --no-pub` 162 PASS·37 skip exit 0, 루트 `flutter analyze --no-pub`
  exit 0, format·경계 exit 0. validate --full 미실행(승인 대상).
- S7(가) 에뮬레이터(하준 승인: 도구 트리거 수 수정): `tool/emulator/functions.cjs`의 RTDB 트리거 고정 검사를 6 → 8로
  고쳤다(늘어난 2개는 develop의 푸시 알림 트리거). `tool/emulator/backend.test.mjs`는 예전부터 5를 기대해 이미 맞지 않지만
  ELEVEN 범위 밖이라 그대로 두었다(별도 정리 필요).
- 레인 C 에뮬레이터 시나리오(`functions/test/eleven-emulator.test.mjs`) 결함 3개를 실행하며 고쳤다:
  ① 카탈로그 문서를 firebase-admin Firestore에 임의 자격 증명으로 쓰려다 `firestore/invalid-credential` →
  공용 fixture처럼 에뮬레이터 REST(Bearer owner)로 변경. ② 정리 때 `rooms/{code}`만 지워 태블릿의
  `controllerRooms`·`roomCreateSlots`·`roomCreateRequests`가 남아 다음 실행의 방 만들기가 FAILED_PRECONDITION →
  함께 지운다. ③ 시작·재시작이 직후 접속 동기화 트리거와 겹치면 서버가 의도대로 ABORTED(“참가자 또는 좌석이
  바뀌었습니다. 다시 시도해주세요”)를 돌려준다 → 앱의 재시도처럼 ABORTED일 때만 최대 5회 재전송.
- 결과: `ELEVEN_EMULATOR=1 … node --test functions/test/eleven-emulator.test.mjs`(Java 21 PATH, `node tool/emulator/local.mjs start`)
  5회 연속 PASS. 방 생성 → 2인 참가 → ELEVEN 선택·자리 → 한 판 → 결과 → 재인증 읽기 → 다시하기 → 오래된 명령 무시 →
  수동 종료 → 다시하기 → 퇴장(승자 없음). 에뮬레이터 종료, 포트 해제 확인. `functions` lint exit 0, 기본 테스트 681 PASS·1 skip.
- 관찰(서버 변경 없음): 같은 방에서 명령 직후 다시하기를 누르면 드물게 위 ABORTED가 날 수 있다. 서버 설계상 재시도 대상이며,
  태블릿은 기존 요청 복구 화면으로 재시도를 보여 준다. S8 실기기에서 빈도를 본다.
- 시뮬레이터 3대(태블릿 1·휴대폰 2) 화면 확인은 아직 하지 않았다(S8 실기기와 함께 진행 예정).
- S7 전체 검증(하준 승인): HEAD `ca233d0c`에서 저장소 루트 `dart run :mosigame validate --full` → **PASS, exit 0**.
  15단계 통과·실패 0·BLOCKED 0(preflight, dart-format, flutter-analyze, flutter-test, game_kit·liars_poker·final_call·
  mafia·holdem·yut·russian_roulette·eleven 패키지 테스트, functions-lint, functions-test 681 PASS·1 skip,
  working-tree-mutation). 실행 전후 작업 트리 변화 없음.
- 남은 일(S8 이후): 시뮬레이터·실기기 3대 화면 확인(D01–D17, 언어별 길이·잘림 포함), 룰북 본문 하준 확인,
  레인 worktree·브랜치 정리, TEST 배포(별도 승인), `tool/emulator/backend.test.mjs` 트리거 수(5) 정리.

<a id="s8-test-deploy-20261125"></a>
### 2026-11-25 S8 TEST 배포 (Claude Code, 하준 승인: Functions 전체 후보·카탈로그, rules 제외)

- 기준: `feature/black-and-white-ui` `7d4d5e30`(push 완료). 프로젝트 TEST `ban-pick-simulator`만. 운영 접근 없음.
- `npm --prefix functions run deploy:test -- --project=ban-pick-simulator` → **exit 2(부분 실패)**. 기존 함수 업데이트와 ELEVEN
  7개(`game_eleven_start_game`·`pick_draw_tile`·`submit_tile`·`timeout_turn`·`complete_phase`·`end_game`·`leave_game`,
  asia-northeast3) 생성은 성공했으나 7개 모두 “Failed to set invoker”(공개 호출 IAM 설정 실패, `roles/functions.admin` 부족 추정).
- ELEVEN 7개만 다시 배포(`firebase deploy --config ../firebase.test.json --only functions:mosigame-test:game_eleven_* --project
  ban-pick-simulator --non-interactive`) → exit 0이지만 invoker는 여전히 없음. 확인: 인증 없이 POST하면 ELEVEN 함수는
  Cloud Run **403 Forbidden**, 기존 `game_russian_roulette_start_game`은 함수 응답 401(로그인이 필요합니다). → 앱에서 ELEVEN
  명령이 아직 호출되지 않는다. **프로젝트 소유자가 7개 서비스에 `allUsers` → `roles/run.invoker`를 줘야 한다.**
- TEST Firestore 카탈로그 `games/eleven` 생성(create만, 기존 문서 없음): enabled true, storeVisible false, accessType paid,
  min/max 2, playTime 10, order 14, 이름·설명·규칙·장르 ko·en·zh-Hans·zh-Hant. 설명·장르 문구는 Claude 초안.
- 테스트 계정 `ownedGames`: 요청 계정은 아직 TEST Auth에 없어(조회 결과 사용자 없음) 추가하지 못했다. TEST 빌드로 한 번
  로그인한 뒤 추가한다.
- RTDB rules는 이번에 배포하지 않았다(하준 선택). TEST rules에 `game/controller` 읽기 규칙이 없으면 태블릿 전적판이 비어 보일 수 있다.
- (후속) 하준이 Cloud Run 콘솔에서 ELEVEN 7개 서비스의 인증을 “공개 액세스 허용”으로 바꿨다. 재확인: 무인증 POST →
  7개 모두 함수 응답 401 “로그인이 필요합니다”(403 해소). 남은 것: 테스트 계정 TEST 로그인 뒤 `ownedGames`에 eleven 추가.
- iOS TEST 빌드: `flutter run … --dart-define=MOSIGAME_BACKEND=test`가 Swift Package Manager에서 Firebase iOS SDK 충돌
  (firebase_core·messaging·app_check 12.19.3 vs auth·firestore·functions·database·storage·crashlytics 12.18.0, develop 병합
  `a582cd1d`에서 유입, ELEVEN 무관)로 실패. 하준 승인으로 이 맥에서만 `flutter config --no-enable-swift-package-manager`,
  `flutter clean` 뒤 CocoaPods(`Podfile.lock`, 전부 12.19.3)로 `flutter build ios --simulator --debug --dart-define=MOSIGAME_BACKEND=test`
  → exit 0. 추적 파일(`ios/Runner.xcodeproj/project.pbxproj`, `ios/Podfile.lock`) 변화 없음. 플러그인 버전 정렬은 develop 후속 과제.
- 테스트 계정: `dongdong7@handong.ac.kr`(Google 로그인)으로 TEST 첫 로그인 뒤 `users/{uid}.ownedGames`를 `[]` → `["eleven"]`로 갱신
  (TEST Firestore, 해당 필드만 updateMask). 다시 읽어 확인.
- 실기기 확인 첫 결함: 태블릿 전적판이 점수가 바뀌어도 비어 있음. 원인: TEST RTDB rules에 `game/controller` 읽기 규칙이
  없어(`game` `.read:false`, public·private·server만) 태블릿의 `controller/history` 구독이 거부됨. 앱 코드 문제 아님.
  하준 승인으로 `firebase deploy --only database --config firebase.test.json --project ban-pick-simulator --non-interactive`
  → exit 0. 배포 전 차이는 추가 3개(`game/controller/.read` controller만, `seatingPreference/.read` controller만,
  `.write:false`), 배포 후 TEST rules = 저장소 `database.rules.json` 일치 확인.

<a id="s8-device-fix1-20261125"></a>
### 2026-11-25 S8 실기기 확인 1차 결과 반영 (하준 D01–D17 → Claude Code)

- 하준 결과: D01–D11, D14, D16, D17 통과. D12 실패(휴대폰 강제 종료 뒤 재실행 시 방 복귀 안 됨), D13 보류(iOS 방법),
  D15 휴대폰 문구 번역 안 됨. 추가 결함 4건.
- 수정:
  1. 전적판이 카드 결과 공개 전에 승패를 보임 → 결과 단계(`roundResult`)에서는 이번 라운드 행을 숨기고 다음 라운드가
     시작될 때 채움(`tablet/widgets/noir_board.dart`, `test/tablet/history_timing_test.dart`).
  2. 뽑기 결과가 태블릿 뒤집기 전에 휴대폰에 먼저 보임 → `resolveElevenPhoneScreen(drawResultRevealed)` 추가, 휴대폰은
     `drawReveal` 진입 뒤 `ElevenDrawMotion.flipAt`(1.9초)까지 G3/G8 유지(재접속 시 바로 결과). 테스트 추가.
  3. 휴대폰 아바타가 A/B 글자 → 고른 캐릭터 얼굴(game_kit `MosiFace`), 정보가 없으면 좌석 글자. 상단 칩·P10/P11 승자 아바타.
  4. 다시하기 때 “타일 선택” 토스트 2번 → 토스트 재생 키에서 `revision`을 빼고 시작 시각·phase·round·뽑기 수·화면 ID로
     바꿈(revision은 화면과 무관한 복구·준비 쓰기에도 오름).
- D15 조사: 휴대폰 화면 코드는 모든 문구를 번역 키로 그리며, 앱 언어를 en·zh-Hans로 바꾼 위젯 테스트에서 한국어가 남지
  않음(`test/phone/locale_screen_test.dart`). 언어는 기기·앱별 설정(`GameLocale.current = settings.language.locale`)이라
  휴대폰 앱의 언어 설정이 한국어였을 가능성이 높다. 하준 확인 대기.
- D12 조사: 재실행 복귀는 플랫폼 공통 흐름(`PlayerRoomSessionStore` → `restorableSession` → 자동 복귀)이며 ELEVEN 전용
  분기는 없다. 당시 방이 이미 닫혀 서버 상태를 볼 수 없어 재현 정보 대기.
- 검증: `packages/game_eleven` `flutter test --no-pub` 168 PASS·37 skip, 루트 `flutter analyze --no-pub` exit 0, format·경계 exit 0.

### 2026-11-25 S8 실기기 확인 2차 결과 반영 (하준 → Claude Code)

- 하준 결과: 1차 수정 확인 중 추가 결함 4건 보고 → 수정 뒤 R7–R10 실기기 모두 통과.
- 수정:
  1. 영어 “Selected” 배지가 타일 폭에 묶여 “Selecte / d”로 줄바꿈 → 배지 영역을 타일 좌우로 40px 넓히고 한 줄 고정
     (`shared/widgets/noir_tile.dart`, `ElevenNoirBadgeLayout.selectedOverhang`). 한 줄 유지 테스트 추가.
  2. 태블릿 `+1`이 점수 숫자 밑에 나옴 → 시안 T07 DOM대로 숫자 오른쪽 6px 옆·세로 가운데, 둘을 묶어 가운데 정렬
     (`ElevenNoirSpacing.scorePlusGap`). 넓으면 `FittedBox`로 축소.
  3. 다시하기 때 “타일 선택” 토스트가 너무 빠름 → T01 토스트를 9장 딜 뒤 `ElevenDrawMotion.pickToastAt`(2050ms,
     프로토타입 ① `kDt2`)에 재생. T02는 기존처럼 즉시.
  4. 첫 판에서 타일을 골라야 토스트가 뜸 → 태블릿이 처음 받은 상태는 연출을 끄는데, 아무도 뽑지 않은 첫 선공 뽑기는
     막 시작한 판으로 보고 딜·토스트를 재생(`tablet/src/board_state.dart`).
- 검증: `packages/game_eleven` `flutter test` 169 PASS·37 skip, `flutter analyze lib` exit 0.

### 2026-11-25 S8 남은 실기기 항목 결과 (하준 D12–D15 → Claude Code)

- D12 통과: 선공·후공 휴대폰 강제 종료 뒤 재실행 시 게임으로 복귀. 단, 재실행마다 “asd” 공지 창이 뜸.
  - 원인: TEST Firestore `platformAnnouncements/notice`가 `active: true`이고 4개 언어 제목·본문이 모두 “asd”인
    시험용 공지. ELEVEN과 무관하며 데이터는 건드리지 않았다(필요 없으면 하준이 비활성).
  - 관찰된 겹침(공용 플랫폼, 범위 밖·기록만): 휴대폰 로비는 재실행 시 자동 복귀(`restorePlayerRoom`)와 공지 창
    (`PlatformAnnouncementHost`)을 동시에 시작한다. 복귀가 먼저 끝나면 게임 화면 위에 공지가 덮여 아무 버튼이나 닫으면
    게임이 보인다(이번 관찰). 공지가 먼저 뜨면 `_openWaitingRoom`이 `ModalRoute.isCurrent` 검사에서 조용히 멈춰
    로비에 남을 수 있다(`lib/platform/home/phone/screens/phone_home.dart`). 후속 제안: 복귀 중이거나 로비가 맨 위가
    아닐 때 공지를 미루기. 하준 결정: 이번에는 기록만.
- D13 통과: 한 명이 나가 2인 게임이 성립하지 않으면 승자 없이 종료.
- D14 통과: 다시하기·HOME·그룹 퇴장.
- D15 통과: 회전·긴 이름·4개 언어(1차 실패는 휴대폰 앱 언어 설정 문제로 정리).
- S8 실기기 D01–D17 모두 통과. 남은 일: 룰북 본문 하준 확인, 레인 worktree·브랜치 정리, push(승인 필요).

### 2026-11-25 룰북 본문 확정 (하준)

- `ElevenScreenCopy.rulebookMarkdown` 4개 언어 본문을 수정 없이 확정. 서버 `functions/src/eleven/rules.ts`와 규칙이
  일치함을 확인(타일·흑백·판정 순서·선공 넘김·조기 종료·최종 동점 뽑기).
- 추가하지 않기로 한 것: 뽑는 순서(첫 뽑기 무작위, 최종 동점은 직전 선공 먼저), 조기 종료 경계(점수 차 = 남은 라운드면
  계속), “각각 60초”를 “차례마다 60초”로 바꾸기.
- 레인 A·B·C worktree 3개와 로컬 브랜치 3개 정리 완료(모두 병합·미커밋 변경 없음·원격 브랜치 없음).
- ELEVEN-01 남은 일: 없음(develop 병합·이슈 Close는 사용자 컨펌 후).

### 2026-11-25 develop 병합 전 저장소 정리 (하준 결정)

- 삭제: 미사용 `lib/shared/widgets/tile_face.dart`, 시안 원자료 `docs/design/eleven/motion-frames/`·`screens/*--base|--toastN.png`·
  `data/`(커밋 `11bec30a`), 레인 운영 문서 `docs/planning/eleven-lanes/`·`scripts/eleven_lanes.sh`·`docs/planning/ELEVEN_HANDOFF.md`.
- 레인 병렬 작업 방식·검수 결과·회고는 하준이 노션 'ELEVEN S5–S7 작업 방식' 아래에 정리했다. 이 문서 위쪽의
  `eleven-lanes/…`, `ELEVEN_HANDOFF.md` 언급은 당시 기록이며 파일은 git 기록에서 볼 수 있다.
- 이 파일들은 이미 브랜치 커밋 기록에 있으므로 저장소 용량까지 줄이려면 develop 병합을 스쿼시로 한다.

<a id="develop-merge-test-redeploy-20261126"></a>
### 2026-11-26 최신 develop 병합 · FULL · TEST 재배포 (하준 승인 → Claude Code)

- 병합: `origin/develop`(`0b8066da`)의 6커밋을 `feature/black-and-white-ui`에 병합(`1f5619d4`, push 안 함).
  충돌은 `functions/src/room/room-seating-policy.ts` 한 곳. develop의 러시안 룰렛 최대 6 → 8명과 ELEVEN 고정 2명을
  함께 유지했다. `MOSIGAME_SYSTEM_MAP.html`은 자동 병합.
- develop 쪽에서 들어온 공용 변경 중 ELEVEN과 맞닿는 것: 서버 `realtime-room-lifecycle.ts`, 앱 룰북 창(`rulebook_dialog`),
  `game_exit_route`, 공지 레이어, 자리 배치 편집기, `tablet_game_launcher`. S8 실기기 확인은 이 변경 이전 코드 기준이다.
- 병합 직후 관련 검사(모두 exit 0): functions build·lint, `node --test test/*.test.mjs` 684 PASS·1 skip; 루트
  `flutter analyze --no-pub` No issues; 패키지 경계 0건; dart format(validate 범위·game_eleven); game_eleven 169 PASS·37 skip;
  game_kit 179 PASS; 루트 관련 7개 파일 90 PASS.
- FULL(하준 승인): HEAD `1f5619d4`에서 `dart run :mosigame validate --full` → **PASS, exit 0**. 15단계 통과·실패 0·
  BLOCKED 0, functions-test 684 PASS·1 skip. 실행 전후 작업 트리 변화 없음.
- TEST 배포(하준 승인): 소스 `1f5619d4`, 프로젝트 `ban-pick-simulator`만,
  `npm --prefix functions run deploy:test -- --project=ban-pick-simulator` → **exit 0**("Deploy complete!").
  Functions export 108개 모두 업데이트 성공(생성·삭제 없음). 도중 Cloud Functions 분당 변경 요청 한도(HTTP 429)로
  28개 함수가 일시 실패했으나 CLI 재시도로 모두 성공했다. RTDB·Firestore·Storage rules는 병합으로 바뀌지 않아
  배포하지 않았다. 사후 확인: 무인증 POST 시 `game_eleven_start_game`·`submit_tile`·`timeout_turn` 모두 401
  “로그인이 필요합니다”(공개 호출 권한 유지). 운영 접근 없음.
- 남은 일: develop 코드 `MOSIGAME_BACKEND=test` 빌드로 실기기 재확인(시작·한 판·룰북·다시하기·종료 뒤 방 복귀·
  자리 배치 2인 고정, 러시안 룰렛 8명), push, Issue·`hajun` 브랜치 경유 develop PR(컨펌 후), 운영 배포 계획(별도 승인).

<a id="v2-s0-20261129"></a>
### 2026-11-29 새 UI(v2)·룰 변경 S0 공통 기반 (#248)

- 이슈 #248, 브랜치 `hajun_일레븐새UI_248`(최신 `origin/develop` 4724f51c를 병합한 `hajun`에서 생성. `hajun`은 로컬만
  앞당겼고 push하지 않음).
- 근거: 디자인 캔버스 Page 1(version 1795900824-f1fc), 노션 'ELEVEN 게임 룰 및 정책' 2026-11-29 변경(첫 선공 공용 뽑기
  0–9·11 11장, 11라운드 뒤 총점 동점 무승부, 최종 동점 뽑기 삭제). ELEVEN은 main(운영)에 아직 없어 state machine 변경의
  운영 소비자는 없다.
- S0: 계약 문서 2·3·4·5·7·9절 갱신(`finishReason: "draw"`, `private.played` 추가), v2 디자인 기준
  `docs/design/eleven/v2/`(보드 원본 55개·README), 공유 Dart(`elevenDrawTiles` 11장, `isDraw`, `played`/`playOrderOf`,
  `ElevenV2Colors`, `ElevenV2*Motion`), 레인 지시문 `docs/planning/eleven-lanes/`, `scripts/eleven_lanes.sh`(v2 경로).
- 미결정(범위 밖): 연결 끊김 '2인 정리안'(`IntTablet2P`)은 공통 `game_kit` 중단 창 변경이라 하준 결정 대기.
- 다음: 레인 A·B·C(Codex) → Claude 검수 → 병합·번역·시스템 맵 → FULL(승인) → TEST Functions 배포(승인) → 실기기.

<a id="v2-decision-20261129"></a>
### 2026-11-29 연결 끊김 2인 정리안 분리 결정 (#248)

- 하준 결정: 연결 끊김 '2인 정리안'(`IntTablet2P`)은 #248에서 제외하고 별도 이슈 #249로 분리한다. ELEVEN은 현재
  공용 `game_kit` 중단 창(`IntTabletNow`, develop 그대로)을 쓴다.
- 레인 상태(06:44 KST): A·C 진행 중(LOG·검수 요청 없음), B 변경 없음. REVIEW·병합은 각 레인 "검수 요청: 예" 이후.
- 하준 결정: `game_final_call/lib/tutorial/final_call_tutorial.dart` 패키지 경계 위반 1건은 #248에서 고치지 않고 별도
  이슈 #250(진성 담당 제안)으로 분리한다. #248 검증에서는 이 1건 외 새 위반 0건이면 통과로 본다.
- 남은 결정: 없음. 다음은 레인 검수 요청 대기.

<a id="v2-merge-20261129"></a>
### 2026-11-29 v2 레인 A·B·C 검수·병합 (#248)

- 검수: REVIEW-C 1회차 PASS, REVIEW-A 2회차 PASS(FIX 2건 반영), REVIEW-B 2회차 PASS(FIX 3건 반영).
- 병합: 세 레인 미커밋 변경을 `git apply`로 가져와 커밋 "기능개선: ELEVEN 새 UI 레인 A·B·C 병합". 레인 worktree는 그대로 둔다.
- 공유 파일 반영: `v2_copy.dart` 2개 → `game_copy.dart` `ElevenScreenCopy` 4개 언어(새 키 11개, 기존 키 재사용 5개),
  규칙 창 문구 4개 언어 갱신(11장 뽑기·무승부·점수 비표시), `timing.dart` v2 값(drawReveal 1830ms·roundResult 2100ms)과
  phase_clock 단일 출처, `ElevenDrawPurpose.finalTie` 삭제, 태블릿 전적 픽스처 선공 규칙 정합, 시스템 맵 ELEVEN 갱신(캡처 v2로 교체, 무승부 행 추가, 확인일 2026-11-29).
- 남은 것: 옛 v1 문구 키(`tieDraw`·G8·`finalTie(...)`)와 토스트 스케줄은 v1 문구 테스트와 함께 정리 필요(동작 영향 없음).
  `lib/preview/lobby_preview.dart` 9장 뽑기 표시는 참고 보드(Main-pfut) 범위라 미변경.
- 다음: FULL(승인) → TEST에서 진행 중 ELEVEN 방 정리 확인 → TEST Functions 배포(승인) → 실기기 → develop·TEST 반영(컨펌).

<a id="v2-cleanup-20261129"></a>
### 2026-11-29 v1 잔여 문구·토스트·로비 뽑기 카드 정리 (#248)

- 삭제: 화면 코드가 쓰지 않는 v1 문구 키 73개(`ElevenCopy` 12개, `ElevenScreenCopy` 61개 — 토스트·G8 최종 동점 뽑기·
  점수판·pill·전적 행 등), 토스트 시간표 `noir_toast_schedule.dart`·위젯 `noir_toast.dart`·골든 `tablet_toast.png`,
  미사용 v1 전적 위젯 `tablet/widgets/score_board.dart`, 미사용 v1 모션 클래스 13개(`ElevenToastHold`·`ElevenToastMotion`·
  `ElevenRoundFlowMotion`·`ElevenGameEndFlowMotion`·`ElevenDrawMotion` 등), `ElevenNoirSizes.toastRect`.
  `ElevenNoirText.toast`(종료 문구)·`ElevenGameEndMotion`·`ElevenPhoneEndMotion`(왕관)은 사용 중이라 유지.
- 테스트: v1 `screens.md` 대조 테스트 `screen_copy_test.dart` 삭제(v2 README "v1과 다르면 v2 우선", 지운 키 대부분이 대상).
  `copy_locale_test` 언어 전환 표본을 v2 키로 교체하고 키 수 하한 150 → 90. 토스트 단위·위젯 테스트 삭제.
- 로비: `ElevenDrawDeckArt` 뽑기 카드 9장(3×3) → 11장(6+5), 접근성 문구 4개 언어. 앱 구성품 판
  (`game_detail_parts.dart`) 수량 "1–9 9장" → "0–9·11 11장" 4개 언어. 구성품 판 1100×700 캡처로 넘침 없음 확인.
- 이어서 v1 토큰 정리: `noir_tokens.dart`·`noir_text.dart`에서 어디서도 쓰지 않는 v1 값 53개 삭제(`ElevenNoirSpacing` 30개 —
  상단 바·요약 행·전적 카드·메뉴·시간 바 등, `ElevenNoirRadius` 8개, `ElevenNoirText` 11개 — 전적·최종·안내 글자,
  `ElevenNoirColors.disabledCream`·`deepRed`, `ElevenNoirShadow.card`, `ElevenNoirIconSpec.phoneButtonSize`).
  `ElevenV2Colors.resultSlot`·`resultOutline`은 v2 기준값이라 미사용이어도 유지. 테스트의 `deepRed`·동점 글자 단언을 빼고
  골든 `tablet_parts.png`를 동점 글자 없이 다시 만들었다(왕관·조각·전적 칸 그대로).
- 검증: `packages/game_eleven` `flutter test --no-pub` PASS 126 · skip 29, analyze No issues, format 0 changed,
  루트 `game_preview_localization_test`·`eleven_integration_test` PASS 27, 경계 검사 #250 1건만.

<a id="v2-full-deploy-20261129"></a>
### 2026-11-29 FULL 검증·TEST Functions 배포 (#248)

- 하준 승인 후 HEAD `63b3e72c`(origin `hajun_일레븐새UI_248`과 같음)에서 `dart run :mosigame validate --full` 1회:
  PASS — 15 passed, 0 failed, 0 blocked, 0 invalid, exit 0. Functions 테스트 688(pass 687, skip 1). 실행 전후 working tree 동일(변경 0).
- 배포 전 TEST RTDB(`ban-pick-simulator`) `/rooms` 읽기 전용 조회: 방 58개 중 ELEVEN 방 0개 → 옛 9장 뽑기·최종 동점 뽑기 진행 중 방 없음, 정리 불필요.
- `npm --prefix functions run deploy:test -- --project=ban-pick-simulator`: exit 0, "Deploy complete!". 108개 함수 모두
  "Successful update operation"(ELEVEN 7개 포함). 일부 함수가 분당 변경 요청 한도(HTTP 429)로 재시도된 뒤 성공했다.
- 다음: 새 앱 빌드(`--dart-define=MOSIGAME_BACKEND=test`)로 실기기 확인 → develop·TEST 반영(컨펌).

<a id="v2-design-diff-20261129"></a>
### 2026-11-29 디자인 아티팩트 대조 수정 (#248)

- 기준: 디자인 캔버스 최신판(1795901056-d14c). 로컬 `docs/design/eleven/v2/boards`와 같음을 확인했다.
  보드를 headless Chrome으로 렌더링한 뒤 앱 검수 캡처와 화면마다 나란히 비교했다.
- 휴대폰 선택 카드: 흑 타일의 크림 테두리와 바깥 먹선이 타일 밖 겹층으로 그려져, 선택해 들고 기울이면 원래 자리에
  남아 카드가 두 겹으로 보였다. 테두리를 타일 자체(`ElevenNoirTile.creamEdge`)로 옮겼다. 손패 간격은 10 → 16(`.tile` gap).
- 태블릿 본게임 판(T04–T09): 칸 크기와 위치를 v2 값으로 맞췄다.
  - 큰 칸 156×208 → 168×224, 작은 칸 78×104 → 84×112, 사이 12 → 10, 시작 x 69 → 35, 위아래 위치 96.5·152.5·513.5·569.5.
  - 링 타이머가 큰 칸 둘레 8px 밖에 오도록 위치를 맞췄다.
  - 빈 칸은 점선과 반대색 45% 숫자, 큰 칸 숫자 78이다.
  - 전적 칸에서 승패 외곽선과 흐림을 뺐다(`.cl .ht.win{outline:none}`). LOSE·DRAW 글자색은 반쪽 배경의 반대색이다.
  - 가운데 선은 `#b9ae9c`다.
  - 남은 타일 표시는 A 오른쪽 아래, B 왼쪽 위(180°)로 옮겼다. 글자 26/900에 투명도 .6, 칩 30×40, 숫자 50이다.
  - 메뉴 버튼은 60×60, 반경 16, 그림자 5다.
- 뽑기 화면(T01–T03-D):
  - 덱 카드를 94×126 크림 테두리 카드로 바꿨다.
  - 자리 칸은 150×201이고 상태별로 다르다: 대기 회색 점선 ?, 차례 빨강 4px ?, 뽑음 뒷면, 공개 앞면, 이긴 쪽 6px 외곽선.
  - 선공 안내에서 공개된 두 카드를 딤 위에 남겼다. '선공' 글자는 가운데에 150px로, 외곽선 10과 그림자 8을 넣었다.
- 뽑기 → 본게임(DrawToGameV2):
  - 카드가 자기 칸 가운데(y 417)로 날아가며 scale(.9,.3)이 되고, scaleY .05로 납작해지며 사라진다.
  - 크림 바탕은 0.96초 동안 사라진다.
  - 칸은 가운데 선에서 scaleY .1과 투명에서 시작해, 40ms씩 차례로 1.44초 동안 열린다.
  - 열림이 끝나고 0.24초 뒤 남은 타일과 링이 0.72초 동안 나타난다.
- 라운드 결과와 게임 끝(T07–T11):
  - WIN/LOSE/DRAW 글자에 외곽선 10과 아래 그림자 8을 넣었다. 결과 카드는 168×224다.
  - 게임 끝 두 번째 장면은 '게임 종료'('게임 조기 종료' 112px) 크림 큰 글자다. 결과 문구를 두 번 반복하던 것을 바꿨다.
    시간: 결과 문구 1.5초 → 0.6초 쉼 → 딤 → 문구 → 1.5초 유지 → T13.
- 최종 화면(T13):
  - 줄무늬 바탕에 가운데 점선이다.
  - 승리·패배·무승부는 pill 72px다(이긴 쪽 빨강).
  - 최종 점수 라벨은 20/700 자간 2, 점수는 84와 쌍점 64다.
  - 다시하기·HOME 버튼에 아이콘을 넣었다(HOME은 잉크 바탕에 크림 테두리).
- 휴대폰 무승부(P10): 색종이 10조각, 점수 60/44, 무승부 pill 28px 자간 4, 장식 카드 투명도 .9와 크림 테두리.
- 검증(모두 exit 0):
  - `packages/game_eleven`: analyze No issues, `flutter test --no-pub` PASS 126·skip 29. 골든 `phone_hand.png`를 다시 만들었다.
  - 루트 `eleven_integration_test`·`game_preview_localization_test` PASS 27.
  - TEST 백엔드 시뮬레이터: 선택 카드와 R1 판을 확인했다. 전환 연출은 테스트 프레임(0·1.44·2.64·4.56·6.24초)으로 확인했다.
  - FULL은 실행하지 않았다.
- 고치지 않은 차이(하준 확인 필요):
  - 휴대폰 상태 문구와 버튼 문구가 보드와 다르다. P03 보드 "상대가 고르는 중"·"대기 중" ↔ 앱 "상대 차례예요 · 기다려 주세요"·"선공 제출 후 제출 가능". P04·P06·G3–G7도 일부 다르다.
  - 레인 병합 때 정한 v2 문구를 그대로 두었다.

<a id="v2-device-fix-20261129"></a>
### 2026-11-29 실기기 피드백 반영: 자리 화면·선 표시·라운드 결과 연출 (#248)

- 근거: 하준 시뮬레이터 녹화 2개(라운드 승패·동점), 디자인 캔버스 1795901056-d14c(`SeatTableC1-tae6`, `T07ND-2wll`,
  `T08ND-z02t` — 저장소 사본과 해시 같음).
- 자리 배치 화면(줌 전환 때 '로딩'처럼 보이는 원탁): 흑·백 사선 원탁과 물음표 카드를 보드 '테이블 C1 펠트 각인'으로 교체.
  펠트 원판(가운데 밝은 방사형), 금색 고리 3개(r 172.5·147.5·96 점선), 리벳 11개, 각인 `11`·`ELEVEN`, 등장 0.94→1(0.6초).
  자리 카드는 그대로 두고 보드 `seatPop`(0.55→1.06→1, 흑 0.35초·백 0.55초 뒤)만 더했다. 색은 `ElevenFeltColors` 토큰.
- 선 표시: 현재 라운드 큰 칸에는 `선` 배지를 그리지 않는다(빈 칸·타일이 놓인 칸·결과 딤 위 칸 모두, 하준 요청). 전적 칸은 그대로.
- 라운드 결과(T07-N-D·T08-N-D):
  - 딤이 결과 진입 0.6초 뒤 시작한다(`fxK` 0–20% 대기). 방금 낸 칸이 먼저 보이고, 2.1초 phase 시계와 맞다.
  - 두 제출 칸은 각자 큰 칸 자리(위 96.5·아래 513.5, 168×224) 그대로 딤 위에 남는다. 이전에는 옛 v1 좌표(189·437, 156×208)로
    가운데에 겹쳤다. 위 칸은 180° 회전, 이긴 칸은 결과 외곽선. 보드의 선공 칸 `.sun`은 하준 요청으로 그리지 않는다.
  - 문구를 칸 위에 그린다(`.bn` z 7 > `.lift` z 6). 문구는 보드 원문 승리·패배·동점(ko), WIN·LOSE·DRAW(en),
    胜利·失败·平局 / 勝利·失敗·平局(zh). 전적 칸 아래 작은 WIN·LOSE·DRAW는 보드대로 영문 유지.
- 검증(모두 exit 0): `packages/game_eleven` analyze No issues, `flutter test --no-pub` PASS 128·skip 30(새 위젯 테스트 2개:
  결과 칸 위치·문구 순서·외곽선, 현재 라운드 큰 칸 선 배지 없음), 루트 ELEVEN 관련 27 PASS, format 0 changed, 경계 검사 기존 #250 1건만.
  검수 캡처 `review_out/v2-lane-b/SeatTableC1.png`, `T07-N-D-*`, `T08-N-D-*`(0·600·800·940·1500·2100ms). FULL 미실행, 시뮬레이터 미확인.
- (이어서) 휴대폰 플레이어 칩의 원형 표식에 좌석 글자(A/B) 대신 방에서 고른 캐릭터 얼굴(`MosiFace`, `public.players[uid].characterId`)을
  그린다. 같은 표식을 쓰는 P08·P09 승자 아바타도 캐릭터로 바뀐다. 캐릭터 값이 없으면 좌석 글자로 돌아간다(하준 요청).
  새 위젯 테스트 1개(캐릭터 표시·글자 대체). `packages/game_eleven` 테스트 PASS 129·skip 30, analyze No issues, format 0 changed.

<a id="v2-result-gather-20261129"></a>
### 2026-11-29 라운드 결과 연출 '카드 모으기'로 교체 (#248)

- 근거: 디자인 캔버스 version 1795943979-d476 보드 T07ND-2wll·T08ND-z02t(4.0초), T10ND-344k·T11ND-98o7(5.6초)의
  keyframes k1–k5. 보드 사본 4개를 최신판으로 교체했다. 하준 승인(작업 브랜치 `hajun_일레븐새UI_248` 유지 — develop·jinsung에는
  #248 v2가 없음, 이슈 #248 범위, 마지막 라운드 이어 재생, 다음 라운드 요청 2.95초).
- 구현: `ElevenV2ResultTimeline`(lib/shared/noir/noir_motion.dart)이 결과 진입 뒤 ms에서 딤·카드 투명도·모임 정도·문구·종료 문구
  값을 계산한다(keyframes linear 그대로). 태블릿 상태는 여러 타이머 대신 `AnimationController` 한 개(4.0/5.6초)를 돌리고,
  `ElevenTabletBoardView`는 `resultClock`·`resultTimeline`만 받아 그린다(옛 `resultEmphasized`·`resultWordVisible`·
  `resultOverlayOpacity`·`resultCycle`·`resultWordScale` 삭제).
  - 카드: 큰 칸 자리에서 딤 위로 → A 중심 x 330, B 864(180°)로 이동 → 복귀 → 2.95초에 사라짐. 선 배지·이긴 칸 빨강 외곽선 없음
    (보드 `.lift.win` 외곽선이 딤 시작 때 타이머 링처럼 보여 하준 요청으로 뺌, 녹화 6.47.35 PM 4.3–4.4초 프레임).
  - 문구: 승리·패배·동점 132px 자간 14, A 중심 (790, 625), B (404, 208) 180°. 길면 한 줄로 줄인다.
  - 게임 끝: 딤 0.4 → 0.86, '게임 조기 종료'/'게임 종료' 112px 자간 10, 중심 (597, 625)·(597, 208) 180°. T13은 4.8초.
  - 마지막 라운드: `roundResult`에서 4.0초 연출을 본 태블릿은 `finished`에서 2.7초부터 종료 문구만 이어서 튼다(`endTail`).
    재접속 등으로 그 결과를 못 봤으면 5.6초 전체. 동작 줄이기·재접속 직후는 연출 없이 최종 상태.
- 시간: `ElevenTiming.roundResult` 2.1 → 2.95초(태블릿이 `complete_phase`를 보내는 클라이언트 시간). 다음 라운드 칸 이동·크림·링
  시점은 같은 간격으로 0.85초 늦췄다. 서버 규칙·상태 머신·저장 데이터·휴대폰 화면은 바꾸지 않았다.
- 문서: v2 README 모션 04·05, 시스템 맵 ELEVEN 결과 시간·라운드 결과 단계.
- 검증(하준 맥 터미널, 모두 exit 0): `packages/game_eleven` `flutter test --no-pub` 139 PASS·30 skip(첫 실행은 2.9초 딤 0.4가
  부동소수로 0.39999…가 되어 1건 FAIL → 시점이 키프레임과 같으면 표 값을 그대로 돌려주도록 고친 뒤 PASS), `flutter analyze --no-pub
  packages/game_eleven` No issues, 루트 `eleven_integration_test`·`game_preview_localization_test` 27 PASS, 검수 캡처 4 PASS.
  캡처 대조(Claude): T07 0.8s 카드 제자리 들림 → 1.0s 중간 → 1.2s x 330·864 → 1.33/1.4s 승리·패배 옆자리 → 2.7s 복귀 중 → 2.9s 언딤,
  T10 2.9–3.1s 딤 0.4 → 3.43s '게임 조기 종료' 한 줄, T11 '게임 종료', 4.8s 딤 해제. T10 픽스처는 마지막 라운드가 동점이라 문구가 동점이다
  (픽스처 값, 코드 문제 아님). 시뮬레이터 확인과 FULL은 미실행.
- (이어서) 휴대폰 후공 미리 선택 전(P03) 오른쪽 패널의 "미리 골라 둘 수 있어요"와 그 아래 "—"를 지웠다(빈 타일 칸만 남김, 하준 요청).
  선공 P02의 "타일을 골라 주세요 —"는 그대로. 쓰지 않게 된 문구 키 `preselectPrompt`(4개 언어) 삭제, 위젯 테스트 1개 추가.
  `dart analyze`·format 통과, flutter test는 하준 실행 예정.

<a id="v17-leave-20261129"></a>
### 2026-11-29 V17 퇴장 실패 조사·강퇴 수정 (#248)

- 하준 실기기(시뮬레이터) V17 실패: 휴대폰 '나가기' 뒤 태블릿 설정 '강퇴'까지 둘 다 실패, 결국 태블릿 '게임 종료'로 끝냄.
- TEST RTDB(`ban-pick-simulator`) 방 C4U9Q `sessionOperations` 읽기 전용 확인: 그 판 동안 `leave` 기록이 없고, 다음 기록이
  태블릿 `game_eleven_end_game`(manual, 1795946426902)이다. 휴대폰 퇴장 요청이 서버에 반영되지 않았다. `firebase functions:log`에는
  배포 감사 로그만 있고 호출 오류 기록은 없다.
- 강퇴 원인(확정): 태블릿 강퇴 `removeRealtimeRoomPlayer`는 `supportsRecoveryExclusion(selectedGame)`이 참인 게임만 진행 중 제외를 허용하는데,
  `RECOVERY_EXCLUSION_GAMES`에 `eleven`이 빠져 "이 게임의 참가자 제외 처리를 확인할 수 없습니다"로 거절됐다. 어댑터
  `excludeRecoveryPlayer`에는 eleven 분기가 이미 있다. 목록에 `eleven`을 더했다(다른 8개 게임과 같은 방식). 2인 게임이라 제외하면
  `insufficientPlayers`·승자 없음으로 끝나고, 태블릿·휴대폰은 기존 승부 없는 종료 처리로 1초 뒤 방으로 돌아간다.
- 휴대폰 '나가기': 서버 `game_eleven_leave_game`(공통 `leaveSessionRequest`)은 에뮬레이터 시나리오에서 `insufficientPlayers`로 끝나는 것을
  이미 확인한다. 앱 경로(`_leaveRoom` → `RoomProvider.leaveGame` → `_callLeave`)도 다른 게임과 같다. 아래 화면 재현으로 확인창 레이아웃 예외를 원인으로 확인했다.
- 검증: functions `npm run build`·`npm run lint` exit 0, `node --test test/*.test.mjs` 700 tests, pass 699, skip 1, fail 0(새 테스트:
  eleven 강퇴 지원·미리보기가 인원 부족 종료). 이 시점에는 TEST 배포 전이었다.
- 추가 재현: 가로 휴대폰 퇴장 확인창 `SharedPhoneExitModal` 위젯 테스트에서 화면 암전 후
  `IntrinsicHeight`와 내부 `MosiBalancedText`의 `LayoutBuilder`가 충돌해
  `LayoutBuilder does not support returning intrinsic dimensions` 예외가 났다. 확인창을 누를 수 없어
  `onExitRoom`/서버 leave 호출이 없었던 화면과 맞는다. 창에 화면 크기 기준 높이를 주고 내용을
  스크롤 가능하게 바꿨다(`packages/game_kit/lib/phone/widgets/exit_modal.dart`).
  `flutter test --no-pub test/phone/exit_modal_test.dart --reporter compact`는 수정 전 FAIL(exit 1),
  수정 후 PASS(exit 0). 같은 공통 퇴장창을 쓰는 가로 게임에도 적용된다.
- 후속 검증: `packages/game_kit` 전체 `flutter test --no-pub --reporter compact` 189 PASS,
  `flutter analyze --no-pub` 문제 0건, `dart run :mosigame test session` 5단계 PASS
  (Flutter 266, Functions 234, 작업 트리 변경 없음), `functions`의
  `node --test test/eleven-game.test.mjs` 15 PASS. 모든 명령 exit 0. `validate --full`은 승인 전 미실행.
- 사용자 요청으로 TEST `ban-pick-simulator`에 `mosigame-test` codebase의
  `removeRealtimeRoomPlayer`, `game_eleven_leave_game` 두 함수만 선택 배포했다.
  `firebase deploy --config firebase.test.json --only functions:mosigame-test:<name>
  --project ban-pick-simulator --non-interactive`를 함수별 실행해 모두 exit 0;
  predeploy eslint·tsc PASS. `firebase functions:list --project ban-pick-simulator --json`
  사후 조회에서 두 함수 모두 `asia-northeast3`·Node.js 22·2세대·`ACTIVE`, 동일 소스
  hash `8a10979934f24277d3da8b56d361e6cba07a1a00` 확인. 소스 HEAD는
  `ba73eb77`과 위 미커밋 변경이다. 최초 `--only functions:removeRealtimeRoomPlayer`
  시도는 codebase 생략으로 매칭 함수가 없어 exit 1(업로드 전 중단); codebase를 명시해 재실행했다.
  앱 퇴장 확인창 수정은 Functions 배포에 포함되지 않아 TEST 앱 재빌드가 필요하다.

<a id="v3-ui-20261231"></a>
### 2026-12-31 v3 화면 교체 · 캐릭터 · 손패 정렬 (#392, 담당 하준, Claude Code)

- 기준: `docs/design/eleven/v3/README.md`. 게임 규칙·Functions·Firebase 데이터 구조는 바꾸지 않았다.
- 태블릿은 원목 책상과 캐릭터 연출, 휴대폰은 수사 보드 방·손패 정렬로 바꿨다.
- 제출은 처음에 밀어서 내는 손잡이였지만, 같은 날 바뀐 시안에 맞춰 눌러서 내는 빨간 `제출하기` 버튼으로 바꿨다.
- 카드를 낼 때와 승패를 확인할 때 캐릭터가 등을 보이게 했다. 로비 시안의 원본 3D 모델로 24종의 뒤로 도는 그림
  (`character_turn/`, 합계 약 0.5MB)을 만들었다. 이 변경은 시뮬레이터·실제 기기에서 아직 확인하지 않았다.
- 로컬 에뮬레이터와 시뮬레이터 3대(iPad 1, iPhone 2)로 뽑기부터 조기 종료·무승부·다시하기·시간 초과·휴대폰 재접속까지 확인했다.
- 독립 비교 검사에서 나온 시안과의 차이를 고쳤다. 공용 `MosiSurfaceButton`에 `shadowStraightDown` 옵션(기본 false)을 더해
  일레븐만 그림자를 아래로 떨어뜨린다.
- 옛 v2 결과 연출 시계(`ElevenV2ResultTimeline` 등)와 쓰지 않는 값·문구를 지웠고, 그 시계만 검사하던 테스트도 함께 지웠다.
- 남은 일: 실제 기기 확인, 첫 판 튜토리얼·규칙 요약판·설정 창은 옛 느와르 디자인 그대로다.
- 태블릿 앱을 게임 중 다시 켜면 시작 로고가 걷히지 않던 문제(공용 로비 `tablet_home.dart`)는 `f3b1d4bb`에서 고쳤다.
- 실기기 확인에서 나온 7가지 중 5가지를 고쳤다: 두 기기의 남은 시간 숫자, 차례 물결 방향(왼쪽→오른쪽),
  캐릭터가 휴대폰에 온 뒤에만 제출(앱에서만 막고 서버는 그대로), 늘어놓은 타일의 점·테두리,
  후공이 카드 옆에 있다가 바로 부딪치기. 고친 뒤의 실제 기기 확인은 남아 있다.
- 정렬 버튼을 시안 7번(누르면 옆으로 세 가지가 펼쳐지는 버튼)으로 바꿨다. 공용 `MosiSurfaceButton`에 눌린 모양으로
  머무는 `held` 옵션(기본 false)을 더했다. 실제 기기 확인은 남아 있다.
- 휴대폰 상태 안내 글자를 시안 "상태 안내 글자" 1번(IBM Plex Sans KR 600, 문구 그대로)으로 바꿨다. 옛 글자(900)는
  앱에 없는 글꼴이라 기기 글꼴로 바뀌면서 "를"의 ㄹ이 뭉쳤고, iPhone 18 Pro 시뮬레이터에서 전후를 비교해 확인했다.
  상단 안내 문구는 17에서 시안과 같은 22로 키웠다. 이때 드러난 긴 문구 끝 잘림(테마 자간이 폭 계산에서 빠짐)도 고치고,
  그려진 폭으로 확인하는 검사를 `top_bar_fit_test.dart`에 더했다. 실제 기기 확인은 남아 있다.

<a id="intro-20270101"></a>
### 2027-01-01 시작 인트로 "손전등 수색" (#392, 담당 하준, Claude Code)

- 기준: 시안 A0와 `docs/design/eleven/v3/README.md`의 시작 인트로 절. 서버·Functions·Firebase 데이터는 바꾸지 않았다.
- 태블릿·휴대폰에 4.4초 인트로를 넣고, 카드 깔기는 가운데 더미에서 펼쳐지게 바꿨다.
- 시작한 지 15초가 지난 판에 다시 들어올 때 나던 시작 소리도 함께 막았다.
- 검증: `packages/game_eleven` `flutter test --no-pub` 351 PASS(101 skip), 루트 `flutter test --no-pub test` 962 PASS,
  양쪽 `flutter analyze --no-pub` 문제 0건, `python3 tool/check_package_boundaries.py --max 0` 위반 없음.
  Preview를 iPhone 18 Pro·iPad Pro 11 시뮬레이터에서 재생해 확인했다.
- 태블릿 Preview가 시계를 켜지 않아 모든 장면이 멈춰 있던 결함을 함께 고치고 `test/ui_preview_smoke_test.dart`에 검사를 더했다.
- `dart run :mosigame validate --full` PASS 13/13(exit 0). 같은 작업 폴더에 다른 작업의 라이어스포커 미커밋 변경이 있는 상태에서 돌렸다.
- 남은 일: 실제 기기 두 대의 시작 차이 확인, 시작 소리와 3.5초 불 켜짐이 어울리는지 확인.

<a id="sound-20270102"></a>
### 2027-01-02 확정한 배경음악과 효과음 적용 (#392, 담당 하준, Claude Code)

- 사용자가 소리보드에서 정한 SHADY와 효과음을 태블릿의 모든 장면에 넣었다. 장면별 표는 `docs/design/eleven/v3/README.md`의
  소리 절, 출처는 `packages/game_eleven/lib/game_sounds.dart`에 있다. 서버·Functions·Firebase 데이터는 바꾸지 않았다.
- 소리마다 재생 사본을 하나만 준비한다(`solo`). 기기가 한 번에 준비할 수 있는 수를 넘지 않게 하려는 것이다.
- 공용 `CountdownTickCue`에 소리를 고르는 `asset` 옵션을 더했다. 기본값은 예전 소리라 다른 게임은 그대로다.
- 남은 일: Freesound 원본으로 교체, 시작 인트로 소리를 새 분위기에 맞출지 결정, 실제 태블릿에서 크기 확인, 스토어 빌드.
