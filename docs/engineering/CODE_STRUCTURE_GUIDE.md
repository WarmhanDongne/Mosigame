# Mosigame 코드 구조 기준

Claude, Codex 등 AI와 개발자가 **새 파일을 만들거나 코드를 옮기기 전에 반드시 읽는 문서**다.
목적은 하나다. 이미 있는 구조를 그대로 쓰고, 작업마다 다른 구조를 새로 만들지 않는다.

확인 기준: 2026-12-26, `jinsung_NewGUI`의 `b405a419`에 마피아·홀덤 삭제를 더한 상태. 이 문서와 코드가 다르면 코드를 먼저
조사하고 차이를 보고한다. 책임과 데이터 경계의 배경은 [`ARCHITECTURE.md`](ARCHITECTURE.md),
색·버튼·모달은 [`AI_UI_DESIGN_GUIDE.md`](AI_UI_DESIGN_GUIDE.md)를 따른다.

## 1. 먼저 지킬 것 다섯 가지

1. **새 최상위 폴더·새 계층·새 상태관리 방식을 만들지 않는다.** 아래 표에 맞는 자리가 없으면
   파일을 만들기 전에 멈추고, 필요한 이유와 넣을 후보 위치를 사용자에게 묻는다.
2. **같은 역할의 파일을 먼저 찾는다.** 있으면 그 파일을 고치고, `_v2`·`_new`·`_helper`·`_util`
   같은 이름으로 옆에 하나 더 만들지 않는다.
3. **옮기기·이름 바꾸기·합치기는 요청받았을 때만 한다.** 기능 작업에 구조 정리를 섞지 않는다.
4. **화면은 그리기만 한다.** 서버 호출과 구독은 service, 상태는 provider·controller가 맡는다.
5. **게임 규칙과 승패는 서버가 정한다.** 앱에서 같은 판정을 다시 만들지 않는다.

## 2. 어디에 넣나

| 만들 것 | 위치 |
| --- | --- |
| 로그인·프로필·방·로비·상점·공지·앱 테마 | `lib/platform/<영역>/` |
| 게임 하나에서만 쓰는 화면·규칙 표시·소리 | `packages/game_<id>/lib/` |
| 두 게임 이상 또는 앱과 게임이 함께 쓰는 것 | `packages/game_kit/lib/` |
| 게임 등록 | [`lib/games/game_registry.dart`](../../lib/games/game_registry.dart) 한 곳 |
| 서버 함수 | `functions/src/<영역 또는 게임>/` |
| 앱 화면 Preview | `lib/preview/<기능>_preview.dart` |
| 앱 테스트 / 게임 테스트 / 서버 테스트 | `test/` / `packages/<패키지>/test/` / `functions/test/` |

의존 방향은 한쪽뿐이다. `python3 tool/check_package_boundaries.py --max 0`이 검사한다.

```text
앱(lib/) ──▶ game_<id> ──▶ game_kit
   └──────────────────────────▲
```

- 게임 패키지는 앱이나 다른 게임을 import하지 않는다. `game_kit`은 앱이나 게임을 import하지 않는다.
- `lib/core/`, `lib/firebase/`, `lib/games/<게임>/`은 없앤 옛 경로다. 다시 만들지 않는다.

## 3. 앱 플랫폼 (`lib/platform/`)

영역 폴더는 `analytics announcements auth home localization notifications profile sound startup
theme update widgets`다. 영역 안은 필요한 것만 아래 이름으로 나눈다.

| 폴더 | 넣는 것 | 넣지 않는 것 |
| --- | --- | --- |
| `models/` | 값, 서버 데이터 읽기·변환, 순수 판단 | 위젯, 네트워크 요청 |
| `services/` | Firebase·callable·저장소·기기 기능 호출 | 위젯, 화면 상태 |
| `providers/` | `ChangeNotifier` 상태와 service 연결 | 위젯 그리기 |
| `screens/` | 한 화면 전체 | DB·서버 함수 호출 |
| `widgets/` | 화면 조각 | DB·서버 함수 호출 |

