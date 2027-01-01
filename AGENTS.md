# Mosigame AI development guide

이 파일은 Mosigame에서 AI(Claude, Codex 등)와 개발자가 따르는 **유일한 규칙 문서**다. 구조, 화면,
데이터, 서버, 검증 규칙이 모두 여기 있다. 다른 문서는 절차나 배경을 설명할 뿐 규칙을 새로 정하지
않으며, 내용이 다르면 이 파일을 따른다. 규칙을 바꾸려면 새 문서를 만들지 말고 이 파일을 고친다.

현재 제품 상태는 [`CURRENT_PROJECT.md`](docs/CURRENT_PROJECT.md)에 있다. 문서와 코드가 다르면 현재
코드·테스트·설정을 먼저 조사하고 차이를 보고한다.

**가장 자주 어기는 다섯 가지**

1. 값을 화면이나 함수에 직접 적지 않는다. 이름이 있는 값을 쓴다(4절).
2. 새 파일을 만들기 전에 같은 역할의 파일을 찾는다. 옆에 `_v2`·`_new`·`_helper`·`_util`을 만들지 않는다(5절).
3. 화면은 그리기만 한다. 서버 호출은 service, 상태는 provider·controller가 맡는다(5절).
4. 게임 규칙과 승패는 서버가 정한다. 앱에서 같은 판정을 다시 만들지 않는다(7절).
5. 옮기기·이름 바꾸기·합치기는 요청받았을 때만 한다. 기능 작업에 구조 정리를 섞지 않는다.

## 1. 작업 시작

읽기 전용 질문·조사·검토는 브랜치를 바꾸지 않는다. 파일을 변경하는 새 작업은 다음 순서로
시작한다.

1. 요청에 담당자가 없으면 `hajun` 또는 `jinsung` 중 담당 개발자를 묻는다.
2. branch, HEAD, upstream, staged, unstaged, untracked 상태를 기록한다.
3. 기존 변경을 reset, restore, stash, 삭제, 자동 stage 또는 commit하지 않는다.
4. `origin/develop`과 원격 브랜치 목록을 fetch한다.
5. 확인된 담당자의 개발자 브랜치(`hajun` 또는 `jinsung`)에서 직접 진행한다. 별도 기능
   브랜치를 만들거나 기존 작업을 다른 브랜치로 옮기지 않는다. 현재 브랜치가 담당자
   브랜치가 아니거나 기존 변경과 겹치면 파일을 수정하기 전에 중단하고 보고한다.
6. 작업 범위와 완료 조건을 기록할 필요가 있으면 작업 문서·로그에 남긴다. GitHub Issue 생성은
   필수 절차가 아니다.

이 순서는 새 작업에 적용한다. 이미 진행 중인 브랜치와 미커밋 변경은 임의로 이름을 바꾸거나
옮기지 않는다. 새 작업은 별도 기능 브랜치 없이 확인된 `hajun` 또는 `jinsung`에서 계속한다.

예시:

```text
hajun (방퇴장오류수정 #123)
jinsung (로그인안내개선 #124)
```

## 2. 브랜치 역할과 병합 흐름

```text
hajun 또는 jinsung → TEST 검증 → develop → 스토어 배포 → main
```

| 브랜치 | 역할 | Firebase | 삭제 |
| --- | --- | --- | --- |
| `main` | App Store·Google Play에 실제 배포가 끝난 버전 | 운영 | 금지 |
| `develop` | 검증을 마치고 다음 스토어 등록을 기다리는 버전 | 운영 설정 | 금지 |
| `TEST` | 최신 develop 후보의 테스트 서버·실기기 검증 | TEST | 금지 |
| `hajun`, `jinsung` | 담당 작업과 개발자별 기능 통합 | TEST로 실행 | 금지 |

- 새 기능 브랜치는 만들지 않는다. 담당 개발자 브랜치에서 바로 작업한다.
- 담당 개발자 브랜치에서 작업 범위와 함께 [`MOSIGAME_SYSTEM_MAP.html`](docs/engineering/MOSIGAME_SYSTEM_MAP.html)을
  현재 코드에 맞게 갱신한다. 변경된 화면·기능 흐름·파일 위치·Functions·Firebase 데이터
  경계와 확인일을 반영한다.
