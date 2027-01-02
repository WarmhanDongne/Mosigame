# Cloud Functions 정리

## 2026-12-30 — 무거운 13·마피아·생일 함수 (TEST 배포, 운영 배포 전)

- 새 함수 19개를 더해 127개입니다. `rooms/{code}/view` 규칙이 새로 필요하므로 Realtime Database 규칙을 함수보다 먼저
  올립니다. 커밋 전 작업 폴더(기준 `5da62907`)에서 사용자가 직접 배포했습니다.
- `ban-pick-simulator`에 규칙과 함수 127개를 올렸습니다. 전체 배포를 두 번 했고, 한 번은 127개 모두 성공했습니다.
  다른 한 번은 107개만 성공했습니다. 서울 함수 20개가 `Quota exceeded for total allowable CPU per project per region`으로
  갱신되지 않았지만 두 배포의 코드가 같아 앞서 올린 revision이 그대로 요청을 받습니다. 묶음 함수(싱가포르)는 모두 성공했습니다.
- `games/heavy_thirteen`·`games/mafia`를 `free`·`enabled`·`storeVisible`로 만들었습니다(`npm run catalog:new-games:seed`).
- 전체 배포를 연달아 하면 CPU 한도에 걸립니다. 바꾼 함수만 올리거나 몇 분 쉬었다 다시 합니다.
- 운영 `project0000-ec01e`는 바꾸지 않았습니다. 실기기에서 새 동작은 아직 확인하지 않았습니다.

## 2026-12-28 — 룰렛 고른 자리·전략 윷놀이 퇴장·시즌 테마 6종·에디션 삭제 (TEST 배포, 운영 배포 전)

- `game_russian_roulette_*`: 공개 상태에 이번 턴에 고르기를 마친 사람 `choiceUids`를 더합니다. 무엇을
  골랐는지는 공개 전까지 `private`에만 있습니다.
- `game_yut_*`: 전략 윷놀이는 한 명만 나가도 게임을 끝냅니다. 일반 윷놀이는 남은 사람끼리 이어 갑니다.
- `updateSeasonalThemes`: `seollal`·`chuseok`·`spring`을 더했습니다. 옛 운영페이지처럼 세 행사만 보내면
  새 행사는 꺼진 것으로 봅니다.
- `strategy_yut_edition`을 게임 ID, 중단 처리, 통계 목록에서 뺐습니다. 이 ID로 부르면 거절합니다.
- 함수 이름과 개수(108개), Realtime Database·Firestore·Storage 규칙은 그대로입니다.

### TEST 배포 기록 (2026-12-28 15:23 KST)

- `ban-pick-simulator`에 커밋 `44444c39`의 함수 108개를 올렸습니다.
  `npm --prefix functions run deploy:test -- --project=ban-pick-simulator`: PASS, exit 0.
- 도중에 `Quota Exceeded`가 났지만 CLI가 다시 시도해 108개가 모두 성공했습니다. 배포 뒤 108개가 모두
  ACTIVE이며 같은 source hash입니다.
- 로그인 없이 부른 `updateSeasonalThemes`는 `UNAUTHENTICATED`, `command` 없이 부른 묶음 함수 6개는
  `UNIMPLEMENTED`로 거절합니다.
- 규칙, TEST 운영페이지, Firestore의 게임 목록·묶음 상품 문서는 바꾸지 않았습니다.
- 운영 `project0000-ec01e`에는 올리지 않았습니다. 실기기에서 새 동작은 아직 확인하지 않았습니다.

## 2026-12-25 — 게임마다 함수 하나·서버 판 수·튜토리얼 기록 이전 (TEST 배포, 운영 배포 전)

### 게임 명령을 싱가포르 함수 하나로

- 새 앱은 게임마다 `game_<id>_command` 하나만 부르고, 하려는 동작을 `command`에 옛 함수 이름으로
  적습니다. 공용 복구 명령은 `game_common_command`입니다. 목록은 `functions/src/game-commands.ts`의
  `GAME_COMMANDS`가 소유합니다.
- 묶음 함수는 데이터베이스와 같은 `asia-southeast1`에 둡니다. TEST에서 40KB 방을 60번씩 읽고 고친
  중앙값은 서울 함수 342ms(DB 244ms), 싱가포르 함수 180ms(DB 48ms)였습니다. 맥에서 잰 값이라
  휴대폰에서는 다를 수 있습니다.
- 옛 함수(서울)는 이미 배포한 앱이 쓰므로 그대로 둡니다. 두 경로는 같은 코드와 같은 `commandId`
  기록을 쓰므로 섞여도 한 번만 처리합니다.
- 앱은 묶음 함수가 없으면(`not-found`·`unimplemented`) 옛 함수로 보냅니다. 함수를 늦게 배포해도
  새 앱이 멈추지 않습니다(`packages/game_kit/lib/services/game_callable_router.dart`).
- 방·인증 함수는 서울에 그대로 있습니다.

### 서버가 세는 하루 판 수

- 판을 시작·종료하는 transaction이 `rooms/{code}/gameUsage`를 함께 쓰고, `recordGameUsage`가
  Firestore `gameStatsDaily/{한국 날짜}`에 게임별 시작·정상 종료·중도 종료·인원·시간을 더합니다.
  시간은 끝난 판 전체(`durationSeconds`)와 끝까지 한 판(`completedSeconds`, 2027-01-03 추가, 배포 전)을
  따로 더하고, 운영페이지의 평균 시간은 끝까지 한 판만 씁니다.
- 통계 동의와 상관없는 전체 판 수이며 사람·방 코드·닉네임은 남기지 않습니다. 운영자만 읽습니다.
- 같은 이벤트가 다시 와도 `gameStatsRecent/events`의 최근 500개 판 번호로 한 번만 셉니다.
- 진행 중에 방을 닫거나 새 판을 시작하면 중도 종료입니다.

### 튜토리얼 기록

- 앱은 Firestore `tutorialProgress/{uid}/games/{progressId}`를 먼저 읽습니다. 없으면 옛 Realtime
  Database 기록을 읽어 한 번 옮깁니다. 옛 앱을 위해 옛 위치의 규칙은 남겨 둡니다.