화면이 직접 써도 되는 Firebase는 로그인한 사용자 확인과 로그아웃(`FirebaseBackend.auth`)뿐이다.
`gamelist`는 예전 이름인 단수형 `provider/`, `service/`를 쓴다. 새 영역은 복수형을 쓴다.

### 로비 (`lib/platform/home/`)

| 위치 | 역할 |
| --- | --- |
| `newgui/common/` | 휴대폰·태블릿 로비가 함께 쓰는 화면 값(`lobby_models`), 문구, 공용 조각 |
| `newgui/{phone,tablet}/*_prototype.dart` | 화면 그리기. 데이터와 콜백은 모두 바깥에서 받는다 |
| `newgui/{phone,tablet}/*_connector.dart` | provider 값을 화면 값으로 바꾸고 콜백을 실제 동작에 연결 |
| `newgui/{phone,tablet}/parts/` | 위 화면을 나눈 조각 |
| `room/` | 방 생성·입장·퇴장·복구 상태와 서버 명령 |
| `gamelist/` | 게임 목록 |
| `store/` | 상점 상품과 구매 경계 |
| `collection/` | 캐릭터·도전과제·플레이 기록 |
| `phone/`, `tablet/` | 앱 진입 화면, 게임 실행, 재접속 안내 |

- 새 로비 화면은 **prototype(그리기) → connector(연결)** 순서로 나눈다. prototype에서 Firebase나
  provider를 import하면 Preview와 테스트가 실제 서버를 필요로 하게 된다.
- 구매·해금은 `LobbyCollectionGateway` 같은 경계를 거친다. 화면이 소유권을 직접 쓰지 않는다.
- 태블릿은 로그인·구매 화면을 만들지 않는다. 결제는 휴대폰 참가자에게 보낸다.

### 상태관리

- **앱 플랫폼**: `ChangeNotifier`를 생성자로 넘기고 화면은 `ListenableBuilder`나 listener로 듣는다.
- **게임 패키지**: Riverpod. `shared/providers/session_provider.dart`가 컨트롤러를 만들고 정리한다.
- 두 방식을 한 영역에 섞거나 Bloc·GetX 같은 다른 방식을 들이지 않는다.
- 애니메이션 재생 여부처럼 한 화면만 아는 값은 그 위젯의 `State`가 가진다.

## 4. 게임 패키지 (`packages/game_<id>/lib/`)

새 게임은 `packages/game_template`을 복사해서 시작한다. 순서는
[`NEW_GAME_GUIDE.md`](NEW_GAME_GUIDE.md), 공용 기반 채택 규칙은
[`GAME_KIT_ADOPTION.md`](GAME_KIT_ADOPTION.md)를 따른다.

```text
game_<id>.dart                 앱에 등록하는 진입점
game_copy·theme·sounds.dart    문구 · 색 · 효과음
phone/phone_board.dart         휴대폰 흐름        tablet/tablet_board.dart   태블릿 흐름
{phone,tablet}/{screens,widgets,animations,providers,src}/
shared/models/                 서버 상태를 옮긴 불변 값
shared/providers/              game_controller(상태) · session_provider(수명)
shared/services/               command_service(쓰기) · query_service(읽기) · *_state_mapper(변환)
tutorial/                      튜토리얼
```

- 상태는 `GameSessionController`를 상속한 컨트롤러 하나가 가진다. 위젯마다 RTDB를 따로 구독하지 않는다.
- 쓰기는 `GameCommandService`, 읽기는 `GameQueryService`를 상속한다. 화면에서 callable을 직접 부르지 않는다.
- 폴더가 알려 주는 말을 파일명에 반복하지 않는다. `phone/widgets/top_bar.dart`가 맞고
  `phone/widgets/phone_top_bar.dart`는 틀리다. 예외는 `phone_board.dart`, `tablet_board.dart`뿐이다.
