# 브랜드 색상·UI·통신 공용화 #341

- 담당/브랜치: jinsung. 시작 HEAD: `6f59ca64`.
- 확인일: 2026-12-09. [이슈 #341](https://github.com/WarmhanDongne/Mosigame/issues/341).
- 요청 1–5, 7–13 대상. 요청하지 않은 6번 카탈로그 서버 조회 통합은 제외.
- 기존 미커밋 변경을 보존하며 추가 작업. commit/push/merge/deploy/운영 접근 없음.

## 2026-12-19 공용 디자인 토큰 통합 · 이슈 #363

- `PlatformColors`는 플랫폼 UI 역할 색상의 원본이며, `MosiColorTheme`은
  `onPrimary`·`onSurface`·`onDanger`·비활성·포커스 색상을 포함한 game_kit 어댑터입니다.
  기존 RGB 호환 해석은 이전 호출부를 위해 남겨 두고 신규 공용 위젯은 역할 토큰을 직접 읽습니다.
- `MosiTypography`는 화면 제목·섹션·본문·버튼·라벨·캡션·숫자 스타일을 ThemeExtension으로
  제공합니다. `MosiModalStyle`은 모달의 반지름·테두리·그림자·스크림·기본 패딩을 관리합니다.
- `PlatformButton → MosiButton → MosiPressable` 공용 입력 경계를 유지합니다. 버튼 크기는
  생략 시 `MosiUiStyle`을 읽고 명시한 값은 테마 기본값과 구분합니다. `MosiSurfaceButton`도
  테마 버튼 치수를 사용하지만 게임별 아트 색상은 호출부가 소유합니다.
- `showMosiRippleDialog`는 `MosiModalStyle.scrim`을 기본으로 사용하며 게임별 모달의 고유
  프레임·색상·카드 아트는 `MosiGameModalTheme`에 남깁니다. 국기·브랜드·고정 일러스트는
  `PlatformPaints`의 별도 경계로 유지합니다.
- 변경 파일: `packages/game_kit/lib/mosi_ui/mosi_design.dart`, `mosi_pressable.dart`,
  `mosi_ui_style.dart`, `mosi_transitions.dart`, `mosi_motion.dart`, `mosi_game_modal.dart`,
  `lib/platform/theme/platform_theme.dart`, `lib/platform/widgets/platform_components.dart`,
  `lib/platform/widgets/platform_confirm_dialog.dart`.
- 검증: game_kit `flutter analyze --no-pub` PASS, 공용 UI·플랫폼 Preview 회귀 27개 PASS,
  `git diff --check` PASS. `validate --full`·실기기·배포는 승인 전 미실행.

## 2026-12-11 범위 확정 · 플랫폼 UI

사용자 요청에 따라 키 컬러 통일은 **게임 패키지 밖의 플랫폼 UI**에 적용합니다. 로그인·로비·상점·프로필·공지·점검·시작 화면·플랫폼 사용 안내가 대상입니다. 게임 표지/캐릭터/카드 등 게임 콘텐츠 아트와 외부 Google 로고의 식별색은 보존합니다.

- `PlatformTheme`/`MosiColorTheme`: 기존 Firestore `appConfig/specialDayTheme`의 키 컬러와 명시 팔레트를 읽는 구조 유지. 새 서버 경로나 쓰기/배포는 없습니다.
- `platform_paints.dart`: 플랫폼의 기존 색을 역할로 해석하는 호환 경계와 Google 고유색을 분리했습니다. 화면·Painter는 현재 팔레트를 전달받으며 변경 시 다시 그립니다.
- `MosiUiStyle`: 공용 버튼 높이·글자 크기·모서리·테두리·그림자·가로 여백·크기 배율과 패널 그림자의 ThemeExtension입니다. `PlatformButton`은 `MosiButton`을 재사용하며 색상·폭·높이를 인자로 받습니다. 크기 설정은 현재 코드에서 전달하며 Firestore의 새 크기 필드를 추가한 것은 아닙니다.
- `platform_ui_dimensions.dart`/`platform_ui_effects.dart`: 플랫폼 글자 크기 단계와 공용 그림자 값을 중앙화했습니다. 화면별 반응형 배치/애니메이션 계산과 모든 간격 수치까지 제거했다는 의미는 아닙니다.
- `platform_input_style.dart`: 기존 공용 입력칸 디자인을 재사용하고 플랫폼 색상을 주입합니다.
- `GameVisualScope`: 휴대폰 게임 진입, 태블릿 신규/복구 진입, 태블릿 게임 튜토리얼에 기본 테마를 적용합니다. 해당 화면에서 여는 다이얼로그도 기본 테마를 유지합니다. 특별일 장식은 Navigator 전체가 아닌 플랫폼 홈 쪽에 배치해 게임 경로를 덮지 않습니다. 보류 게임의 전역 호환 색상은 base로 유지합니다.
- 이전 게임 패키지 미커밋 작업을 되돌리거나 삭제하지 않았습니다. 12월 11일 범위 변경 이후 게임별 소스 파일은 변경하지 않았으며, 공유 라이브러리 `game_kit`의 버튼/스타일만 추가 수정했습니다.
- 좁은 상점 헤더 버튼은 아이콘과 글자를 함께 축소하도록 수정했습니다. 자체 프레임을 그리는 공지·점검창은 Dialog 기본 테두리/그림자가 중복 적용되지 않도록 처리했습니다.

### 플랫폼 Preview

실제 위젯을 사용하며 외부 서비스만 fixture/adapter로 대체합니다. 상단에서 기본·초록·빨강 팔레트 및 공용 버튼 크기·그림자를 바꿀 수 있습니다. 프로필 Preview의 계정 연결은 실제 인증 대신 오류 상태를 보여줍니다. 점검 Preview는 실제처럼 닫기를 막으므로 다시 시작해 종료합니다.

| UI | Preview | 명령 |
| --- | --- | --- |
| 공용 버튼·패널 | [platform_controls_theme_preview.dart](../../lib/preview/platform_controls_theme_preview.dart) | `flutter run -t lib/preview/platform_controls_theme_preview.dart` |
| 프로필·계정 연결 | [platform_profile_theme_preview.dart](../../lib/preview/platform_profile_theme_preview.dart) | `flutter run -t lib/preview/platform_profile_theme_preview.dart` |
| 로그인 공용 UI | [platform_auth_theme_preview.dart](../../lib/preview/platform_auth_theme_preview.dart) | `flutter run -t lib/preview/platform_auth_theme_preview.dart` |
| 첫 실행 안내 | [platform_first_launch_theme_preview.dart](../../lib/preview/platform_first_launch_theme_preview.dart) | `flutter run -t lib/preview/platform_first_launch_theme_preview.dart` |
| 공지·점검 | [platform_announcement_theme_preview.dart](../../lib/preview/platform_announcement_theme_preview.dart) | `flutter run -t lib/preview/platform_announcement_theme_preview.dart` |
| 상점 | [platform_store_theme_preview.dart](../../lib/preview/platform_store_theme_preview.dart) | `flutter run -t lib/preview/platform_store_theme_preview.dart` |
| 방 코드 입력 | [platform_room_code_theme_preview.dart](../../lib/preview/platform_room_code_theme_preview.dart) | `flutter run -t lib/preview/platform_room_code_theme_preview.dart` |
| 강퇴 안내 | [platform_kick_theme_preview.dart](../../lib/preview/platform_kick_theme_preview.dart) | `flutter run -t lib/preview/platform_kick_theme_preview.dart` |
| 사용 방법 | [platform_help_theme_preview.dart](../../lib/preview/platform_help_theme_preview.dart) | `flutter run -t lib/preview/platform_help_theme_preview.dart` |
| 통계 동의 | [platform_analytics_theme_preview.dart](../../lib/preview/platform_analytics_theme_preview.dart) | `flutter run -t lib/preview/platform_analytics_theme_preview.dart` |
| 태블릿 방 패널 | [tablet_room_panel_preview.dart](../../lib/preview/tablet_room_panel_preview.dart) | `flutter run -t lib/preview/tablet_room_panel_preview.dart` |
| 앱 시작 화면 | [app_start_animation_preview.dart](../../lib/preview/app_start_animation_preview.dart) | `flutter run -t lib/preview/app_start_animation_preview.dart` |

### 최신 후보 검증

- 실제 한글/아이콘 폰트, 휴대폰 390×844 및 태블릿 1194×834에서 팔레트·버튼 크기 변경과 실제 모달 열기를 확인합니다. 태블릿 전용 방 패널은 태블릿 크기로 검사합니다.
- 테스트 렌더러 캡처는 `/tmp/mosi341-platform-captures`에 저장했습니다. 실기기·스토어 앱 검증은 아닙니다.
- `flutter analyze --no-pub`: PASS, exit 0 / No issues found.
- `MOSIGAME_PALETTE_CAPTURE=/tmp/mosi341-platform-captures flutter test --no-pub test/platform_theme_boundary_test.dart test/platform_theme_previews_test.dart test/store_profile_gui_test.dart test/platform_announcement_dialog_test.dart test/auth/first_launch_guide_test.dart test/phone_entry_design_test.dart test/phone_waiting_players_test.dart test/phone_game_kick_notice_test.dart test/startup_splash_test.dart test/tablet_start_launcher_test.dart`: PASS, exit 0 / 116 tests.
- `packages/game_kit`에서 `flutter test --no-pub test/mosi_ui test/mosi_pressable_test.dart`: PASS, exit 0 / 18 tests.
- `PATH=/opt/homebrew/opt/node@22/bin:$PATH dart run :mosigame test session`: PASS, exit 0 / 5단계 및 작업 트리 무변경.
- 같은 Node 22 PATH에서 `dart run :mosigame test auth`: PASS, exit 0 / 5단계 및 작업 트리 무변경. 병렬 첫 시도는 Flutter native assets 파일 복사 경합으로 FAIL(exit 1)이었고, session 종료 후 단독 재실행으로 통과했습니다. 테스트/검증 조건을 약화하지 않았습니다.
- 초기 캡처 검사는 실제 폰트를 적용했을 때 상점 헤더 아이콘이 폭을 넘는 문제를 발견했습니다. 헤더 전체 축소 후 재검증했습니다. 공지 기본 테두리 겹침도 실제 PlatformTheme를 사용하는 기존 픽셀 검사로 검증합니다.
- `git diff --check`: PASS, exit 0.
- `validate --full`: 별도 승인 전 미실행. 실기기 실행/배포도 미실행.
- 작업 시작/종료 브랜치·HEAD: `jinsung` / `6f59ca6440d4ccfbf0a76cdcc8af26bf731050e3`, upstream `origin/jinsung`. 범위 변경 시점 상태는 기존 수정 119개/미추적 30개, 현재 기존·이번 작업을 합쳐 수정 136개/미추적 48개, staged 0입니다. 원래 변경을 stage/commit/reset/stash/삭제하지 않았습니다.
- 범위 변경 후 게임별 패키지 파일은 해시가 동일하고 공유 `game_kit`의 `mosi_design.dart`, 신규 `mosi_ui_style.dart`만 달라졌습니다. 최종 테스트 실행 중 예기치 않은 작업 트리 변경은 없습니다.

## 12월 9일 구현 기록 (아래 게임 테마 범위는 12월 11일 경계로 대체)

1. `PlatformTheme`: 특별일 primary로 연관 팔레트를 생성하고 Firestore의 명시 색상을 우선. `MosiColorTheme`: 역할별 색상 선택과 버튼 대비. 기존 RGB 기반 `resolve`는 이전 소비자 호환용으로 남음.
2. 파이널콜 팀/카드 색상은 의미 색상으로 유지. 보드·표면·일반 강조만 브랜드 팔레트 적용. 아트의 재질·캐릭터/카드 무늬까지 한 색으로 덮지 않음.
3. `SpecialDayThemeService.watch`: 앱 셸 한 구독, 변경/행사 시작/종료 반영, 해제 시 타이머 및 구독 취소. 권한 오류·문서 없음은 기본 테마. 읽기 경로는 기존 `appConfig/specialDayTheme`.
4. 활성 게임 Widget/Painter에 불변 팔레트 전달, 팔레트 변경 시 repaint. ThemeData 생성의 전역 변경 부작용 제거. 출시 보류 게임 호환 브리지는 실제 앱의 활성 Theme만 전달.
5. `SharedValueStreams`: 방별 status 원본 구독 공유, 최신 null 포함 재생, 마지막 구독 해제 시 캐시 폐기. 기존 방 경로/권한 유지.
6. `AuthenticatedCallable`: 인증 거부만 토큰 갱신 후 1회 재시도. 계정 UID 변경/일반 통신 실패는 재시도하지 않음. 온보딩과 게스트 프로필 생성에 적용.
7. `MosiPressable`/`MosiSurfaceButton`: 눌림 90ms, 해제 150ms, 취소/비활성/접근성 공유. MosiButton, 파이널콜 버튼, 러시안 눌림 효과, 라이어스 이미지 버튼 채택. 라이어스 아케이드 버튼은 아트 표면을 보존하면서 팔레트 주입 지원.
8. `GameAssetPreloadPlan`: FC/라이어스 에셋 목록은 게임 소유, 중복 제거·배치·mounted 확인·오류 정책은 공용 실행기 소유.
9. `GamePresentationCatalog`: 로비 미리보기/구성품/시네마틱/튜토리얼 전경/선반 강조 연결을 중앙 등록. 서버 게임 규칙 등록부와 별개.
10. Functions의 공통 UID/방 코드 검증, 러시안/일레븐 명령 실행 포장 공통화. FC/마피아 입력 검증 채택. 서버 게임별 권한과 상태 전이는 유지.

## 고정값과 보류

- [고정 이미지·벡터·아트 코드 파일 목록](THEME_FIXED_ASSET_INVENTORY.md): 533개 파일의 실제 존재 목록. 사용 중/배포 포함 여부를 단정하는 목록은 아님.
- [윷놀이·홀덤 보류 TODO](../planning/tasks/YUT_HOLDEM_DEFERRED_REFACTOR.md): 사용자 요청으로 개별 코드 수정 제외. 시작 시점 두 게임 파일의 해시를 보존 확인.
- RGB `resolve` 호환 경계와 보류 게임 전역 브리지는 남아 있으므로 “앱 전체에 하드코딩/전역값이 전혀 없다”는 완료 주장이 아님.
- 실제 기기와 운영 Firebase에 대한 확인/배포는 수행하지 않음.

## 실제 위젯을 재사용하는 독립 Preview

각 화면에서 기본/초록/빨강 키 컬러를 바꿀 수 있습니다. Firebase 없이 동작합니다.

| UI | 파일 | 실행 |
| --- | --- | --- |
| 공용 버튼·라이어스 버튼 | [shared_buttons_preview.dart](../../lib/preview/shared_buttons_preview.dart) | `flutter run -t lib/preview/shared_buttons_preview.dart` |
| 파이널콜 결과·팀 색상 | [final_call_result_palette_preview.dart](../../lib/preview/final_call_result_palette_preview.dart) | `flutter run -t lib/preview/final_call_result_palette_preview.dart` |
| 러시안 룰렛 단계 | [russian_roulette_palette_preview.dart](../../lib/preview/russian_roulette_palette_preview.dart) | `flutter run -t lib/preview/russian_roulette_palette_preview.dart` |
| 일레븐 보드·타일 | [eleven_palette_preview.dart](../../lib/preview/eleven_palette_preview.dart) | `flutter run -t lib/preview/eleven_palette_preview.dart` |
| 라이어스 튜토리얼 | [liars_palette_preview.dart](../../lib/preview/liars_palette_preview.dart) | `flutter run -t lib/preview/liars_palette_preview.dart` |
| 파이널콜 튜토리얼 | [final_call_palette_preview.dart](../../lib/preview/final_call_palette_preview.dart) | `flutter run -t lib/preview/final_call_palette_preview.dart` |
| 로비 게임 표시 등록부 | [game_presentation_preview.dart](../../lib/preview/game_presentation_preview.dart) | `flutter run -t lib/preview/game_presentation_preview.dart` |
| 공용 벌칙 룰렛 | [penalty_palette_preview.dart](../../lib/preview/penalty_palette_preview.dart) | `flutter run -t lib/preview/penalty_palette_preview.dart` |
| 튜토리얼 종료 | [tutorial_end_palette_preview.dart](../../lib/preview/tutorial_end_palette_preview.dart) | `flutter run -t lib/preview/tutorial_end_palette_preview.dart` |

## 12월 9일 검증 기록 (최신 후보 검증과 구분)

당시 관련 검사는 아래와 같습니다. PASS는 각각 exit 0입니다. Node 실행은 설치된 `/opt/homebrew/opt/node@22/bin`을 PATH 앞에 지정했습니다. 기본 Node 24로 첫 auth 시도는 BLOCKED(exit 3)였으며, 환경 변경 후 재실행했습니다.

| 명령 | 결과 |
| --- | --- |
| `flutter analyze --no-pub` | PASS / No issues found |
| `dart run :mosigame test auth` (Node 22) | PASS / 5개 단계, 작업 트리 무변경 |
| `dart run :mosigame test session` (Node 22) | PASS / 5개 단계, 작업 트리 무변경 |
| `flutter test --no-pub test/palette_previews_test.dart test/theme_scope_test.dart test/auth/authenticated_callable_test.dart test/special_day_theme_test.dart` | PASS / 21 tests |
| game_kit: `flutter test --no-pub test/mosi_ui test/mosi_pressable_test.dart test/shared_value_streams_test.dart test/tutorial test/penalty` | PASS / 39 tests (추가 구독 실패 사례 전) |
| game_kit: `flutter test --no-pub test/shared_value_streams_test.dart test/mosi_pressable_test.dart` | PASS / 4 tests (추가 구독 실패 사례 포함) |
| game_final_call: `flutter test --no-pub test` | PASS / 56 tests. 후속 결과 장식 역할 분리는 위 Preview 검사로 재확인 |
| game_liars_poker: `flutter test --no-pub test` | PASS / 34 tests |
| game_eleven: `flutter test --no-pub test` | PASS / 280 tests, 기존 조건부 캡처/golden 32개 skip |
| game_russian_roulette: `flutter test --no-pub test` | PASS / 28 tests |
| `npm --prefix functions run lint` (Node 22) | PASS |
| `npm --prefix functions test` (Node 22, build 포함) | PASS / 719 tests, 기존 조건부 ELEVEN callable 통합 1개 skip |
| `git diff --check` | PASS |

중간 실패: 인증 fixture의 UID 누락을 보완했고, 정적 분석의 문법 스타일 3건을 정리했습니다. 신규 Preview 테스트는 `runApp`의 프레임 시간 간섭을 없애도록 실제 Preview 루트를 `pumpWidget`에 넘겼습니다. 세션 검사 도중 포맷을 수정한 첫 시도는 mutation FAIL(exit 1)이었고 수정 종료 후 최종 재실행은 PASS입니다. 실패를 제외/약화한 테스트는 없습니다.

9개 Preview를 테스트 렌더러로 캡처하고 버튼/결과/룰렛/보드 이미지를 확인했습니다. 테스트 환경에 없는 Georgia/게임별 폰트는 일부 대체 글리프로 출력되므로 실기기 폰트/픽셀 동일성 검증으로 간주하지 않습니다.

최종 브랜치/HEAD는 `jinsung` / `6f59ca64` 그대로이며 stage/commit/push/deploy는 하지 않았습니다. 시작 시 기존 변경을 보존하고, 윷놀이·홀덤 개별 파일은 시작 해시와 일치합니다. 코드·문서·Preview는 미커밋 상태입니다.

**`validate --full`: 미실행.** 관련 검사 통과 후 스킬이 요구하는 별도 사용자 승인을 기다립니다. FULL, TEST 실기기/운영 확인이 완료되었다는 뜻은 아닙니다.

## 2026-12-11 언어 모달 노란 밑줄 후속 수정

- `locale_settings_button.dart`: `showGeneralDialog`의 카드에 투명 `Material`을 추가했습니다. 제목/설명이 상속하던 Flutter 기본 오류 텍스트의 노란 밑줄을 제거하며 언어 선택·저장·배치·색상은 유지합니다.
- 기존 변경 중인 언어 모달/테스트/Preview는 보존하면서 보완했습니다. 네 언어 × 휴대폰/태블릿의 실제 RichText 장식 검사로 수정 전 8건 실패를 확인한 뒤 수정했습니다.
- `platform_locale_theme_preview.dart`: 실제 모달을 사용하고 언어 선택은 메모리 fixture에만 저장합니다. 선택한 언어로 열린 모달 문구가 즉시 바뀝니다.
- Preview: `flutter run -t lib/preview/platform_locale_theme_preview.dart`.
- `flutter test --no-pub test/locale_settings_test.dart`: PASS, exit 0 / 19 tests.
- `flutter analyze --no-pub lib/platform/localization/locale_settings_button.dart lib/preview/platform_locale_theme_preview.dart test/locale_settings_test.dart`: PASS, exit 0.
- `git diff --check`: PASS, exit 0. `validate --full`은 승인 전 미실행.
- 브랜치/HEAD `jinsung` / `6f59ca64` 유지. staged 0, commit/push/deploy 없음. 시작 시 이미 수정된 언어 모달/Preview/테스트를 포함한 미커밋 변경을 보존했습니다.

## 2026-12-11 언어 전환 높이와 국기 후속 수정

- 제목/설명 영역은 일정 높이를 확보하고 FittedBox의 scaleDown으로 한 줄을 유지합니다. 영어 설명은 의미를 유지한 `Choose your app language`로 정리했습니다. 행의 원어명/번역명도 각각 가용 폭 안에서 축소합니다. 글자를 생략하지 않습니다.
- 모달 설명과 번역명은 전역 GameLocale 대신 해당 화면 Localizations의 locale을 사용합니다. 실제 앱과 독립 Preview에서 언어 변경 결과가 일치합니다.
- `language_flag.dart`: 정규화 좌표로 국기를 다시 그립니다. 태극기 태극 곡선·건곤감리, 영국기 십자/비대칭 대각선, 중국기 큰 별과 작은 별 4개를 표시합니다. 기존 언어-국기 매핑은 유지합니다.
- `locale_modal_style.dart`: 헤더 영역·국기 크기/테두리와 국기 고유색을 중앙 정의합니다. 국기는 테마 변경에 의해 색이 달라지지 않습니다.
- 국기 참고: [행정안전부 태극기](https://mois.go.kr/eng/sub/a03/nationalSymbol/screen.do), [영국기 도형](https://flaginstitute.org/uk-flags/union-flag-specification/), [중국기 구성](https://english.scio.gov.cn/chinafacts/2017-04/14/content_40621641.htm).
- 실제 위젯 Preview: [platform_locale_theme_preview.dart](../../lib/preview/platform_locale_theme_preview.dart), `flutter run -t lib/preview/platform_locale_theme_preview.dart`.
- `MOSIGAME_LOCALE_CAPTURE=/tmp/mosi-locale-layout-captures flutter test --no-pub test/locale_settings_test.dart`: PASS, exit 0 / 19 tests. 네 언어 × 320×568/1024×768 × 글자 배율 1.3에서 전환 전후 높이 동일, 넘침 없음, 밑줄 없음, 선택/저장 동작을 검증했습니다.
- `flutter analyze --no-pub lib/platform/localization/locale_settings_button.dart lib/platform/localization/language_flag.dart lib/platform/theme/locale_modal_style.dart lib/preview/platform_locale_theme_preview.dart test/locale_settings_test.dart`: PASS, exit 0.
- 테스트 렌더러 캡처에서 국기와 영어 한 줄 표시를 확인했습니다. 테스트 환경의 중국어 시스템 폰트는 실제 기기와 달라 캡처의 일부 글리프가 대체되며, 실기기 픽셀/폰트 동일성 검증으로 간주하지 않습니다.
- `git diff --check`: PASS, exit 0. FULL은 사용자 승인 전 미실행. jinsung / 6f59ca64 유지, 기존 변경 보존, stage/commit/push/deploy 없음. 이번 변경에 서버·Firebase 데이터 변경은 없습니다.