- 새 앱에서 끝낸 기록은 옛 위치에 쓰지 않으므로, 옛 앱을 함께 쓰는 사람은 거기서 튜토리얼을
  한 번 더 볼 수 있습니다.
- `deleteAccount`가 두 위치를 모두 지웁니다.

### 배포 순서

Realtime Database·Firestore 규칙 → 함수 → 운영페이지 → 앱 순서입니다. 로컬 Emulator 검사는
`node tool/emulator/run.mjs game-commands.test.mjs`입니다.

`recordGameUsage`는 실패하면 다시 실행되는 새 트리거라, 처음 만들 때만 Firebase CLI가 `--force`를
요구합니다. 전체 배포에 붙이지 말고 이 함수 하나만 `--only functions:<codebase>:recordGameUsage --force`로
먼저 만든 뒤, 나머지는 원래 명령으로 배포합니다.

### TEST 배포 기록 (2026-12-25 04:19 KST)

- `ban-pick-simulator`에 커밋 `b66cdbe7`의 Realtime Database·Firestore 규칙과 함수 130개를 올렸습니다.
  규칙은 저장소와 같고, 함수 130개가 모두 ACTIVE이며 같은 source hash입니다.
- 로그인 없이 부른 묶음 함수 8개는 `UNAUTHENTICATED`, 없는 `command`는 `UNIMPLEMENTED`로 거절합니다.
- 같은 날 `getOperationsUsage`만 다시 올렸습니다. Analytics에 등록하지 않은 맞춤 정의의 이름을 오류
  문구에 알려 줍니다. TEST 운영페이지 배포와 연결 점검 결과는
  [`ANALYTICS_USAGE_SETUP.md`](../operations/ANALYTICS_USAGE_SETUP.md)에 있습니다.
- 운영 `project0000-ec01e`에는 올리지 않았습니다. 2026-12-25에 조회한 운영은 함수 112개로, 이 문서의
  새 함수 18개와 새 Firestore 규칙이 없습니다. TEST 실기기에서 한 판을
  끝까지 하고 `gameStatsDaily`에 쌓이는지는 아직 확인하지 않았습니다.

## 2026-12-25 — 통계 게임 9개·탈퇴 기록·끝난 판 명령 기록 (TEST 배포, 운영 배포 전)

- `getOperationsUsage`: 세 게임만 돌려주던 집계를 등록 게임 9개로 늘렸습니다. 응답 모양은 같고
  `games`에 항목이 추가됩니다.
- `deleteAccount`: `tutorialProgress/{uid}`도 지웁니다. 실패하면 프로필과 인증 계정을 남겨 다시
  시도할 수 있습니다. 이 변경 전에 탈퇴한 계정의 기록은 서버에 남아 있어 별도 정리가 필요합니다.
- 모든 `game_<id>_start_game`: 새 판을 시작할 때 10분 지난 옛 판의 명령 기록을 지웁니다. 규칙과
  남기는 기록은 [`RTDB_RETENTION_REVIEW.md`](../operations/RTDB_RETENTION_REVIEW.md)에 있습니다.
- callable 이름·입력·응답은 그대로이며 예전 앱도 그대로 동작합니다.
- 서울·싱가포르 비교 도구는 `tool/region_probe/`에 있습니다. 앱 함수와 다른 codebase라 여기 함수
  목록과 배포에 들어가지 않습니다. TEST에서 재고 나서 비교 함수 2개를 지웠습니다.

## 2026-12-25 — 방 전체를 다시 읽던 세 곳 줄이기 (TEST 배포, 운영 배포 전)

방에는 명령 기록(`sessionOperations`)이 계속 쌓여, 방 전체를 읽는 함수는 오래 놀수록 받는
양이 늘어납니다. 결과는 그대로 두고 읽는 범위만 줄였습니다.

- `cleanupExpiredGameInterruptions`: 진행 중인 방 전부 → `game/public/recovery/paused`가
  `true`인 방만. 중단 원인은 멈춘 게임에만 기록되므로 처리 대상은 같습니다.
- `pushGameStatus`·`pushGameTurn`: 방 전체 → `status`·`players`·`game/public` 세 곳.
- `game_eleven_start_game`: 방 두 번 읽기 → 한 번. 다른 게임의 시작 함수와 같은 방식입니다.
- 배포 순서: **Realtime Database 규칙을 먼저, 함수를 나중에** 배포합니다. 새 색인
  `rooms/.indexOn`의 `game/public/recovery/paused`가 없으면 만료 정리는 결과는 맞지만
  1분마다 모든 방을 내려받아 지금보다 느려집니다.
- callable 이름, 입력·응답, 저장 데이터는 그대로입니다. 회귀 테스트는
  `functions/test/room-read-scope.test.mjs`입니다.

## 2026-12-25 — 로그인 없는 태블릿 (TEST 배포, 운영 배포 전)

- `createRealtimeRoom`은 가입 완료를 확인하지 않습니다. 태블릿은 익명 인증만 하고 방을
  만듭니다. 인증 자체는 여전히 필요하고, `validateRealtimeRoom`·`joinRealtimeRoom`은
  계속 가입을 마쳐야 합니다.
- `fetchRealtimeRoomGroupEntitlements`와 `selectRealtimeRoomGame`은 들어와 있는 참가자의
  `ownedGames`만 셉니다. 태블릿 계정이 가진 게임은 넣지 않으므로, 배포하면 예전 앱에서
  태블릿 계정으로만 가진 유료 게임도 목록에서 빠집니다.
- 배포 순서: 위 세 함수를 새 앱보다 먼저 배포합니다. 함수가 예전 상태면 새 태블릿 앱은
  방을 만들지 못합니다. callable 이름, 입력·응답, 저장 데이터와 Rules는 그대로입니다.

## 2026-12-04 — 공개 앱 1.0.2 가입 임시 호환 (#300)