- 담당 개발자 브랜치에서 여러 기능을 통합한 뒤 `TEST`에서 테스트 Firebase와 실기기를 검증한다.
- `TEST` 전용 설정을 `develop`에 가져오지 않는다. 검증 완료 후 같은 기능 커밋을 개발자
  브랜치에서 `develop`로 병합하는 방식을 우선한다.
- 사용자 컨펌 전에는 `develop` 병합과 운영 배포를 하지 않는다.
- 앱스토어·Google Play 배포 완료를 확인한 뒤에만 `develop`을 `main`에 반영한다.

## 3. 커밋·PR 형식

커밋 제목은 쉬운 한국어로 작성한다.

```text
수정: 방 퇴장 요청 중복 처리 문제 해결
기능추가: 게임 재접속 상태 안내 추가
기능개선: 로그인 오류 안내 개선
테스트추가: 퇴장 중복 요청 회귀 테스트 추가
문서수정: AI 개발 및 브랜치 운영 기준 통합
설정변경: Firebase CLI 기본 프로젝트를 TEST로 변경
코드정리: 게임 상태 변환 코드 정리
```

커밋 본문:

```text
핵심 변화:
- 가장 중요한 변경

기능:
- 사용자가 보게 되는 동작

기타 알아야 할 사항:
- 영향 범위, Firebase·배포 순서, 제한 또는 후속 작업

검증:
- 실제 실행 명령, PASS/FAIL/BLOCKED, exit code

관련 이슈(선택):
- #번호
```

PR은 담당 개발자 브랜치→`TEST` 검증, 검증 완료 담당 개발자 브랜치→`develop` 순서로 관리한다.
PR 본문에는 관련 이슈(있는 경우), 핵심 변화, 사용자 기능, Firebase 변경, 운영 Map HTML 갱신 내용,
검증 결과와 미확인 사항을 적는다.

## 4. 하드코딩 금지

색, 글자 크기, 모서리, 시간, 서버 지역, 제한시간을 쓰는 자리에 직접 적지 않는다. 먼저 아래 이름을 찾고,
없으면 표의 파일에 **역할 이름**을 붙여 더한다. `red2`·`text17`처럼 값을 옮겨 적은 이름은 만들지 않는다.

| 값 | 쓰는 이름 | 두는 곳 |
| --- | --- | --- |
| 앱 화면 색 | `context.platformColors`(primary·surface·text·danger 등) | `lib/platform/theme/platform_theme.dart` |
| 로비 색·치수 | `LobbyProtoStyle`, 영역별 `lobby_*_tokens.dart` | `lib/platform/theme/` |
| 로비 전환 시간 | `LobbyMotion`, 팝업은 `LobbyModalSpec` | `lib/platform/theme/` |
| 공용 부품 색 | `MosiColorTheme.of(context)` | `game_kit/lib/mosi_ui/mosi_design.dart` |
| 버튼·패널·모달 치수 | `MosiUiStyle`, `MosiModalStyle` | `game_kit/lib/mosi_ui/mosi_ui_style.dart` |
| 글자 역할 | `MosiTypography.of(context)` | `game_kit/lib/mosi_ui/mosi_design.dart` |
| 누름·등장·교체 시간 | `MosiMotion`, 화면 전환은 `MosiTransitions` | `game_kit/lib/mosi_ui/` |
| 게임 그림자 | `GameShadowColors`, 누르는 버튼은 `MosiPressShadow` | `game_kit/lib/core/theme/`, `mosi_ui/` |
| 게임 고유 색·시간 | `<게임>Colors`, `<게임>Timing` 등 | 그 게임의 `game_theme.dart`, `shared/models/` |
| 서버 지역·응답 한도(앱) | `FirebaseBackend`(`requestTimeout` 등) | `game_kit/lib/firebase/firebase_backend.dart` |
| 함수 지역(서버) | `FUNCTIONS_REGION`, `DATABASE_REGION` | `functions/src/common/regions.ts` |
| 시간 단위(서버) | `SECOND_MS`·`MINUTE_MS`·`HOUR_MS`·`DAY_MS`·`KST_OFFSET_MS` | `functions/src/common/time.ts` |
| 로그인·방 코드·명령 ID 검사(서버) | `requireUid`·`requireAuth`·`parseRoomCode`·`parseCommandId` | `functions/src/common/request-checks.ts` |
| 앱 문구 | `assets/l10n/app_*.arb`, 게임은 `game_copy.dart` | 네 언어(ko·en·zh-Hans·zh-Hant) 모두 |

