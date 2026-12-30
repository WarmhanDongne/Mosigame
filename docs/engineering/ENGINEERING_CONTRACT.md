# Mosigame Engineering Contract

이 문서는 저장소의 모든 작업자가 항상 따라야 하는 최소 공통 계약이다. 특정 도구나
개인 환경에 의존하지 않는다. 세부 구조가 필요할 때는
[`ARCHITECTURE.md`](ARCHITECTURE.md)를 추가로 읽는다.

## Source of truth

우선순위는 현재 코드·테스트·설정, 이 저장소의 tracked canonical 문서 순이다.
외부 메모와 과거 계획은 참고 자료일 뿐이다. 문서와 구현이 다르면 오래된 설명인지,
현재 구현 계약인지, 제품 결정이 필요한 충돌인지 구분한다. 중요한 구조나 제품 의도를
추측해 새 규칙으로 만들지 말고 근거와 함께 보고한다.

## Architecture contract

- Mosigame은 Flutter 클라이언트와 Firebase Functions(Node.js)가 함께 동작하는
  multi-runtime 저장소다.
- 게임 규칙, 턴 검증, 승패 판정, 비공개 정보 이동과 중요한 게임 상태 전이는
  server-authoritative 원칙을 따른다. 클라이언트가 이 책임을 임의로 가져가지 않는다.
- 클라이언트는 callable command로 변경을 요청하고, 허용된 Firebase 데이터를 읽어
  화면 상태로 변환한다. 접속 상태처럼 명시적으로 허용된 플랫폼 쓰기는 보안 규칙과
  기존 서비스 계약 안에서만 유지한다.
- 공개 데이터, 사용자별 비공개 데이터, 서버 전용 데이터의 경계를 보존한다.
- public API, 배포된 callable 이름, persistent data shape 또는 state-machine
  contract를 바꾸기 전에는 하위 호환성과 모든 소비자의 영향 범위를 확인한다.
- 생성 파일을 직접 수정하지 않는다. 생성 원본과 정해진 생성 절차를 사용한다.

## Working-tree safety

- 작업 시작 전에 branch, HEAD, staged/unstaged/untracked 상태를 확인하고 기존 사용자
  변경을 끝까지 보존한다.
- 사용자 변경을 임의로 stash, reset, checkout, restore하거나 정리하지 않는다.
- validation은 상태를 판정하고 evidence를 남기는 작업이다. 검증 도중 source를 자동
  수정하지 않는다.
- Git-ignored build/cache artifact는 도구 실행의 부산물일 수 있다. tracked 또는
  unignored mutation은 실행 전후를 비교하고 원인을 확인한다.
- 테스트를 삭제하거나 약화하거나 건너뛰어 통과 상태를 만들지 않는다.

## Validation workflow

아래 예시는 PowerShell, bash, zsh에서 같은 command와 argument를 나타내는 Project
CLI의 플랫폼 공통 raw 형식이다. 실제 실행 전에는 현재 execution environment가 SDK
launcher/cache에 필요한 권한과 외부 deadline을 제공하는지 확인하고,
[`PROJECT_CLI.md`](PROJECT_CLI.md)의 플랫폼별 실행 경로를 따른다. Windows에서 이
조건을 호출자가 직접 보장하지 못하면 guarded invocation을 사용한다.

관련 작업 중 빠른 피드백에는 다음 targeted suite를 사용한다.

```text
dart run :mosigame test session
dart run :mosigame test auth
```

작업 완료 판단 전에는 저장소 루트에서 FULL validation을 실행한다.

```text
dart run :mosigame validate --full
```

Targeted suite는 빠른 피드백 수단이며 FULL validation을 대체하지 않는다. `FAIL`은
완료가 아니다. `BLOCKED`는 코드 실패와 구분하여 원인과 미실행 범위를 보고한다.
보고에는 실제 command, 결과 status, exit code를 evidence로 남긴다. Project CLI의
공통 exit code는 성공 `0`, 검증/테스트 실패 `1`, 잘못된 입력 `2`, 환경 부족
`BLOCKED` `3`, CLI 내부 오류 `4`다.

## 공용 UI와 테마

AI와 개발자는 구현 전에 [`AI_UI_DESIGN_GUIDE.md`](AI_UI_DESIGN_GUIDE.md)를 읽는다. 이 문서가
현재 공용 버튼·모달·색상·폰트·모션의 실제 파일 위치와 재사용 순서를 설명한다.

- 로비 배경, 모달 표면, 기본 버튼, 경고 버튼처럼 용도가 같은 UI는 역할이 드러나는 이름으로
  공통 값을 참조한다. 색상은 `ColorScheme`, `PlatformColors`, `MosiColorTheme` 등 기존 테마에
  연결하고, 배경 스타일·버튼 모양·테두리·그림자 색상과 방향·번짐 등은 해당 테마 또는 공용
  위젯의 스타일 파라미터에서 관리한다. 같은 역할의 값은 한 곳에서 수정하면 이를 쓰는 모든
  화면에 반영되어야 한다. 현재 색이 같아도 서로 독립적으로 바뀌어야 하는 역할은 구분한다.