`completeGuestOnboarding`과 `completeOnboardingProfile`의 공용 약관 파서는
현재 버전 `2026-11-21`에 더해 공개 앱 1.0.2가 보내는 `2026-10-12`만 허용합니다.
필수 동의 3개, 인증, 이메일 인증, 가입 단계와 방 접근 가드를 유지합니다.
`users/{uid}.consents.version`, `userOnboarding/{uid}.consentVersion`에 실제 입력 버전을
기록하며, 최신 버전 동의로 대체하거나 기존 문서를 일괄 수정하지 않습니다.
새 dependency, callable 이름, 데이터 필드, Rules와 앱 UI 변경은 없습니다.

구버전 지원은 임시 조치이며 종료 시점과 새 약관 재동의 UI는 후속 작업입니다.
TEST와 운영의 위 두 함수만 선택 배포했습니다. 실기기에서 공개 앱 로그인·방 생성·
입장·게임 시작을 확인하기 전에는 실제 플레이 복구가 확인됐다고 보고하지 않습니다.

검증·배포 근거(Node.js 22, 담당 브랜치 `jinsung`):

- source HEAD `f0d0ec832e4cacaab36152ad510d979e1678cd4e` + #300 미커밋 패치.
  변경 파서 SHA-256은 `0bdf3de6996e7f9a9b5c2c286ce6aa6afe7e986993ea3c3967232e5a2799fa6b`.
- `node --test functions/test/auth-onboarding.test.mjs functions/test/guest-onboarding.test.mjs`:
  35 PASS, exit 0. `npm --prefix functions run lint`: PASS, exit 0.
- `dart run :mosigame test auth`: 5개 단계 PASS, exit 0.
- 최초 `dart run :mosigame validate --full`: FAIL, exit 1. 기존 대기실 테스트의
  Fake 게임에 `firstPlayTutorial` 기본 getter가 누락돼 3건 실패했습니다.
  테스트 보조 객체에 실제 `TemplateGame`과 같은 기본값(`tutorial`)을 추가한 뒤
  `flutter test --no-pub test/phone_waiting_players_test.dart`: 20 PASS, exit 0.
- 최종 `dart run :mosigame validate --full`: 15개 단계 PASS, exit 0.
  Functions 712개 중 711 PASS·기존 skip 1, fail 0. 검증 전후 작업 트리 동일.
- TEST 선택 배포: `firebase deploy --config firebase.test.json --only functions:mosigame-test:completeGuestOnboarding,functions:mosigame-test:completeOnboardingProfile --project ban-pick-simulator --non-interactive`:
  두 함수 업데이트 성공, exit 0.
- TEST 실제 HTTP 검증: 패치 전 구버전 동의는 400 `FAILED_PRECONDITION` 재현.
  패치 후 두 동의 버전의 게스트·프로필 완료, 본인 문서의 실제 버전 저장,
  재시도 성공, 필수 동의 누락·알 수 없는 버전·미인증 거절을 확인했습니다.
  TEST 임시 계정 4개와 해당 계정 문서는 검증 직후 모두 삭제됐습니다(exit 0).
- 운영 선택 배포: `firebase deploy --config firebase.json --only functions:default:completeGuestOnboarding,functions:default:completeOnboardingProfile --project project0000-ec01e --non-interactive`:
  두 함수 업데이트 성공, exit 0. Rules·Hosting·다른 함수 배포 없음.
- 운영 업데이트 확인: 2026-12-04 19:34:53·19:34:55 KST, 두 함수 `ACTIVE`.
  저장된 배포 소스의 파서 해시가 위 검증 후보와 같고, 컴파일 결과에도
  `2026-10-12`와 `2026-11-21`이 모두 포함됨을 읽기 전용으로 확인했습니다.
- 운영 두 함수에 로그인 없는 요청을 보내 각각 401 `UNAUTHENTICATED`를 확인했습니다
  (exit 0). 이 경계 검사는 운영 계정·문서를 생성하지 않습니다.
- 운영 계정 생성·데이터 변경을 동반한 시험과 스토어 앱 실기기 조작은 미실행.
  기존 운영 페이지 작업은 보존했으며 커밋·푸시·브랜치 병합은 하지 않았습니다.

## 현재 source 기준 — 2026-12-30

정확한 export 목록의 source of truth는 `functions/src/index.ts`이고, 함수별 종류·경로·파일·
하는 일은 [`cloud-functions.tsv`](cloud-functions.tsv)에 있다. 아래 과거 배포 기록의 함수 수는
그때의 수치이므로 지금 수로 쓰지 않는다.

지금 source는 **127개**다: callable 113, RTDB 트리거 10, 주기 작업 4. HTTP 함수는 없다.
2026-12-26에 옛 마피아 14개와 홀덤 8개를 지웠고, 2026-12-30에 생일 2개, 무거운 13 8개, 새 마피아 9개를 더했다.
더한 19개는 TEST에만 배포했다.

| 영역 | callable | 트리거 | 주기 | 합계 |
| --- | ---: | ---: | ---: | ---: |
| 방·세션 | 16 | 4 | 1 | 21 |
| 인증 | 12 | 0 | 1 | 13 |
| 플레이 기록·도전과제·판 수 | 1 | 2 | 0 | 3 |
| 알림 | 3 | 2 | 0 | 5 |
| 운영 화면 | 5 | 0 | 0 | 5 |
| 게임 공용(중단·준비·결과 확인) | 8 | 2 | 2 | 12 |
| Liar's Poker | 12 | 0 | 0 | 12 |
| Final Call | 13 | 0 | 0 | 13 |
| Yut 계열 | 10 | 0 | 0 | 10 |
| Russian Roulette | 8 | 0 | 0 | 8 |
| ELEVEN | 8 | 0 | 0 | 8 |
| 무거운 13 | 8 | 0 | 0 | 8 |
| 마피아 | 9 | 0 | 0 | 9 |

| 환경 | 확인한 상태 |
| --- | --- |
| TEST `ban-pick-simulator` | 2026-12-30 배포 뒤 127개. 이름이 source와 같다 |
| 운영 `project0000-ec01e` | 2026-12-26 마피아 13개·홀덤 7개를 지운 뒤 92개. 2026-12-22 배포본이며 새 함수 16개는 아직 없다 |