- **이름을 찾을 때 색상값이 같은지로 고르지 않는다.** 지금 색이 같아도 따로 바뀌어야 하면 다른 이름이다.
- 한 파일에서만 쓰는 값은 그 파일 맨 위에 `const _shade = Color(...)`처럼 이름을 붙인다. 두 파일 이상이
  쓰면 표의 파일로 올린다.
- 테마를 따라 바꾸지 않는 색: 외부 브랜드 로고, 국기, 카드·캐릭터·표지 그림 안의 색, 게임 고유 보드와
  일러스트. 이런 색은 `platform_paints.dart`, `*_art.dart`, 게임의 색 파일에 두고 이유를 적는다.
- `MosiColors.resolve()`는 예전 호출부를 위한 다리다. 새 코드는 색상값으로 역할을 추측하지 않는다.
- 그래도 직접 적어야 할 것 같으면 이유·영향 범위·대안을 설명하고, 답을 받기 전까지 그 부분은 보류한다.

### 자동 검사

`flutter test`와 FULL, PR 검사가 아래 규칙을 함께 본다. 혼자 돌릴 때는 다음 명령을 쓴다.

```bash
dart run tool/check_code_rules.dart
```

- 새 파일에 색·글자 크기·모서리·시간을 직접 적으면 실패한다.
- 예전 코드에 남은 값은 `tool/code_rules/baseline.json`에 파일별 수로 적혀 있고, 그보다 늘면 실패한다.
  줄였으면 `--tighten`을 붙여 기준표도 줄인다. **기준표의 수를 손으로 늘리지 않는다.**
- 화면 폴더에서 서버를 직접 부르기, `SnackBar`, 다른 상태관리 패키지, 서버 파일에 지역·시간·로그인 검사를
  다시 적기는 한 번만 나와도 실패한다.

## 5. 어디에 넣나

**새 최상위 폴더·계층·상태관리 방식을 만들지 않는다.** 아래에 맞는 자리가 없으면 파일을 만들기 전에
멈추고, 필요한 이유와 후보 위치를 사용자에게 묻는다.

| 만들 것 | 위치 |
| --- | --- |
| 로그인·프로필·방·로비·상점·공지·앱 테마 | `lib/platform/<영역>/` |
| 게임 하나에서만 쓰는 화면·규칙 표시·소리 | `packages/game_<id>/lib/` |
| 두 게임 이상 또는 앱과 게임이 함께 쓰는 것 | `packages/game_kit/lib/` |
| 게임 등록 | [`lib/games/game_registry.dart`](lib/games/game_registry.dart) 한 곳 |
| 서버 함수 | `functions/src/<영역 또는 게임>/` |
| 앱 화면 Preview | `lib/preview/<기능>_preview.dart` |
| 앱 / 게임 / 서버 테스트 | `test/` / `packages/<패키지>/test/` / `functions/test/` |

의존 방향은 `앱(lib/) → game_<id> → game_kit` 한쪽뿐이다. 게임은 앱이나 다른 게임을, `game_kit`은 앱이나
게임을 import하지 않는다. `python3 tool/check_package_boundaries.py --max 0`이 검사한다. `lib/core/`,
`lib/firebase/`, `lib/games/<게임>/`은 없앤 옛 경로라 다시 만들지 않는다.

### 앱 (`lib/platform/<영역>/`)

| 폴더 | 넣는 것 | 넣지 않는 것 |
| --- | --- | --- |
| `models/` | 값, 서버 데이터 읽기·변환, 순수 판단 | 위젯, 네트워크 요청 |
| `services/` | Firebase·callable·저장소·기기 기능 호출 | 위젯, 화면 상태 |
| `providers/` | `ChangeNotifier` 상태와 service 연결 | 위젯 그리기 |
| `screens/` | 한 화면 전체 | DB·서버 함수 호출 |
| `widgets/` | 화면 조각 | DB·서버 함수 호출 |

- 화면이 직접 써도 되는 Firebase는 로그인한 사용자 확인과 로그아웃(`FirebaseBackend.auth`)뿐이다.
- 로비(`home/newgui/`)는 **prototype(그리기) → connector(연결)**로 나눈다. prototype과 `parts/`는 데이터와
  콜백을 바깥에서 받고, Firebase나 provider를 import하지 않는다. 함께 쓰는 값과 조각은 `newgui/common/`에 둔다.