- `game_yut`과 `game_russian_roulette`는 먼저 만들어져 `src/` 구조를 쓴다. 두 패키지 안에서는 그
  구조를 유지하고, **새 게임이 따라 하지 않는다.**

## 5. 공용 패키지 (`packages/game_kit/lib/`)

| 폴더 | 넣는 것 |
| --- | --- |
| `core/`, `errors/`, `firebase/`, `localization/` | 기기·시각·오류·Firebase 연결·언어 기반 |
| `services/` | 게임 명령·조회의 공통 부모, 서버 함수 고르기(`GameCallableRouter`) |
| `recovery/` | 게임 세션, 재접속, 끊김 처리 |
| `game_flow/` | 게임 단계와 연출 시간 |
| `mosi_ui/` | 버튼·모달·글자·움직임 공용 부품 |
| `phone/`, `tablet/`, `shared/` | 기기별 / 양쪽이 함께 쓰는 게임 화면 부품 |
| `models/` | 앱이 게임에 넘겨 주는 방 정보(`game_room_context.dart`) |
| `penalty/` | 라이어스 포커의 벌칙 룰렛 그림과 움직임(`roulette.dart`) |
| `player_layouts/`, `rulebook/`, `tutorial/`, `sound/`, `characters/`, `analytics/` | 이름 그대로 |

`widgets/`와 `core/error`, `core/sound`, `session/`, `game_flow/`의 일부 파일은 **옛 import를 위한
한 줄짜리 export**다. 새 코드는 export가 가리키는 실제 파일을 import하고, 새 구현을 이 폴더에 넣지 않는다.

## 6. 서버 (`functions/src/`)

| 폴더 | 역할 |
| --- | --- |
| `auth/`, `room/` | 계정·온보딩 / 방·접속·정리 |
| `<게임>/` | 게임별 규칙과 명령 |
| `common/`, `game-interruption/` | 게임 공통 검사·시작·다시 하기 / 끊김·명령 중복 방지 |
| `progress/`, `notifications/`, `operations/` | 기록·판 수·도전과제 / 푸시 / 운영페이지 |

- 규칙은 Firebase를 모르는 함수(`game.ts`, `rules.ts`)에, 로그인·방·권한 확인은 callable 파일에 둔다.
- 게임 상태를 바꾸는 명령은 `runGameCommandTransaction` 안에서 바꾸고 `commandId`로 중복을 막는다.
- 새 게임 명령은 [`index.ts`](../../functions/src/index.ts)와
  [`game-commands.ts`](../../functions/src/game-commands.ts) **양쪽**에 넣는다. 새 앱은 게임마다 하나인
  `game_<id>_command`만 부르고, 옛 함수는 예전 앱을 위해 남긴다.
- 배포된 함수 이름은 바꾸거나 지우지 않는다. 게임을 서비스에서 빼기로 사용자가 정한 때만 예외이며,
  그때도 Firebase 삭제는 함수 목록과 영향을 보여 주고 따로 승인받는다. 함수를 더하거나 빼면
  [`cloud-functions.tsv`](cloud-functions.tsv)와 [`CLOUD_FUNCTIONS.md`](CLOUD_FUNCTIONS.md)를 고친다.
- 데이터는 `game/public`(모두) · `game/private/{uid}`(본인) · `game/server`(서버만)로 나눈다.
  새 경로를 만들면 `database.rules.json`이나 `firestore.rules`를 같은 작업에서 고친다.

## 7. 여러 곳을 함께 고쳐야 하는 것

하나만 고치면 오른쪽 검사가 실패한다. 검사를 지우거나 느슨하게 하지 않는다.

| 바꿀 때 | 함께 고칠 곳 | 검사 |
| --- | --- | --- |
| 캐릭터 | 앱 캐릭터 목록 · 서버 목록 · DB 규칙 | `character-parity.test.mjs` |
| 도전과제 | 앱 `collection/` · 서버 `progress/challenges.ts` | `challenge-parity.test.mjs` |
| 통계를 세는 게임 | 앱 `UsageTelemetry.games` · 서버 `operations/usage.ts` · 운영페이지 이름표 | `usage-game-parity.test.mjs` |
| 게임 명령 | 앱 command service · `index.ts` · `game-commands.ts` | `game-commands.test.mjs` |

