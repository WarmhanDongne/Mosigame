# Mosigame 현재 프로젝트 기준

확인 기준: 2026-11-18, `develop`·`jinsung` 기준 HEAD `cb13e579`. 이 문서는 코드에 등록된
기능과 사용자가 확정한 공개 계획을 구분합니다. 운영 Firebase의 실제 배포·활성 상태를
조회했다는 뜻은 아닙니다.

## 제품과 버전

| 항목 | 현재 기준 |
| --- | --- |
| 앱 버전 | `1.0.1+9` (`pubspec.yaml`) |
| Flutter CI | `3.47.5` |
| Node.js | major 22 |
| Java CI | 17 |
| 운영 앱 | Android·iOS Flutter 앱 하나 |
| 게임 서버 | Firebase Functions, 서버 권위형 |

## 게임 상태

`GameRegistry` 등록은 코드가 앱에 포함됐다는 뜻이고, 사용자 공개는 Firestore 카탈로그,
TEST 실기기 검증과 스토어 배포까지 끝나야 합니다.

| gameId | 패키지 | 제품 계획 |
| --- | --- | --- |
| `liars_poker` | `game_liars_poker` | 공개 예정 |
| `final_call` | `game_final_call` | 공개 예정 |
| `yut` | `game_yut` | 공개 예정 |
| `strategy_yut` | `game_yut` | 공개 예정 |
| `russian_roulette` | `game_russian_roulette` | 공개 예정 |
| `eleven` | `game_eleven` | 공개 계획 미정 |
| `heavy_thirteen` | `game_heavy_thirteen` | 2026-12-30 추가. 누구나 하는 무료 게임. TEST 배포·등록 완료, 운영 전 |
| `mafia` | `game_mafia` | 2026-12-30 새 디자인으로 다시 추가. 누구나 하는 무료 게임. TEST 배포·등록 완료, 운영 전 |

보류 게임도 registry·Functions·테스트에 존재할 수 있습니다. 보류는 코드를 삭제한다는 뜻이
아니며 운영 `enabled`를 임의로 바꾸면 안 됩니다.

텍사스 홀덤(`holdem`)은 2026-12-26 사용자 결정으로 서비스에서 뺐습니다. 앱 패키지, 서버 함수, 그림·소리,
테스트를 모두 지웠고 TEST와 운영 Firebase에서도 삭제했습니다. 다시 넣을 계획이 없습니다. 과거 코드는 git의 `b405a419`에 있습니다.

마피아(`mafia`)도 같은 날 함께 지웠지만, 2026-12-30 사용자 결정으로 새 디자인과 새 규칙으로 처음부터 다시 만들었습니다.
예전 코드는 쓰지 않으며, 예전 밤 음악만 배경음악으로 이어 씁니다.

전략 윷놀이 에디션(`strategy_yut_edition`)도 같은 날 사용자 결정으로 앱·서버 코드, 그림, 테스트, 윷놀이 3종 묶음 상품
원본에서 지웠습니다. TEST 함수에는 2026-12-28에 반영했고, TEST의 게임 목록·묶음 상품 문서와 운영 Firebase에는 아직
반영하지 않았습니다. 과거 코드는 git의 `dec9fdc9`에 있습니다.

## workspace 패키지

현재 workspace는 9개입니다.

```text
game_kit
game_template
game_liars_poker
game_final_call
game_yut
game_russian_roulette
game_eleven
game_heavy_thirteen
game_mafia
```

`game_template`은 복사용이며 앱 dependency가 아닙니다. 나머지 게임 패키지는 앱 바이너리에
코드와 에셋을 함께 넣습니다. 모든 현재 게임의 `requiredAssetVersion`은 0이며 런타임 게임
다운로드는 활성 정책이 아닙니다.

## 앱 registry

`lib/games/game_registry.dart`는 5개 구현 패키지에서 6개 catalog ID를 등록합니다.

```text
LiarsPokerGame
FinalCallGame
YutGame
StrategyYutGame
RussianRouletteGame
ElevenGame
```

## Cloud Functions

정확한 현재 export source of truth는 `functions/src/index.ts`입니다.

- 통합 전 `cb13e579` export: 93개
- 2026-11-18 `jinsung` 통합 후보 export: 99개
- 추가 후보: 공지 1개, 운영 알림 발송 1개, push device 2개, 게임 push trigger 2개
- 실제 운영 배포 개수와 revision: 별도 승인된 metadata 조회 없이는 미확정

문서에 적힌 과거 67·69·79·81개 수치를 현재 배포 수로 사용하지 않습니다.

## Firebase 환경

| 모드 | 용도 | 선택 방법 |
| --- | --- | --- |
| `test` | TEST Firebase 실기기·통합 검증 | 기본값. release 빌드에서는 `--dart-define=MOSIGAME_BACKEND=test` |
| `server` | 운영 Firebase | `--dart-define=MOSIGAME_BACKEND=server` |
| `local` | 로컬 Emulator Suite | `--dart-define=MOSIGAME_BACKEND=local` |

release 빌드에서 모드를 생략하면 Android·iOS 빌드가 멈춥니다.
Firebase CLI 기본 프로젝트는 TEST이고 운영은 `mosigame-production`을 명시해야 합니다.
운영 접근·배포·migration·카탈로그 활성화는 각각 사용자 승인이 필요합니다.

## 브랜치 흐름

```text
hajun 또는 jinsung → TEST 검증 → develop → 스토어 배포 → main
```

- `main`: 실제 스토어 배포 완료
- `develop`: 다음 스토어 등록 대기
- `TEST`: TEST Firebase·실기기 검증
- `hajun`, `jinsung`: 담당 작업을 직접 진행하는 개발자별 통합 브랜치

새 기능 브랜치는 만들지 않습니다. 상세 규칙과 커밋 형식은 루트 `AGENTS.md`가 소유합니다.