- 방은 `home/room/`, 상점은 `home/store/`, 캐릭터·도전과제·기록은 `home/collection/`이 맡는다.
- 구매·해금은 `LobbyCollectionGateway` 같은 경계를 거친다. 화면이 소유권을 직접 쓰지 않는다.
- 태블릿은 로그인·구매 화면을 만들지 않는다. 결제는 휴대폰 참가자에게 보낸다.
- `gamelist`만 예전 이름인 단수형 `provider/`, `service/`를 쓴다. 새 영역은 복수형이다.

### 게임 (`packages/game_<id>/lib/`)

```text
game_<id>.dart                 앱에 등록하는 진입점
game_copy·theme·sounds.dart    문구 · 색 · 효과음
phone/phone_board.dart         휴대폰 흐름        tablet/tablet_board.dart   태블릿 흐름
{phone,tablet}/{screens,widgets,animations,providers,src}/
shared/models/                 서버 상태를 옮긴 불변 값, 제한시간과 연출 시간
shared/providers/              상태(컨트롤러 하나)와 수명
shared/services/               명령(쓰기) · 조회(읽기) · 변환
tutorial/                      튜토리얼
```

새 게임은 `packages/game_template`의 폴더 모양에 아래 공용 틀을 연결한다. 무거운 13과 마피아가 본보기다.
게임 폴더에는 규칙 값·무대·화면만 둔다. 순서는 [`NEW_GAME_GUIDE.md`](docs/engineering/NEW_GAME_GUIDE.md)를 따른다.

| 하는 일 | 공용 파일 (`packages/game_kit/lib/`) | 안 쓰면 생기는 일 |
| --- | --- | --- |
| 앱 등록 | `session/game_play_registration.dart` | 끊김 안내에서 나가지 못한다 |
| 구독·명령·다시 하기·시간 초과 | `session/game_play_session.dart`, `game_turn_timeout.dart` | 방이 사라져도 화면이 굳는다 |
| 서버 값 읽기, 정해진 시각에 바꾸기 | `session/game_play_values.dart`, `server_moment_builder.dart` | 기기마다 시점이 어긋난다 |
| 서버 시각 | `core/time/server_clock.dart` | 기기 시계가 틀리면 마감이 어긋난다 |
| 명령·조회 부모 | `services/game_command_service.dart`, `game_query_service.dart` | 중복 처리와 재시도가 빠진다 |
| 그림 접근 | `core/assets/game_image.dart`(`Assets....game`) | 그 화면만 그림이 깨진다 |
| 오류 문구 | `errors/`의 사용자 오류 문구 | 영어 원문이 사용자에게 보인다 |
| 휴대폰 바깥 틀·390폭 화면 | `phone/widgets/show_frame.dart`, `show_canvas.dart`, `show_header.dart` | 끊김·나가기를 다시 만든다 |
| 태블릿 바깥 틀·결과·이름표 | `tablet/widgets/show_frame.dart`, `show_menu.dart`, `table_sign.dart` | 〃 |
| 게임 중 메뉴 | `{phone,tablet}/widgets/game_menu.dart` | 게임마다 메뉴가 달라진다 |
| 연출 순서·내려다보는 좌표 | `tablet/scene_queue.dart`, `table_camera.dart` | 연출이 겹친다 |
| 캐릭터 표정 | `characters/character_mood.dart`, `character_mood_view.dart` | 표정이 게임마다 달라진다 |

- 상태는 컨트롤러 하나가 가진다. 위젯마다 RTDB를 따로 구독하지 않는다.
- 서버 상태와 화면 연출 상태를 섞지 않는다. 서버 제한시간과 연출 시간도 따로 둔다.
- 실제 화면 교체는 board의 화면 생성 함수나 단계 `switch`에서 한다. 단계가 바뀌어도 위젯의 key를 지켜
  애니메이션이 다시 시작되지 않게 한다.
- 폴더가 알려 주는 말을 파일명에 반복하지 않는다. `phone/widgets/top_bar.dart`가 맞고 `phone_top_bar.dart`는
  틀리다. 예외는 `phone_board.dart`, `tablet_board.dart`뿐이다.
- 공용 틀을 쓰지 않기로 했으면 그 이유를 파일 맨 위 주석에 남긴다.
- `game_yut`과 `game_russian_roulette`의 `src/` 구조는 예전 방식이다. 그 안에서만 유지하고 새 게임은 따라
  하지 않는다.

### 상태관리