2026-12-26에 사용자 승인으로 두 환경의 Firestore `games/mafia`·`games/holdem` 문서와 운영 Storage의
`game-assets/holdem/`·`games/mafia/` 114개도 함께 지웠다. 나머지 함수·문서·파일은 바꾸지 않았다.

앱이 아직 부르지 않는 callable은 `requestRealtimeRoomPayment`, `cancelRealtimeRoomPayment`,
`respondRealtimeRoomPayment`, `setGameReleaseNotice` 네 개다. 결제와 출시 알림 화면이 정해지면 연결한다.

TEST 검증과 운영 배포는
[`TEST_AND_RELEASE_GUIDE.md`](../operations/TEST_AND_RELEASE_GUIDE.md)를 따른다.

## 2026-11-05 — 끊긴 pending join 응답 재사용 방지 배포

`joinRealtimeRoom`의 기존 connect operation 재전송에서 presenceProtocol=2,
동일한 active membership의 서버 선택 현재 연결이 disconnected이고 방이
closed/terminal이 아닌 경우 기존 `aborted/staleConnection` 오류를 반환한다.
현재 앱의 pending join 복구 경로가 새 operation과 최신 connectionSeq로 연결을
다시 할당한다. 끊긴 연결을 true로 되살리지 않으며 신규 필드/함수/DB 읽기는 없다.
정상 연결·퇴장 membership·종료 방의 기존 replay 계약은 유지한다.
앱 제품 코드 수정 없음. 서버 요청 자체가 없는 화면 정체를 해결하는 변경은 아니다.
사용자 승인 FULL13단계 PASS/exit0 뒤 joinRealtimeRoom 한 개만 선택 배포하여
성공/exit0과 운영 source hash 교체를 확인했다. 실제 앱 복귀 재현은 확인 대기다.
[검증·배포 기록](../planning/tasks/NET-RECOVERY-01.md#pending-join-disconnected-20261105).

## 2026-11-05 — LP 분배·종료 결과 진단 배포

complete_dealing/end_game 성공 transaction snapshot의 고정 상태·일치 여부·인원수만
로깅하는 변경을 사용자 승인으로 두 함수에 선택 배포했다(exit0). HTTP200과 실제
현재 게임 전이를 구분하는 진단이며 게임 동작 수정이나 장애 해결 완료가 아니다.
FULL13단계 PASS/exit0(198.621초), 두 함수 업데이트 성공과 새 source hash를 확인했다.
다음 실기기 재현 결과 확인이 필요하다. [후보·한계](../planning/tasks/NET-RECOVERY-01.md#restart-transition-diagnostics-20261105).

## 2026-11-05 — 준비 실패 보고의 강제 연결 종료 중단

사용자 승인으로 game_common_recovery_report만 project0000-ec01e 서울 리전에
선택 배포하여 업데이트 성공·exit0을 확인했다. failed 보고는 기존 휴대폰 localOnly와
태블릿 pause를 처리하며 현재 연결을 보존한다. independent-v1 응답은
reconnectRequested=false다. FULL13단계 및 서버593개 PASS/exit0, 실기기 확인 대기다.
아래11/4 자동 재연결 유도 설명은 이 후속 수정 이전의 기록이다.
startupRecovery 스케줄의 운영 활성화는 재접속 실패 경로 검토까지 보류한다.
[재현·검증·배포 상세](../planning/tasks/NET-RECOVERY-01.md#stop-failed-disconnect-20261105).

## 2026-10-22 — 생성·추방·초기화 효율 개선 배포

사용자 승인으로 `createRealtimeRoom`, `removeRealtimeRoomPlayer`, `closeRoom`만
project0000-ec01e에 선택 배포했다. predeploy eslint/tsc 및 Firebase CLI 배포는
PASS/exit0이다. 세 함수 모두 `asia-northeast3`·Node.js22·2세대·ACTIVE를 확인했다.
이름·Rules·DB shape·보존 기한 변경이나 다른 함수 배포는 없다.
확인된 package source hash는 `afcd42519d1c438316f0c5d68742fc0b7f205811`이다.
[배포·측정용 release 기록](../operations/ROOM_ACTION_RELEASE_20261022.md)과
[영상 비교 지시문](../operations/PERFORMANCE_CAPTURE_CHECKLIST_20261022.md)을 따른다.
실제 기기 설치·성능 측정 결과는 아직 확보하지 않았다.

2026-10-13 B1·디벨럽1 통합 후보 index.ts export 81개: onCall 71, RTDB trigger 5, onSchedule 4, HTTP 1.
production 배포 상태를 조회한 수치가 아니다. 게임 규칙·승패·턴·방 수명은 서버가 결정한다.
[현재 네트워크·세션 계약](NETWORK_SESSION_CONTRACT.md)을 함께 따른다.

## 1. 이름과 리전

게임은 game_<id>_<동작>, 공용은 game_common_<영역>_<동작>, 방·인증은 기존 camelCase다.
callable/schedule은 asia-northeast3, RTDB 트리거와 게임 묶음 함수(`game_<id>_command`)는
asia-southeast1이다. HTTP 함수는 없다.
함수마다 최대 20개까지 늘어나고(`global-options.ts`), `getOperationsUsage`만 2개다.
현재 후보의 기존 네트워크 투표/finish_now 제거와 소비자 변경은 채택한 기술안에 따른다.
실제 반영·기존 데이터·함수 삭제/혼합 상태는 별도 승인된 배포 계획에서 확인한다.

새 게임의 함수·RTDB 상태·Flutter 화면·Firestore 카탈로그를 연결하는 전체 순서는
[새 게임 제작·연결 가이드](NEW_GAME_GUIDE.md)를 따른다. 새 카탈로그는
`enabled: false`, `storeVisible: false`로 먼저 저장하고, Functions와 앱이 모두 준비된
뒤 별도 승인으로 공개한다.

## 2. 방과 인증

room/session callable 17개: createRealtimeRoom, validateRealtimeRoom, joinRealtimeRoom,
beginRealtimeRoomSeating, saveRealtimePlayerSeatIndexes, selectRealtimeRoomGame,
fetchRealtimeRoomGroupEntitlements, resumeRealtimeControllerRoom, removeRealtimeRoomPlayer,
leaveRealtimeRoom, closeRoom, fetchRealtimeRoomSession, game_common_operation_status,
showRealtimeRoomSeat, requestRealtimeRoomPayment, cancelRealtimeRoomPayment,
respondRealtimeRoomPayment.
같은 operation 재생, room/member/current connection와 sequence CAS, 요청 방의 구매 자격을 검증한다.

auth/ callable 10개: beginOnboarding, advanceOnboarding, completeOnboardingProfile,
recoverLegacyOnboarding, syncGoogleUserProfile, syncAppleUserProfile, deleteAccount,
completeGuestOnboarding, markGuestAccountLinked, updateUserProfile. `checkEmailDuplicate`는 앱에서 쓰지 않고 로그인 없이 가입 여부를
조회할 수 있어 2026-10-24 소스에서 지웠다. 배포할 때 Firebase CLI가 운영 함수 삭제를 물으면 승인한다.
닉네임 예약 `nicknameIndex/{id}`의 ID는 `auth/nickname-index.ts`의 `nicknameIndexId`로만 만든다.
`/`나 예약된 이름(`.`, `..`, `__이름__`)만 바꾸므로 이미 저장된 예약의 ID는 달라지지 않는다.
닉네임을 바꾸는 `updateUserProfile`과 소셜 동기화(`syncGoogleUserProfile`·`syncAppleUserProfile`)는
같은 파일의 `claimNickname`으로 중복을 확인하고 예약을 옮긴다. 소셜 동기화는 로그인마다 불리므로
길이가 맞지 않거나 남이 쓰는 이름이면 거절하지 않고 저장된 닉네임을 유지하며 Auth 표시 이름도
되돌린다. 가입을 마치지 않은 계정의 소셜 이름은 `users.nickname`에 저장하지 않는다.
`joinRealtimeRoom`은 도전과제·상점 캐릭터일 때만 `users/{uid}`를 읽어 보유를 확인한다
(`common/collectible-characters.ts`). 가지지 않았으면 입장은 허용하고 방에서 쓰던 캐릭터나 `cat`을 쓴다.
`deleteAccount`는 `uid`가 같은 예약도 프로필과 함께 지운다. 이 처리 전에 탈퇴한 계정의 예약은
남아 있으며 별도 정리가 필요하다(2026-12-25 TEST 배포, 운영 미배포). RTDB와 Firestore의 `tutorialProgress/{uid}`도 함께 지운다.
`markGuestAccountLinked`는 게스트 계정에 구글·애플·이메일을 연결한 뒤 온보딩의 로그인 방식만
바꾼다. uid가 같아 프로필·구매·기록은 옮기지 않는다.
추가로 `completeGuestOnboarding`은 Firebase 익명 토큰과 provider 없는 Auth 계정을
함께 검증하고, 현재 약관 동의·자동 닉네임·`anonymous/complete` 온보딩을 한 transaction에
저장한다. 이 완료 문서가 생기기 전에는 기존 방 생성·검증·참가 가드가 게스트를 거절한다.
기본 무료 게임은 기존 그룹 접근 규칙을 따르고, 유료 게임은 기존 `ownedGames` 검사를
그대로 받는다. 2026-10-13 운영 Firebase Authentication의 Anonymous provider가
활성 상태임을 확인하고 `completeGuestOnboarding`을 `asia-northeast3`의 Node.js 22
2nd Gen callable로 배포했다. 인증 없는 요청은 HTTP 401 `UNAUTHENTICATED`로 거절된다.
completeOnboardingProfile은 처음 가입을 마칠 때 현재 `SIGNUP_TERMS_VERSION`의 필수 동의
(`consents`: age14·terms·privacy)가 없으면 `failed-precondition`으로 거절하고,
`users/{uid}.consents`(동의 항목·`agreedAt`·`marketingUpdatedAt`)와
`userOnboarding/{uid}.consentVersion`을 저장한다. 이 검사는 동의를 보내지 않는 이전 앱의
가입 완료를 막으므로 Functions와 앱을 함께 배포한다.

2026-10-12 비밀번호 우선 이메일 인증 복원 후보(미배포): `beginOnboarding`에
`{provider: "legacyPassword"}`를 보내면 password provider를 확인하고 미인증 계정도
`settingProfile`로 준비한다. 이는 서비스 이용 허용이 아닌 미완료 가입 상태다.
Firebase `emailVerified`가 true가 될 때까지 앱은 인증 대기 화면을 표시하며,
`completeOnboardingProfile`도 legacyPassword 계정의 이메일 인증 여부를 확인한다.
기존 인자 없는 링크 가입은 `emailLink/settingPassword`로 유지하고, 기존 문서 상태는
덮어쓰지 않는다. 새 앱 배포 전에 위 두 함수를 함께 배포해야 한다. 한쪽만 반영하면
미인증 가입 준비 실패 또는 이메일 인증 검증 누락이 생긴다. production 조회·배포는
별도 승인이 필요하며, 이 후보에서 수행하지 않았다.

## 3. 게임별 함수

| 게임 | callable 목록 |
| --- | --- |
| Liar's Poker (11) | start_game, complete_dealing, ready_turn, submit_cards, call_liar, pass_challenge, prepare_penalty, resolve_penalty, force_timeout, end_game, leave_game |
| Final Call (12) | start_game, complete_dealing, draw_card, complete_turn, timeout_turn, declare, submit_hand, complete_result_reveal, start_next_round, end_game, clear_game, leave_game |
| Yut 계열 (9) | start_game, begin_throw, roll, submit_choice, preview_move, move_piece, timeout_turn, end_game, leave_game |
| Russian Roulette (7) | start_game, complete_intro, submit_action, timeout_turn, complete_phase, end_game, leave_game |
| ELEVEN (7) | start_game, pick_draw_tile, submit_tile, timeout_turn, complete_phase, end_game, leave_game |
| 무거운 13 (7) | start_game, submit_pick, place_stone, pass_turn, timeout_turn, end_game, leave_game |
| 마피아 (8) | start_game, confirm_role, choose_target, request_vote, cast_vote, advance_phase, end_game, leave_game |

각 이름 앞에 `game_liars_poker_`, `game_final_call_`,
`game_yut_`, `game_russian_roulette_`, `game_eleven_`, `game_heavy_thirteen_`, `game_mafia_`를 붙인다. `yut`, `strategy_yut`은
같은 `game_yut` Functions를 사용한다.
무거운 13과 마피아는 `functions/src/common/room-game-callables.ts`의 `defineRoomGame`으로 만든다. 권한·중복 명령·종료·퇴장은
공통이고 게임 폴더에는 규칙(`game.ts`)만 둔다. 두 게임은 연출 완료를 따로 알리지 않고, 마감 시각에 연출 시간을 더해 둔다.
complete_*는 연출 완료, timeout_*·advance_phase는 서버 deadline 확인을 요청한다.
모든 현재 명령은 공용 transaction/context/ledger 검증을 사용한다.
네트워크 제외 투표는 없다. 자기 퇴장은 원래 membership만 제거한다.

## 4. 게임 공용 — 중단·준비·결과 확인

| callable | 역할 |
| --- | --- |
| game_common_recovery_report | 현재 접속 ready/failed·reportSeq 및 필수 barrier |
| game_common_operation_status | 미확정 작업의 applied/stale/notApplied 최소 상태 |
| game_common_interruption_report_stale_player | 관찰한 현재 접속 heartbeat 실패 신고 |
| game_common_interruption_report_stale_controller | 참가자가 관찰한 진행 기기 heartbeat 정체를 서버 현재 접속과 재검증 |
| game_common_interruption_exclude_player | controller 실제 reducer preview/제외 |
| game_common_interruption_wait_more | 만료된 현재 incident를 한 번 30초 연장 |
| game_common_interruption_expire | 결정 대기 표시, 자동 제외/종료 없음 |

2026-11-04 서버 동작 변경 후보(미배포): 새 protocol2 게임은 서버 전용
`playerRecoveryPolicy=independent-v1`을 사용한다. 휴대폰 단절·준비 실패는 전체 게임을
멈추지 않고, 최초 준비와 태블릿 복구의 공통 barrier는 태블릿만 기다린다.
현재 접속의 failed 보고가 수신되면 게임/참가 자격당 한 번 해당 연결을 false로
전환하여 기존 앱의 foreground 자동 재연결을 유도한다. 태블릿 단절은 계속 pause한다.
LP 최초 턴도 실제 complete_dealing 수신부터30초로 시작한다.
[정확한 계약과 한계](NETWORK_SESSION_CONTRACT.md#independent-player-recovery-20261104)를 따른다.

`game_common_recovery_report`는
`game_recovery_report_result` 이벤트로 허용된 reportState/role/status/errorCode/reason과
처리 시간, 응답에 있는 paused/reconnectRequested 여부만 기록한다. 신원·방 코드·게임
문맥·요청/응답 본문과 오류 메시지/stack은 제외한다. 계측 자체는 응답·오류를 보존한다.
기존 운영 로그의 HTTP200만으로 준비 승인 여부를 알 수 없어 추가했으며,
실제 장애 해결 및 배포 완료를 뜻하지 않는다.

2026-11-05 추가 후보(미배포): 새 LP/FC 게임에만 startupRecovery 대상을 기록하고
기존 cleanupExpiredGameInterruptions의1분 조회에서90초 이상 준비 미승인·최근
heartbeat가 정상인 시작 접속을1회 재연결 유도한다. 정상 ready 및 새 접속은 제외하며
지원 함수 배포 뒤 시작 함수를 갱신한다. 새 스케줄이나 방 조회를 추가하지 않는다.
상세 조건·한계는 NETWORK_SESSION_CONTRACT의11/5 초기 준비 미보고 절을 따른다.

2026-11-09 후속 후보: 위 startupRecovery 강제 재연결은 활성화하지 않는다.
화면 준비 미보고는 transport 단절의 증거가 아니므로, 정상 `connected=true`를
`false`로 바꾸는 시작·스케줄 경로를 제거했다. 기존 스케줄러는 실제 interruption
만료만 처리하며, 과거 후보의 startupRecovery 표식이 남아 있어도 접속을 변경하지
않는다. 이 후보는 운영 배포를 수행했다는 뜻이 아니다.

connected=true만으로 타이머를 재개하지 않는다.
vote_to_continue/finish_now는 현재 index export와 소비자에서 제거했다.

## 5. RTDB 트리거와 주기 작업

### 게임 기기 푸시 (TEST 배포됨, 운영 미확인)

`registerPushDevice`와 `unregisterPushDevice`는 인증된 사용자만 호출한다. 서버는
FCM 토큰을 해시한 ID로 `pushDevices`에 UID·토큰·언어·갱신 시각을 저장하며,
클라이언트의 Firestore 직접 접근은 막는다. 계정 삭제 시 등록 기기도 제거한다.

`pushGameStatus`는 게임의 `public/status`가 `playing` 또는 `finished`로
바뀌었을 때, `pushGameTurn`은 유효한 `turnDeadlineAt`이 시작됐을 때 방의 활성
휴대폰 참가자에게만 일반 문구를 발송한다. 방 코드·게임 비공개 정보는 FCM 본문에
포함하지 않는다. 방 내부 `pushDispatch` 표식은 중복 발송을 억제한다. 러시안 룰렛처럼
개인 `turnUid`가 없는 게임에는 내 차례 알림을 보내지 않는다.
함수는 2026-12-24 TEST 배포본에 들어 있다. 서버 함수와 앱, 모바일 Firebase 설정을 같은
TEST 프로젝트에 맞춘 실기기에서 실제로 받는지는 아직 확인하지 않았다.

게임 푸시의 FCM API 수락·거절 건수와 마지막 요청 시각만
`pushDeliveryStatus/current`에 누적한다. TEST 운영 콘솔은 `operationsAdmin`에게만
이 집계를 보여준다. 실제 기기 수신 확인이 아니며 토큰·UID·방 코드를 저장하지 않는다.
운영자가 일반 알림을 발송하는 `sendOperationsPushNotification`과 그 이력은 별도 기능이다.

`updatePlatformAnnouncement`는 운영자 권한을 확인한 뒤 공지·점검의 활성 상태와
4개 언어 문구를 Firestore `platformAnnouncements/{kind}`에 저장한다. 공지의
`showStoreButton`은 새 앱의 태블릿·휴대폰 모달에서 상점 이동 버튼 표시 여부를 정한다.
필드가 없는 기존 문서와 구버전 운영 요청은 `true`로 처리해 기존 동작을 유지하며,
점검 문서는 항상 `false`로 저장한다. 이 callable을 새 운영사이트보다 먼저 TEST에
배포해야 토글 값이 저장된다. 구버전 앱은 이 필드를 무시한다.

### 운영 화면 전용 callable

모두 `operationsAdmin` 권한이 있는 계정만 부를 수 있고, 휴대폰·태블릿 앱은 부르지 않는다.

| callable | 역할 |
| --- | --- |
| updateOperationsGameVisibility | 게임 공개(`enabled`)·상점 표시(`storeVisible`) 변경. 다른 운영자가 먼저 바꿨으면 거절하고, 새로 열린 게임은 출시 알림을 보낸다 |
| updateSeasonalThemes | 시즌 테마 기간을 `appConfig/seasonalThemes`에 저장. 기간이 겹치면 거절 |
| updatePlatformAnnouncement | 공지·점검 안내 저장(위 설명) |
| sendOperationsPushNotification | 운영자가 확인한 일반 푸시 발송. 같은 `commandId`는 한 번만 |
| getOperationsUsage | Google Analytics 이용 통계 조회. 5분 캐시 |

### 트리거와 주기 작업 목록

| RTDB 함수 (싱가포르) | 경로·역할 |
| --- | --- |
| syncRealtimeRoomConnection | rooms/{room}/connections/{uid}/{connectionId}/connected, false 상태 전환만 현재 root CAS로 요약·중단 반영(retry). 시각-only heartbeat는 호출하지 않음 |
| syncRealtimeRoomJoinPreview | rooms/{room}/players 변경 때 참가 전 최소 `joinPreview` 동기화 |
| game_common_interruption_on_connection_changed | players/{uid}/isConnected, 현재 phone 단절 cause의 멱등 안전망 |
| game_common_controller_presence_changed | controllerPresence/connected, controller 단절 cause의 멱등 안전망 |
| syncRealtimeRoomGameStatus | game/public/status, 현재 game 상태를 방에 반영 |
| pushGameStatus | game/public/status, 게임 시작·종료 푸시. 같은 판은 한 번만 |
| pushGameTurn | game/public/turnDeadlineAt, 새 차례가 된 사람에게만 푸시 |
| recordGameResult | rooms/{room}/lastResult, 판이 끝나면 플레이 기록 저장. 도전과제 캐릭터는 앱이 `claimChallengeCharacter` callable로 받는다 |
| recordGameUsage | rooms/{room}/gameUsage, 시작·종료한 판을 `gameStatsDaily/{한국 날짜}`에 더함(retry, 판 번호로 중복 방지) |
| syncRoomCleanupQueue | rooms/{room}/cleanupSignal, 소형 현재 signal만 재조회 후 세대·revision을 확인해 종료 due queue를 갱신. live deadline이 사라지면 이전 job 제거 |

| schedule 함수 (서울·Asia/Seoul) | 주기·역할 |
| --- | --- |
| cleanupExpiredGameInterruptions | 1분, 멈춘 방만 조회해 만료를 결정 대기로 표시 |
| cleanupGhostRoomPlayers | 5분, 별도 cursor로 회당 500방 순회·최대 10개 transaction, finished/closed/terminal 또는 game finished가 확인된 방의 유령 참가자만 정리 |
| cleanupStaleRealtimeRooms | 5분, due index + 지속 cursor, generation 조건부 종료 방/예약/매핑 정리. protocol 2의 현재 연결을 root CAS에서 재확인해 waiting은 전원 30분, seating은 controller 30분, playing은 전원 2시간 미접속일 때만 정리. finished는 전원 미접속 뒤 15분 보존. 연결 불명·재접속·새 세대는 보존 |
| cleanupIncompleteAccounts | 매일 03:30, 현재 삭제 비활성·보고만 수행 |

2026-10-12 정리 후보는 확정 종료된 생성 요청의 transport 정보를 축약하고 terminal
재생 표시와 방 할당 세대를 유지한다. 계정 탈퇴는 객체/문자열 매핑의 같은 소유 방만
조건부로 닫고 해당 요청·슬롯 정리 후 매핑을 제거한다. UID 전체 생성 요청 삭제는 하지 않는다.
고아 예약 자동 해제와 접속/작업 결과 TTL은 보류다. 운영 관찰·검증·미배포 현황은
[RTDB 정리 검토](../operations/RTDB_RETENTION_REVIEW.md)를 따른다.

아래 기존 정리 제안은 현재 작업의 구현·승인이 아니다.

## 7. 정리할 것

### C1. `registerProfile` — 삭제함

2026-10-13 소스에서 지웠다. 배포할 때 Firebase CLI가 운영 함수 삭제를 물으면 승인한다.

### C2. `cleanupIncompleteAccounts` 가 실제로는 아무것도 안 지운다

매일 03:30에 도는데 삭제가 의도적으로 비활성이다(production 로그와 retention 확인
전까지). 지금은 보고만 한다. **"정리되고 있다"고 착각하기 쉬운 상태**다.

→ 켤 것인지, 함수를 내릴 것인지 결정이 필요하다.

### C3. 게임당 callable 7~13개 — 게임 수만큼 곱해진다

파이널콜 12 · 라이어스 11 · 윷 9 · 러시안 룰렛·일레븐 각 7. 다섯 게임에
callable 46개로 전체 함수의 40%가 넘고, `index.ts` 는 손으로 관리하는 export 목록이다. 실제로 머지 충돌을 줄이려고 export
블록을 일부러 분리해 둔 흔적이 있다.

→ 신규 게임부터 단일 엔드포인트로. `game_command({game, room, command, commandId, payload})`
하나면 게임이 늘어도 함수 수가 그대로이고, Spring 이행 때
`POST /rooms/{code}/commands` 와 1:1로 맞는다. 기존 게임은 배포된 이름이 contract 라
그대로 둔다.

### C4. 이름 규칙이 두 가지

게임은 `game_<id>_<동작>`(snake), 방·인증은 `createRealtimeRoom`(camel). 배포된 이름을
못 바꿔서 생긴 것이라 의도적이지만 새로 합류하는 사람은 헷갈린다.

→ 배포된 이름은 그대로 둔다. 새 함수도 snake로 쓰자는 제안이 있었지만, 이후 추가한 방·알림·
운영 함수는 모두 camel이고 `index.ts`의 이름 규칙도 방·인증은 camel이라고 적혀 있다. 지금 기준은
**게임은 `game_`, 나머지는 camel**이며, 바꾸려면 `index.ts` 주석과 이 문서를 함께 고친다.

## 8. 배포

```bash
nvm use                          # Node 22
cd functions && npm install
npm run lint && npm run build    # predeploy 가 eslint + tsc 를 강제한다

# 새 테스트 프로젝트에 전체 Functions 후보를 먼저 배포
cd functions
npm run deploy:test -- --project=<test-project-id>
```

`deploy:test`는 프로젝트 지정을 필수로 하고 운영 `project0000-ec01e`와 `default`라는 별칭을
거부한다. `.firebaserc`의 `default`는 지금 TEST지만, 별칭이 바뀌어도 안전하도록 project ID를
직접 적는다(`--project=ban-pick-simulator`). 운영 배포는 테스트 프로젝트의 앱·Functions·Rules·실기기
검증과 혼합 버전 배포 순서를 고정한 뒤 별도 승인받은 명령으로만 수행한다.

RTDB 트리거를 옮기거나 이름을 바꿀 때는 **구·신 함수가 같은 이벤트를 중복 처리하지
않게** 해야 한다. 배포 직후 잠깐 둘 다 살아 있는 구간이 생긴다.


## 2026-10-10 로비 지연 개선 후보 (`디벨럽1`)

기존 `createRealtimeRoom`은 확인된 종료 allocation의 completed 생성 슬롯을 조건부
교체해 cleanup 주기 전 재생성을 허용한다. 다른 세대/미확정 생성은 보존한다.
`createRealtimeRoom`, `closeRoom`, `game_common_operation_status`는 고정 단계별
`room_action_timing` 로그를 남긴다. payload·식별자·오류 원문은 넣지 않는다.
새 export/리전/minInstances/DB schema 변경은 없다. 2026-10-10 사용자 승인으로
`createRealtimeRoom`만 `project0000-ec01e`에 배포했다(서울/Node22, CLI 성공·exit0).
나머지 두 함수의 timing은 미배포다. 실제 재생성·속도 재측정은 대기이며
[범위·측정 절차](../operations/ROOM_ACTION_LATENCY.md)를 따른다.

## 2026-10-11 최초 준비·동일 계정 세션 조회 배포

사용자 승인 후 recovery.purpose와 동일 계정 역할 조회 수정의 대상14개를
project0000-ec01e에 배포했다. 각 게임 start_game4개, joinRealtimeRoom,
resumeRealtimeControllerRoom, syncRealtimeRoomConnection,
game_common_controller_presence_changed, game_common_recovery_report,
game_common_interruption_report_stale_player, game_common_interruption_report_stale_controller,
game_common_interruption_on_connection_changed, fetchRealtimeRoomSession,
game_common_operation_status의 CLI 업데이트 모두 성공(exit0). predeploy eslint/tsc도 통과했다.
위 과거 기록의 game_common_operation_status timing 미배포는 이 배포로 갱신되며 closeRoom의
운영 일치는 이번 배포 범위에 포함하지 않았다. 새 APK와 실기기36/37의 통과는 별도 판정한다.
[배포 근거·남은 검증](../planning/tasks/NETWORK_SESSION_20261011_IMPLEMENTATION.md)을 따른다.

## 2026-10-13 — B1·디벨럽1 통합 Functions/Rules 배포

사용자가 기존 게임 종료·B1 APK 준비와 Rules 동시 배포를 확인하고, 새 retry 정책의
재시도 과금 가능성 및 정확한81개 함수의 `--force` 배포를 명시 승인했다.
`codex/b1-develop1-integration`의 `4e9df2e`에서 project0000-ec01e에 Rules와81개 Functions를
배포했다. 두 배포 exit0, 배포 전후 소스·Git 상태 동일이다. stable Rules의 예약 설정 경로만
읽어 로컬 JSON과 일치를 확인했고 방·사용자·게임 데이터는 조회하지 않았다.

운영 함수81개는 모두 ACTIVE/Node22, 소스 리전과 일치한다. syncRealtimeRoomConnection은
`rooms/{roomCode}/connections/{uid}/{connectionId}/connected`, syncRoomCleanupQueue는
`rooms/{roomCode}/cleanupSignal`로 갱신됐으며 둘 다 retry=true를 확인했다. 신규 이름이나
소스에 없는 함수 삭제는 없다. 초기에 CLI retry 확인에서 중단됐고 강제 옵션 자동 승인이
거부됐으나, 사용자 명시 승인 후 동일 소스로 배포 성공했다.

배포 후 승인 FULL은 flutter-analyze의 기존 테스트 보조 코드 중괄호 INFO8개로 FAIL/exit1이다.
포맷·preflight·mutation은 PASS, 이후 전체 테스트 단계는 미실행이다. 제품/테스트 코드는
자동 수정하지 않았고 FULL PASS/출시 완료로 판정하지 않는다. 실기기와 실제 비용 측정은
별도 후속이다. [배포·검증 기록](../operations/HEARTBEAT_B1_IMPLEMENTATION.md#2026-10-13--운영-배포full-검증)을 따른다.
