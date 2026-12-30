# 이용 현황 연결 설정 (#349)

2026-12-18 기준. `jinsung`의 앱 이벤트와 관리자 전용 `getOperationsUsage`는 TEST 및 운영에서 별도 Analytics 속성을 사용하도록 구현했고, 운영 콘솔은 두 환경의 callable을 실제로 호출합니다. `ban-pick-simulator`의 `mosigame-test:getOperationsUsage`와 `project0000-ec01e`의 `getOperationsUsage`를 각각 선택 배포했습니다. TEST GA4 속성 ID는 557234502로 확인했고, TEST 전용 조회 계정을 생성했으며 Data API와 Admin API를 활성화했습니다. GA 속성 Viewer 권한, 14개월 보관 설정과 실기기 전송은 아직 확인되지 않았습니다.

## 세는 게임과 동의 설정 (2026-12-25, 함수 TEST 배포, 운영 배포 전)

- 등록한 게임 6개(파이널콜, 라이어스포커, 러시안룰렛, 일레븐, 윷놀이, 전략 윷놀이)를 모두 셉니다. 그전에는 앞의 세 게임만 셌고 나머지는 앱과 서버 양쪽에서 버려졌으므로 과거 값은 채울 수 없습니다.
- 게임을 추가하면 앱 `UsageTelemetry.games`, 서버 `functions/src/operations/usage.ts`, 운영페이지 `public/operations/usage.js`, 미리보기 `preview-fixtures.js`를 함께 고칩니다. `functions/test/usage-game-parity.test.mjs`가 앱 등록 게임과 네 목록을 비교합니다.
- 실제 운영페이지(`Mosigame_Management`)는 게임 이름을 Firestore `games`에서 읽고, 목록에 없을 때만 `site/js/usage.js`의 `gameNames`를 씁니다.
- 끝까지 한 판으로 보는 종료 사유는 `winner`와 `draw`입니다. 마피아·홀덤은 2026-12-26에 서비스에서 빼면서 집계에서도 뺐습니다. 윷놀이는 `finishedAt`이 없어 `updatedAt`으로 플레이 시간을 잽니다.
- 튜토리얼은 `progressId`가 아니라 `gameId`로 보냅니다.
- 윷놀이·전략 윷놀이 휴대폰에는 규칙 버튼이 없어 휴대폰 룰북 열람 값이 나오지 않습니다.
- 동의는 휴대폰의 내 정보와 태블릿 로비 위쪽의 방패 버튼(개인정보 설정)에서 켜고 끕니다. 게임 시작·종료는 태블릿만 세므로 **태블릿에서 동의한 판만** 통계에 들어갑니다. 전체 판 수가 아닙니다.

## 서버가 센 전체 판 수 (2026-12-25, 규칙·함수 TEST 배포, 운영 배포 전)

- 이용 현황 맨 위의 '전체 게임 수 · 서버 집계'는 Firestore `gameStatsDaily`를 직접 읽습니다. 동의와
  상관없이 모든 판을 세므로 전체 규모는 이 표로 보고, 아래 Analytics는 동의한 태블릿의 행동을 볼 때 씁니다.
- 기간은 Analytics와 같은 완료된 한국 날짜이고, '오늘 시작'만 지금까지의 값입니다. '동의한 판 비율'은
  Analytics 시작 ÷ 서버 시작입니다.
- `recordGameUsage`를 배포한 뒤 시작한 판부터 쌓이며 과거 판은 채우지 않습니다. Analytics 조회가
  실패해도 서버 집계는 보입니다.
- 읽으려면 Firestore 규칙 배포와 계정의 `operationsAdmin` 권한이 필요합니다.
- 게임 함수가 판을 시작·종료할 때 `gameUsage`를 쓰므로, 운영에서는 규칙과 **게임 함수 전체**를 함께
  배포해야 셉니다. `recordGameUsage` 하나만 올리면 아무것도 쌓이지 않습니다.

## 운영페이지 원본과 TEST 배포 (2026-12-25)

- 실제 운영페이지의 원본은 `WarmhanDongne/Mosigame_Management`의 `main`입니다. 이 저장소의
  `public/operations/`는 예전 디자인의 복사본이라 고치거나 올리지 않습니다.