앱은 `ChangeNotifier`를 생성자로 넘기고 `ListenableBuilder`로 듣는다. 게임은 Riverpod을 쓴다. 한 영역에
섞거나 다른 방식을 들이지 않는다. 한 화면만 아는 값은 그 위젯의 `State`가 가진다.

### 공용 패키지 (`packages/game_kit/lib/`)

`core·errors·firebase·localization`은 기반, `services·recovery·session·game_flow`는 게임 진행,
`mosi_ui`는 버튼·모달·글자·알림, `phone·tablet·shared`는 기기별/공통 게임 부품이다. 나머지 폴더
(`player_layouts·rulebook·tutorial·sound·characters·analytics·penalty·models`)는 이름 그대로다. 경로만 이어 주는
재수출 파일은 만들지 않고 실제 파일을 import한다.

### 더 키우지 않을 파일

`lib/platform/home/room/providers/room_provider.dart`와 `packages/game_kit/lib/tutorial/game_tutorial.dart`에는
새 기능을 붙이지 않는다. 옆에 역할 이름의 파일을 만들어 연결한다. 전체를 쪼개는 일은 따로 승인받는다.

### 다시 만들지 않을 것, 지우지 않을 것

- 옛 책 선반 로비, 옛 방 패널, 옛 프로필 설정 창, 옛 룰북 창, 옛 태블릿 게임 상세, 홀덤은 지웠다. 마피아는
  2026-12-30에 새로 만든 것이며 옛 코드를 가져오지 않는다.
- `phone_pay_request_dialog.dart`와 `game_purchase_gateway.dart`는 **결제를 붙일 때 쓸 준비 코드**다. 지우거나
  새로 만들지 말고 연결한다.

## 6. 화면과 디자인

1. 같은 역할의 위젯·모달·Preview를 먼저 찾는다. 기존 위젯에 파라미터나 이름 있는 변형을 더해 해결되면
   새로 만들지 않는다.
2. 두 화면 이상에서 쓸 모양이나 동작은 공용 위젯으로 만든다. 문구·아이콘·상태·콜백은 파라미터로 받는다.
3. 공용화가 게임 패키지 경계를 깨거나 만능 위젯을 만들게 되면 멈추고 범위와 대안을 설명한다.

| 만들 것 | 쓰는 것 |
| --- | --- |
| 앱 버튼 | `PlatformButton` → `MosiButton` → `MosiPressable`. `GestureDetector`로 버튼을 다시 만들지 않는다 |
| 게임 그림이 있는 버튼 | `MosiSurfaceButton`. 눌림·비활성·접근성은 `MosiPressable`에 맡긴다 |
| 확인·진행 팝업 | `showPlatformConfirmDialog`, `PlatformStatusCard` |
| 로비 팝업·아래 시트 | `showLobbyModal`, `LobbyModalCard`, `LobbySheetHandle`, `LobbySheetCloseButton` |
| 게임 모달 | `mosi_ui/mosi_game_modal.dart` + 게임별 `MosiGameModalTheme` |
| 잠깐 뜨는 알림 / 이어지는 알림 | `mosi_ui/mosi_alert.dart` / `mosi_connection_alert.dart` |
| 글 | `Text` 대신 `MosiText`(단어 단위 줄바꿈), 균형 줄은 `MosiBalancedText`, 닉네임·짧은 제목은 ‘…’ 대신 `MosiFitText` |
| 게임 룰북 | [`GAME_RULEBOOK_GUIDE.md`](docs/design/GAME_RULEBOOK_GUIDE.md) |

- 누르는 버튼의 그림자는 모양과 바탕에 상관없이 **오른쪽 아래 먹색 단단한 그림자**다. 못 누르거나 끝난
  상태는 그림자를 지운다. 색은 `MosiPressShadow.color`, 바탕이 투명한 버튼은 `MosiPressShadow`로 감싼다.
- 로비 팝업은 아래에서 올라온다. 모달에는 접근성 이름, 바깥을 눌러 닫히는지, SafeArea를 정한다.
- 움직임 줄이기 설정을 지킨다. `MosiMotion.of(context, duration)`을 쓴다.
- 새 화면은 `test/layout/`의 `sweepLayouts`에 넣는다. 기기 크기와 네 언어마다 그려 버튼이 글을 가리거나 글이 잘리면 실패한다.
- 기본·활성·비활성·로딩·오류, 네 언어의 긴 글, 휴대폰·태블릿을 확인한다. 한 글자나 짧은 단어만 다음
  줄에 남지 않게 한다([`KOREAN_LINE_BREAK.md`](docs/design/KOREAN_LINE_BREAK.md)).