- 버튼이나 화면 스타일을 통일할 때는 `PlatformButton`, `MosiButton`, 공용 모달 프레임 등
  기존 위젯을 먼저 확인한다. 반복되는 모양과 동작은 공용 위젯으로 묶고 문구·아이콘·상태·
  콜백은 화면에서 전달한다. 화면별 차이가 필요하면 이름 있는 스타일 변형이나 파라미터로 표현한다.
- **하드코딩 금지.** 화면·위젯의 사용 위치에는 색상 코드나 숫자 스타일 값을 직접 적거나
  같은 값을 여러 곳에 복사하지 않는다. 기본값은 담당 테마 또는 공용 스타일 정의에서 관리한다.
  기존 테마, 스타일 변형, 파라미터로도 처리하기 어려워 하드코딩이 필요해 보이면 사유와 영향
  범위, 가능한 대안을 제시하고 적용 전에 사용자에게 어떻게 처리할지 묻는다. 사용자 결정 전에는
  해당 부분의 적용을 보류한다.
- 공통 스타일을 바꿨다면 정의 한 곳의 변경이 관련 화면에 반영되는지 확인한다. 버튼 그림자를
  바꾸는 경우에는 영향받는 로비와 모달의 버튼을 대표 사례로 확인한다.

### 새 UI와 디자인 변경의 구조화 계약

AI 또는 개발자가 새 UI를 추가하거나 기존 디자인을 변경할 때는 구현 전에 같은 역할의
기존 위젯·테마·애니메이션·Preview를 검색한다.

- 기존 공용 부품으로 처리할 수 있으면 새 화면 전용 구현을 만들지 않는다.
- 두 화면 이상에서 반복되는 모양이나 동작은 공용 위젯으로 추출하고, 문구·아이콘·상태·
  크기·색상·콜백은 파라미터로 전달한다. 화면별 복사본을 만들지 않는다.
- 새 위젯이 필요하면 기존 위젯을 감싸거나 명확한 스타일 변형으로 확장한다. 같은 입력·
  눌림·로딩·접근성 동작을 여러 위젯에서 다시 구현하지 않는다.
- 색상·그림자·치수·애니메이션 시간은 테마 또는 공용 스타일에 둔다. 색상 원본값의 동일성으로
  역할을 추측하지 말고 의미 기반 토큰을 직접 사용한다.
- 고정 일러스트의 픽셀 색상, 브랜드·국기 색상, 게임 고유 아트는 공용 UI 테마에서 분리한다.
  변환하지 않는 이유와 파일 경계를 기록한다.
- 공용화가 패키지 경계를 깨거나 거대한 만능 위젯을 만들 위험이 있으면 임의로 진행하지
  않고 영향 범위·대안·필요한 승인을 제시한다.
- 변경한 UI마다 실제 위젯을 재사용하는 Preview와 대표 상태 회귀 테스트를 추가한다. Preview가
  실제 화면과 다른 복제 구현이면 완료로 인정하지 않는다.
- 공용화·테마 변경 후 `MOSIGAME_SYSTEM_MAP.html`에 사용처와 데이터·패키지 경계를 갱신한다.

## UI Preview contract

UI 추가·변경 작업은 변경한 UI마다 `lib/preview/` 아래에 `main()`을 가진 독립 실행 파일을
함께 둔다. Preview는 실제 widget과 디자인·애니메이션·인터랙션을 재사용하고 Firebase,
Provider, repository와 platform 연동만 Mock 데이터나 adapter로 대체한다. Preview 코드가
운영 앱의 진입점이나 서비스 로직에 영향을 주어서는 안 된다.

작업 범위의 주요 상태와 인터랙션을 Preview 안에서 전환할 수 있어야 한다. 여러 UI를 바꾸면
UI마다 Preview 파일을 분리한다. 완료 보고에는 각 파일의 클릭 가능한 로컬 링크(지원하지
않으면 정확한 경로)와 다음 형식의 명령을 모두 나열한다.

```bash
flutter run -t lib/preview/<파일명>.dart
```

## Definition of Done

다음을 모두 만족해야 완료로 보고할 수 있다.

- 요청 범위가 구현되었다.
- 관련 테스트가 통과했다.
- Project CLI의 `validate --full`이 해당 플랫폼의 올바른 실행 경로로 통과했다.
- 기존 사용자 변경이 보존되었다.
- 예상하지 못한 tracked/unignored mutation이 없다.
- 변경 파일, 실행 명령, status와 exit code를 포함한 검증 evidence를 보고했다.

실기기, 외부 콘솔 또는 수동 UX 확인이 요구사항의 일부라면 그 결과도 필요하다.
실행하지 못한 검증을 통과했다고 표현하지 않는다.

## Stop and approval conditions

다음 상황에서는 임의로 범위를 넓히지 말고 근거, 영향, 선택지를 제시한 뒤 사용자
판단을 요청한다.

- 새로운 dependency가 필요하다.
- public API, persistent data contract 또는 중요한 state machine을 변경해야 한다.
- production Firebase/DB 접근, deploy 또는 migration이 필요하다.
- 기존 사용자 변경과 충돌한다.
- 중요한 architecture 또는 제품 결정이 필요하다.
- 현재 task 범위 밖의 수정이 필요하다.
- 같은 실패가 반복되어 안전한 다음 조치가 불분명하다.
- validation 환경이 `BLOCKED`다.
- 변경의 안전성을 판단할 근거가 부족하다.