- TEST 운영페이지 `https://mosigame-operations-test.web.app/operations/`에는 새 디자인
  (`d53fa9f`)에 '모든 판 · 서버가 센 값'을 더한 화면을 올렸습니다. 실제 운영페이지에는 아직 없습니다.
- 올리는 방법: 임시 폴더에 이 저장소 `public/`을 풀고 `operations/`만 `Mosigame_Management/site/`로
  바꾼 뒤 `firebase.test.json`의 `hosting` 설정으로 배포합니다. `sound-lab/`, `*-preview.html`,
  `js/preview*.js`는 뺍니다. 2026-12-25 이전으로 되돌릴 버전은 `48bf7c43f90f5032`입니다.
- 2026-12-28 15:39 KST에 시즌 테마 설날·벚꽃 봄·추석과 새 로비 그림을 더해 다시 올렸습니다(버전
  `d45f8257d42e3837`). 바탕은 그때 TEST에 있던 화면이라 서버 집계도 그대로 있습니다. 원본은
  `Mosigame_Management`의 `jinsung_season_themes` 브랜치이며 실제 운영페이지에는 아직 없습니다.
- 운영페이지는 켜지 않은 새 테마를 보내지 않습니다. 그래서 새 테마를 모르는 본 서버에도 기존 세 테마를
  저장할 수 있습니다. 본 서버에서 새 테마를 켜려면 `updateSeasonalThemes`를 먼저 배포해야 합니다.

## 연결 점검 결과 (2026-12-25)

| 항목 | TEST | 운영 |
| --- | --- | --- |
| 운영페이지 함수 5개 (주소·로그인 검사) | 정상 | 정상 |
| 운영페이지 로그인 허용 주소 | 정상 | 정상 (`warmhandongne.github.io`) |
| Analytics 통계 | 정상 (2026-12-25 로그인 조회 200) | 정상 (측정기준 등록 뒤 2026-12-25 로그인 조회 200) |
| 서버가 센 판 수 | 규칙·함수 배포, 실기기 확인 필요 | 다음 서버 배포 필요 |

- 점검 전 14일의 `getOperationsUsage` 호출은 두 서버 모두 한 번도 성공하지 못했습니다. 운영은 Analytics가
  `customEvent:telemetry_version is not a valid dimension`으로 거절했습니다. 측정항목 2개는
  2026-12-19에 등록돼 있었지만 측정기준 6개가 없었습니다.
- 2026-12-25 운영 속성 `546462825`에 `telemetry_version`, `game_id`, `action`, `source`, `reason`,
  `device_role`을 이벤트 범위로 등록했습니다. 속성 시간대는 `(GMT+09:00) 대한민국 시간`입니다. 등록 전
  기록은 채워지지 않으며, 새 값이 보고서에 나오기까지 하루 정도 걸릴 수 있습니다. 등록 뒤 운영 함수
  조회가 처음으로 성공했습니다(함수는 새로 배포하지 않음).
- TEST는 Analytics가 한국 시각을 `Asia/Seoul`이 아닌 다른 이름으로 돌려줘 거절됐습니다. TEST 속성의
  국가가 `영국`, 시간대가 `(GMT+09:00) GMT+09:00`이기 때문입니다. 이름 대신 실제 시차가 9시간인지
  보도록 고쳐(`isKoreanTime`) 2026-12-25 TEST에 배포했고, 로그인한 통계 화면에 숫자가 나왔습니다.
  시차가 다르면 오류에 Analytics가 준 값을 함께 보여줍니다. 운영 속성은 `대한민국 시간`이라 이 문제가 없습니다.
- 등록이 빠지면 운영페이지에 빠진 이름이 바로 보이게 했습니다(`upstreamMessage`, TEST 배포).

## 각 환경에 필요한 값

| Firebase 프로젝트 | 함수 환경 변수 | 값 |
| --- | --- | --- |
| `ban-pick-simulator` | `ANALYTICS_PROPERTY_ID` | TEST GA4 숫자 속성 ID |
| `project0000-ec01e` | `ANALYTICS_PROPERTY_ID` | 운영 GA4 숫자 속성 ID |
| 각 프로젝트 | `ANALYTICS_READER_SERVICE_ACCOUNT` | 해당 프로젝트 소속 전용 서비스 계정 이메일 |