앱 문구는 `assets/l10n/app_*.arb`의 네 언어를 함께 고친다.
`lib/gen/`, `lib/generated/`, `packages/*/lib/gen/`은 생성 파일이다. 원본을 고치고 다시 생성한다.

### 그림·소리·글꼴

| 만들 것 | 위치 |
| --- | --- |
| 로비·상점·로그인처럼 앱 화면에서만 쓰는 것 | `assets/{images,sounds,fonts}/` |
| 게임 하나에서만 쓰는 것 | `packages/game_<id>/assets/` |
| 두 게임 이상 또는 앱과 게임이 함께 쓰는 것 | `packages/game_kit/assets/` |

- **그림**은 WebP, 단순한 아이콘은 SVG로 넣는다. PNG·JPG를 새로 넣지 않는다. 화면에 보이는 크기의
  3배를 넘는 원본은 줄여서 넣는다.
- **긴 음악**은 AAC 128kbps(`.m4a`), 짧은 효과음은 mp3로 넣는다. 무압축 `wav`는 넣지 않는다.
- 코드에서는 경로를 글자로 적지 말고 생성된 `gen/assets.gen.dart`의 이름을 쓴다. 새 폴더는 그 패키지의
  `pubspec.yaml`에 적고 `dart run build_runner build`로 다시 생성한다.
- 안 쓰는 파일은 남기지 않는다. 다만 캐릭터·휴대폰 결과 그림·윷 이름처럼 **이름을 조합해 부르는 파일**은
  검색에 안 나오므로, 지우기 전에 파일명 앞부분으로도 찾는다. 윷놀이 표지 원본은 생성 코드의 원본이라 남긴다.

## 8. 웹 페이지는 다른 저장소에 있다