- 화면 흐름, 공용 위젯, 파일 위치, 함수, 데이터가 바뀌면 담당 브랜치에서
  [`MOSIGAME_SYSTEM_MAP.html`](docs/engineering/MOSIGAME_SYSTEM_MAP.html)과 확인일을 고친다.

### UI Preview 계약

UI를 추가하거나 시각·동작을 변경하는 작업은 변경한 UI마다 앱 전체와 독립적으로 실행 가능한
Preview entrypoint를 함께 제공한다.

- 저장소 루트의 `lib/preview/<기능명>_preview.dart`에 두고 각 파일에 `main()`을 포함한다.
- 실제 앱과 같은 widget·디자인 값·애니메이션·인터랙션을 재사용한다. Preview용으로 UI를
  복제해 실제 화면과 달라지게 만들지 않는다.
- Firebase, Provider, repository, platform channel 등 외부 의존성은 Preview 안의 Mock·fixture·
  adapter로 대체한다. Preview 코드는 운영 앱 진입점과 서비스 로직에서 import하지 않는다.
- 기본·로딩·빈 값·오류·활성·비활성처럼 작업 범위에 필요한 상태와 탭·버튼·전환 등 주요
  인터랙션을 화면에서 바꿔 확인할 수 있게 한다.
- 여러 UI를 작업했으면 한 파일에 모으지 않고 UI별 Preview 파일을 각각 만든다.
- 완료 보고에는 Preview 파일의 클릭 가능한 로컬 링크(지원하지 않으면 정확한 경로)와 실행
  명령을 UI별로 빠짐없이 각각 나열한다.

```bash
flutter run -t lib/preview/<기능명>_preview.dart
```

Preview를 만들 수 없거나 실제 UI와 같은 결과를 유지할 수 없으면 완료로 숨기지 말고 원인과
대체 확인 방법을 보고한다. UI 변경이 없는 작업에는 Preview 파일을 억지로 추가하지 않는다.

## 7. 데이터와 서버

Mosigame은 Flutter 앱과 Firebase Functions(Node.js 22)가 함께 동작한다. 게임 규칙, 턴, 승패, 비공개
정보와 중요한 상태 전이는 서버가 정한다. 앱은 callable로 요청하고 허용된 상태를 읽어 화면으로 바꾼다.

### 게임 데이터

```text
rooms/{roomCode}/game/public           방 참가자 모두가 읽는다
rooms/{roomCode}/game/private/{uid}    본인만 읽는다
rooms/{roomCode}/game/server           서버만 읽고 쓴다
```

- 앱이 `game/`을 직접 쓰지 않는다. 덱·정답은 `server`, 손패·역할은 `private/{uid}`에 둔다.
- 서버 데이터는 mapper에서 한 번만 불변 값으로 바꾼다. 화면에서 Map을 직접 꺼내지 않는다.
- 새 경로를 만들면 `database.rules.json`이나 `firestore.rules`를 같은 작업에서 고친다.
- RTDB는 빈 배열을 지운다. 읽을 때 빈 배열로 되돌린다.

### 서버 함수 (`functions/src/`)

| 폴더 | 역할 |
| --- | --- |
| `auth/`, `room/` | 계정·온보딩 / 방·접속·정리 |
| `<게임>/` | 게임별 규칙과 명령 |
| `common/`, `game-interruption/` | 공통 검사·시작·다시 하기 / 끊김·명령 중복 방지 |
| `progress/`, `notifications/`, `operations/` | 기록·판 수·도전과제 / 푸시 / 운영페이지 |

- 규칙은 Firebase를 모르는 함수(`game.ts`, `rules.ts`)에, 로그인·방·권한 확인은 callable 파일에 둔다.
- 새 게임의 시작·종료·나가기와 권한 검사는 `common/room-game-callables.ts`의 `defineRoomGame`을 쓴다.
- callable은 로그인 → 방·세션 → 현재 단계 → 입력값 순서로 확인하고, 트랜잭션 안에서 최신 상태를 다시 본다.
- 게임 상태는 `runGameCommandTransaction` 안에서 바꾸고 `commandId`로 중복을 막는다. 앱의
  `retryTransientFailure: true`는 이 처리가 있는 명령에만 쓴다.
