# 이용 현황 연결 설정 (#349)

2026-12-18 기준. `jinsung`의 앱 이벤트와 관리자 전용 `getOperationsUsage`는 TEST 및 운영에서 별도 Analytics 속성을 사용하도록 구현했고, 운영 콘솔은 두 환경의 callable을 실제로 호출합니다. `ban-pick-simulator`의 `mosigame-test:getOperationsUsage`와 `project0000-ec01e`의 `getOperationsUsage`를 각각 선택 배포했습니다. TEST GA4 속성 ID는 557234502로 확인했고, TEST 전용 조회 계정을 생성했으며 Data API와 Admin API를 활성화했습니다. GA 속성 Viewer 권한, 14개월 보관 설정과 실기기 전송은 아직 확인되지 않았습니다.

## 각 환경에 필요한 값

| Firebase 프로젝트 | 함수 환경 변수 | 값 |
| --- | --- | --- |
| `ban-pick-simulator` | `ANALYTICS_PROPERTY_ID` | TEST GA4 숫자 속성 ID |
| `project0000-ec01e` | `ANALYTICS_PROPERTY_ID` | 운영 GA4 숫자 속성 ID |
| 각 프로젝트 | `ANALYTICS_READER_SERVICE_ACCOUNT` | 해당 프로젝트 소속 전용 서비스 계정 이메일 |

TEST와 운영 속성은 서로 달라야 합니다. 함수는 호출자의 Firebase `operationsAdmin` claim과 프로젝트 허용 목록을 확인하고 해당 프로젝트의 환경 변수만 읽습니다. 브라우저는 속성 ID나 서비스 계정 토큰을 받지 않습니다. 서비스 계정에 해당 GA4 속성의 **Viewer** 권한을 부여하고 프로젝트에 Analytics Data API와 IAM Credentials API를 켭니다. 함수 실행 계정에는 전용 서비스 계정의 `iam.serviceAccounts.getAccessToken` 권한만 부여합니다. 전용 서비스 계정은 Analytics 읽기 범위로만 토큰을 발급받습니다. 설정되지 않으면 운영페이지에 준비 상태가 표시됩니다.

## Analytics 속성

속성 시간대를 `Asia/Seoul`로 맞춥니다. **Data retention**의 event data 보관을 **14 months**로 설정합니다. 사용자 활동에 따라 보관 기간을 다시 시작하는 옵션은 끄는 편이 14개월 삭제 안내와 맞습니다. 이 설정은 속성별로 확인해야 합니다. GA의 표준 집계 보고서까지 모든 수치가 14개월 후 삭제된다는 보장은 아니므로 앱의 안내 문구를 실제 속성 정책과 함께 검토해야 합니다.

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