| 페이지 | 원본 | 반영 방식 |
| --- | --- | --- |
| [홈페이지](https://warmhandongne.github.io/Mosigae_HomePage/) | `WarmhanDongne/Mosigae_HomePage` | `main`에 푸시하면 바로 공개 |
| [운영페이지](https://warmhandongne.github.io/Mosigame_Management/) | `WarmhanDongne/Mosigame_Management` | `main`에 푸시하면 바로 공개 |
| 개인정보·계정 삭제 안내, 이메일 로그인 | 이 저장소 `public/` | Firebase Hosting 배포 |

- 두 저장소의 `main`에 푸시하는 것은 **실제 배포**다. 승인 없이 하지 않는다.
- 내 컴퓨터의 복사본은 오래됐을 수 있다. 작업 전에 GitHub `main`을 받아 비교한다.
- 이 저장소의 `public/operations/`는 예전 디자인의 복사본이다. 운영페이지 작업에 쓰지 않는다.
- 운영페이지는 서버 함수 5개와 Firestore를 직접 쓴다. 함수의 입력·출력이나 규칙을 바꾸면 운영페이지도 확인한다.

## 9. 이미 큰 파일

아래 파일은 역할이 많아 읽기 어렵다. **새 기능을 더 붙이지 말고** 옆에 역할 이름의 파일을 만들어
연결한다. 전체를 쪼개는 일은 별도 작업으로 승인받는다.

- `lib/platform/home/room/providers/room_provider.dart`
- `lib/platform/home/tablet/widgets/tablet_room_panel.dart`
- `packages/game_kit/lib/tutorial/game_tutorial.dart`

### 쓰지 않는 옛 화면

아래 파일은 새 로비(`newgui/`)로 바뀐 뒤 **앱에서는 쓰지 않고 Preview와 테스트에만 남아 있다.**
고치거나 새 코드에서 import하지 않는다. 지우려면 딸린 Preview·테스트와 함께 별도 작업으로 승인받는다.

- `lib/platform/home/tablet/widgets/`의 `tablet_game_shelf.dart`, `tablet_book_carousel.dart`,
  `tablet_lobby_layout.dart`, `tablet_lobby_content_transition.dart`, `tablet_room_panel.dart`
- `lib/platform/home/gamelist/widgets/game_metadata_badge.dart`
- `packages/game_kit/lib/recovery/widgets/game_connecting_overlay.dart`

`newgui/phone/parts/phone_pay_request_dialog.dart`와 `store/services/game_purchase_gateway.dart`는 옛 파일이
아니라 **결제를 붙일 때 쓸 준비 코드**다. 결제 작업에서는 새로 만들지 말고 이 파일을 연결한다.

홀덤과 옛 태블릿 게임 상세 화면은 2026-12-26에 지웠다. 다시 만들지 않는다. 마피아는 2026-12-30에 새로 만들었으며
지운 옛 마피아 코드를 가져오지 않는다.

### 새 디자인 게임이 함께 쓰는 틀

무거운 13과 마피아는 아래를 그대로 쓰고 게임 폴더에는 규칙 값·무대·화면만 둔다. 새 게임도 여기서 시작한다.

| 하는 일 | 파일 (`packages/game_kit/lib/`) |
| --- | --- |
| 앱 등록 | `session/game_play_registration.dart` |
| 구독·명령·다시 하기·시간 초과 | `session/game_play_session.dart`, `game_turn_timeout.dart` |
| 서버 값 읽기, 마감 계산 | `session/game_play_values.dart` |
| 정해진 서버 시각에 화면 바꾸기 | `session/server_moment_builder.dart` |
| 휴대폰 바깥 틀(끊김·나가기)과 390폭 화면 | `phone/widgets/show_frame.dart`, `show_canvas.dart`, `show_header.dart` |
| 태블릿 바깥 틀, 결과, 이름표 | `tablet/widgets/show_frame.dart`, `show_menu.dart`, `table_sign.dart` |
| 누른 결과·소식·인터넷 알림(로비와 모든 게임 공통) | `mosi_ui/mosi_alert.dart`(잠깐 뜨는 알림), `mosi_ui/mosi_connection_alert.dart`(이어지는 알림), 색·시간은 `mosi_ui/mosi_alert_style.dart`. SnackBar를 새로 쓰지 않습니다 |
| 게임 중 메뉴(모든 게임 공통) | `tablet/widgets/game_menu.dart`, `phone/widgets/game_menu.dart`, 색·버튼은 `mosi_ui/game_menu_style.dart` |
| 연출 순서와 위에서 내려다보는 좌표 | `tablet/scene_queue.dart`, `table_camera.dart` |
| 캐릭터 표정 | `characters/character_mood.dart`, `character_mood_view.dart` |

## 10. 끝내기 전 확인

- [ ] 새 파일이 2절 표의 위치에 있고, 새 최상위 폴더나 계층을 만들지 않았다
- [ ] 같은 역할의 기존 파일을 검색했고 중복을 만들지 않았다
- [ ] 화면·위젯에 DB·서버 함수 호출이 없고, 색·크기·시간을 직접 적지 않았다
- [ ] 7절에서 함께 고쳐야 할 곳을 모두 고쳤다
- [ ] `python3 tool/check_package_boundaries.py --max 0`과 관련 테스트가 통과했다
- [ ] 그림·소리를 더했으면 형식과 크기가 7절 기준에 맞고, 안 쓰게 된 파일을 지웠다
- [ ] 화면을 바꿨으면 Preview와 테스트가 있다
- [ ] 화면 흐름·파일 위치·함수·데이터가 바뀌었으면
      [`MOSIGAME_SYSTEM_MAP.html`](MOSIGAME_SYSTEM_MAP.html)을 고쳤다
- [ ] 구조 자체를 바꾸기로 승인받았다면 이 문서도 같은 작업에서 고쳤다