- 새 게임 명령은 `index.ts`와 `game-commands.ts` **양쪽**에 넣는다. 새 앱은 게임마다 하나인
  `game_<id>_command`만 부르고, 옛 함수는 예전 앱을 위해 남긴다.
- 배포된 함수 이름은 바꾸거나 지우지 않는다. 함수를 더하거나 빼면
  [`cloud-functions.tsv`](docs/engineering/cloud-functions.tsv)와
  [`CLOUD_FUNCTIONS.md`](docs/engineering/CLOUD_FUNCTIONS.md)를 고친다.
- 비공개 정보와 서버 상태를 로그에 남기지 않는다.

## 8. 함께 고쳐야 하는 곳

하나만 고치면 오른쪽 검사가 실패한다. 검사를 지우거나 느슨하게 하지 않는다.

| 바꿀 때 | 함께 고칠 곳 | 검사 |
| --- | --- | --- |
| 캐릭터 | 앱 캐릭터 목록 · `common/collectible-characters.ts` · DB 규칙 | `character-parity.test.mjs` |
| 도전과제 | 앱 `collection/` · 서버 `progress/challenges.ts` | `challenge-parity.test.mjs` |
| 통계를 세는 게임 | 앱 `UsageTelemetry.games` · 서버 `operations/usage.ts` · 운영페이지 이름표 | `usage-game-parity.test.mjs` |
| 게임 명령 | 앱 명령 service · `index.ts` · `game-commands.ts` · `GameCallableRouter` | `game-commands.test.mjs` |

`lib/gen/`, `lib/generated/`, `packages/*/lib/gen/`은 생성 파일이다. 원본을 고치고
`dart run build_runner build`로 다시 만든다.

**그림·소리·글꼴**: 앱 전용은 `assets/`, 게임 전용은 `packages/game_<id>/assets/`, 함께 쓰면
`packages/game_kit/assets/`에 둔다.

- 그림은 WebP, 단순한 아이콘은 SVG다. 화면에 보이는 크기의 3배를 넘기지 않는다.
- 긴 음악은 AAC 128kbps(`.m4a`), 짧은 효과음은 mp3다. `wav`는 넣지 않는다.
- 경로를 글자로 적지 말고 생성된 이름을 쓴다. 안 쓰는 파일은 지우되, 캐릭터·결과 그림·윷 이름처럼
  이름을 조합해 부르는 파일은 앞부분으로도 찾아본 뒤 지운다.

**웹 페이지는 다른 저장소에 있다.** 아래 두 저장소는 `main`에 푸시하면 바로 공개되므로 승인 없이 하지 않는다.
작업 전에 GitHub `main`을 받아 비교한다.

| 페이지 | 원본 |
| --- | --- |
| 홈페이지 | `WarmhanDongne/Mosigae_HomePage` |
| 운영페이지 | `WarmhanDongne/Mosigame_Management` |
| 개인정보·계정 삭제 안내, 이메일 로그인 | 이 저장소 `public/` (Firebase Hosting 배포) |

`public/operations/`는 예전 디자인의 복사본이라 운영페이지 작업에 쓰지 않는다. 운영페이지는 서버 함수와
Firestore를 직접 쓰므로 입력·출력이나 규칙을 바꾸면 함께 확인한다.

## 9. Firebase 환경과 배포 안전

생략하면 TEST에 연결한다. release 빌드는 모드를 꼭 적어야 하고, 빠지면 빌드가 멈춘다.

```text
server  운영 Firebase. 스토어 후보와 승인된 운영 확인에서만 직접 적는다.
test    TEST Firebase. 기본값이다.
local   로컬 Emulator Suite. debug 빌드만 허용한다.
```

```bash
flutter run
flutter run --dart-define=MOSIGAME_BACKEND=local
```

`.firebaserc`의 CLI 기본 프로젝트는 TEST다. 운영은 반드시 `mosigame-production` 별칭이나
고정 project ID를 명시하고 사용자에게 정확한 함수·rules·시간·영향을 승인받은 뒤 실행한다.

테스트 Functions 전체 후보:

```bash
npm --prefix functions run deploy:test -- --project=ban-pick-simulator
```

운영 배포에서 프로젝트를 생략하거나 `--only functions`로 전체 함수를 임의 배포하지 않는다.
변경 함수만 명시하고 앱·기존 함수의 양방향 호환성과 TEST 실기기 결과를 먼저 확인한다.
production RTDB 조회·서버 로그는 각각
[`FIREBASE_MCP.md`](docs/operations/FIREBASE_MCP.md)와
[`FIREBASE_SERVER_LOGS.md`](docs/operations/FIREBASE_SERVER_LOGS.md)의 읽기 전용 절차를 따른다.