TEST와 운영 속성은 서로 달라야 합니다. 함수는 호출자의 Firebase `operationsAdmin` claim과 프로젝트 허용 목록을 확인하고 해당 프로젝트의 환경 변수만 읽습니다. 브라우저는 속성 ID나 서비스 계정 토큰을 받지 않습니다. 서비스 계정에 해당 GA4 속성의 **Viewer** 권한을 부여하고 프로젝트에 Analytics Data API와 IAM Credentials API를 켭니다. 함수 실행 계정에는 전용 서비스 계정의 `iam.serviceAccounts.getAccessToken` 권한만 부여합니다. 전용 서비스 계정은 Analytics 읽기 범위로만 토큰을 발급받습니다. 설정되지 않으면 운영페이지에 준비 상태가 표시됩니다.

## Analytics 속성

속성 시간대를 `Asia/Seoul`(화면 표시 `대한민국 시간`)로 맞춥니다. **Data retention**의 event data 보관을 **14 months**로 설정합니다. 사용자 활동에 따라 보관 기간을 다시 시작하는 옵션은 끄는 편이 14개월 삭제 안내와 맞습니다. 이 설정은 속성별로 확인해야 합니다. GA의 표준 집계 보고서까지 모든 수치가 14개월 후 삭제된다는 보장은 아니므로 앱의 안내 문구를 실제 속성 정책과 함께 검토해야 합니다.

다음 event-scoped custom dimensions를 각각 등록합니다. 이벤트 수집 후 설정이 반영되므로 과거 데이터 복원은 기대하지 않습니다.

- `telemetry_version`
- `game_id`
- `action`
- `source`
- `reason`
- `device_role`

다음 event-scoped custom metrics를 등록합니다.

- `duration_seconds`
- `player_count`

앱은 현재 로그인한 계정에 저장된 유효한 동의가 있을 때만 `v1` 이벤트를 보냅니다. 동의 상태는 계정별로 기기에 저장하고 로그아웃하면 수집을 중단합니다. 이전의 기기 공통 동의 값은 새 계정으로 자동 이관하지 않습니다. 원문 오류·닉네임·UID·방 코드·게임 콘텐츠는 보내지 않습니다. 게임 시작·종료는 서버 공개 상태를 확인한 진행 태블릿에서 한 번만 기록합니다. 앱 종료·네트워크 유실로 전송되지 않은 이벤트는 복원되지 않습니다. 같은 게임을 여러 기기가 보거나 재연결하는 경우 태블릿의 로컬 중복 방지 키가 사용됩니다. GA 개인정보 임계값, 샘플링, 처리 지연 때문에 값은 서버 로그와 다를 수 있습니다.

## 검증과 적용 순서

1. TEST 속성 ID와 전용 계정을 설정한 뒤 `getOperationsUsage`만 TEST에 선택 배포합니다. 완료: `ban-pick-simulator`의 `mosigame-test:getOperationsUsage`와 `project0000-ec01e`의 `getOperationsUsage`가 `asia-northeast3`에 배포되었습니다.
2. TEST 앱을 `MOSIGAME_BACKEND=test`로 실행해 동의 전후 이벤트를 GA DebugView에서 확인합니다. 닉네임·방 코드는 어떤 파라미터에도 없어야 합니다.
3. 각 게임의 정상 종료와 수동 종료, 결과 화면 다시 하기, QR·코드 입장, 자동·수동 튜토리얼과 휴대폰·태블릿 룰북을 실기기에서 확인합니다.
4. 운영페이지의 7일·30일 조회, 미권한 사용자 거절, TEST/운영 속성 분리, 시간대 및 14개월 설정을 확인합니다. GA Data API는 당일 실시간 집계가 아니므로 완료된 날짜만 조회합니다.

운영 콘솔의 함수 연결과 두 Firebase 배포는 완료되었습니다. GA4 속성의 Viewer·보관·맞춤 측정기준 설정과 실기기 이벤트 확인은 별도 운영 점검으로 남아 있으며, 이 설정이 끝나기 전에는 이용 현황이 비어 있거나 `failed-precondition`으로 표시될 수 있습니다.