## 10. 검증과 완료

실행 전 플랫폼 경로는 [`PROJECT_CLI.md`](docs/engineering/PROJECT_CLI.md)를 확인한다.

```text
dart run :mosigame test session
dart run :mosigame test auth
dart run :mosigame validate --full
```

- 기능 구현·버그 수정에는 [`Mosigame Implement and Validate`](.agents/skills/mosigame-implement-and-validate/SKILL.md)
  Skill을 쓴다. 질문, 조사, 계획, 독립 검토, 문서·Git 전용 작업에는 쓰지 않는다.
- 관련 검사는 작업 중 빠른 확인용이며 FULL을 대신하지 않는다. 관련 검사가 통과하면 FULL 실행 승인을
  요청하고, 승인 후 macOS/Linux raw 명령이나 Windows guarded 명령으로 한 번 실행한다.
- 테스트를 지우거나 느슨하게 하거나 건너뛰어 통과시키지 않는다. 검증 중에 소스를 자동으로 고치지 않는다.
- 실행한 명령, 결과, exit code, 실행 전후 working tree와 하지 못한 검증을 보고한다. 종료 코드는 성공 `0`,
  실패 `1`, 잘못된 입력 `2`, 환경 부족 `BLOCKED` `3`, CLI 오류 `4`다.
- `FAIL`이나 `BLOCKED`를 완료라고 하지 않는다. 실기기 확인이 필요한데 못 했으면 그대로 적는다.

**끝내기 전 확인**

- [ ] 새 파일이 5절의 위치에 있고, 같은 역할의 파일을 먼저 찾았다
- [ ] `dart run tool/check_code_rules.dart`와 `python3 tool/check_package_boundaries.py --max 0`이 통과했다
- [ ] 8절에서 함께 고쳐야 할 곳을 모두 고쳤다
- [ ] 화면을 바꿨으면 Preview와 테스트가 있고, 시스템 맵을 고쳤다
- [ ] 기존 사용자 변경을 그대로 두었다

## 11. 멈추고 물어볼 것

근거, 영향, 선택지를 적고 사용자의 답을 기다린다.

- 새 dependency, 새 폴더·계층·상태관리 방식, 중요한 구조나 제품 결정
- 배포된 callable 이름, public API, 저장된 데이터 모양, 상태 전이 변경
- 운영 Firebase 접근, 배포, migration, 게임 공개 상태 변경
- 기존 사용자 변경과의 충돌, 요청 범위 밖 수정
- 하드코딩이 꼭 필요해 보이는 경우
- 같은 실패가 반복되거나 검증 환경이 `BLOCKED`인 경우

## 12. 필요한 문서만 읽기

모든 문서를 미리 읽지 않는다. 아래는 절차와 배경이며 규칙은 이 파일에 있다.

| 작업 | 문서 |
| --- | --- |
| 현재 제품·공개 계획 | [`CURRENT_PROJECT.md`](docs/CURRENT_PROJECT.md) |
| 구조의 배경·방향·카탈로그 | [`ARCHITECTURE.md`](docs/engineering/ARCHITECTURE.md) |
| 새 게임 | [`NEW_GAME_GUIDE.md`](docs/engineering/NEW_GAME_GUIDE.md), `packages/game_template/` |
| 게임 룰북·조작 안내 | [`GAME_RULEBOOK_GUIDE.md`](docs/design/GAME_RULEBOOK_GUIDE.md) |
| Cloud Functions 목록·배포 | [`CLOUD_FUNCTIONS.md`](docs/engineering/CLOUD_FUNCTIONS.md) |
| 개발환경·TEST/local 실행 | [`DEVELOPMENT_GUIDE.md`](docs/development/DEVELOPMENT_GUIDE.md) |
| 테스트·스토어·Firebase 운영 | [`TEST_AND_RELEASE_GUIDE.md`](docs/operations/TEST_AND_RELEASE_GUIDE.md) |
| 현재 작업 | [`TASKS.md`](docs/planning/TASKS.md)와 해당 task 상세 |

날짜가 붙은 planning/operations 문서와 월별 log는 과거 근거다. 현재 구현 설명으로 쓰지 않는다. 전체 분류는
[`docs/README.md`](docs/README.md)에 있다.
