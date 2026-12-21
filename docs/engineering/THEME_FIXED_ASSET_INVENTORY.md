# 테마 고정 에셋과 의미 색상 목록

확인: 2026-12-09 / #341 / jinsung. 파일 존재 목록이며 실제 번들 포함·화면 사용 여부를 뜻하지 않습니다. 과거 버전 game-assets도 포함합니다.

2026-12-11 범위 변경: 색상 통일은 게임 패키지 밖의 플랫폼 UI에 적용합니다. 아래 게임 에셋 목록은 존재/보존 근거이며 추가 변환 작업 목록이 아닙니다. 외부 Google 로고 색상은 `lib/platform/theme/platform_paints.dart`의 `PlatformBrandColors`에서 앱 팔레트와 분리합니다.

## 분류 원칙

- PNG/JPG/WEBP/GIF: 색이 픽셀에 포함되어 있습니다. 브랜드 색상 토큰으로 내부 일부만 정확히 바꾸려면 원본 레이어/마스크 또는 대체 에셋이 필요합니다. 전체 ColorFilter는 피부·글자·그림자도 바꾸므로 자동 적용하지 않습니다.
- SVG: 경로별 채색이 가능한 경우 코드/팔레트 변환 대상입니다. 파일이 있다는 이유로 변경 불가능하다고 분류하지 않습니다.
- 코드 그림: 좌표가 고정이어도 색상을 인자로 전달할 수 있습니다. 좌표와 색상 책임은 별개입니다.
- 팀/카드/진실·거짓/위험도 색상: 변경 불가능한 기술 제약이 아니라 게임 식별을 위해 브랜드와 분리해 보존하는 의미 색상입니다.

## 코드로 그리지만 브랜드 치환에서 보존할 대상

| 파일 | 보존 이유 |
| --- | --- |
| `packages/game_russian_roulette/lib/src/gun_art.dart` | 원본 SVG를 옮긴 금속·손잡이·하이라이트 재질. 원본/아트 팔레트 변경으로 다루어야 하며 브랜드 RGB 치환으로 바꾸지 않습니다. |
| `packages/game_final_call/lib/game_theme.dart` | 카드/팀 식별색과 브랜드 UI 색상 분리. |
| `packages/game_final_call/lib/tablet/widgets/result_overlay.dart` | 결과의 빨강·파랑·초록 팀 식별색. |
| `packages/game_liars_poker/lib/shared/widgets/card_face_view.dart` | 진실/거짓 및 카드 심볼의 의미. |
| `packages/game_kit/lib/mosi_ui/mosi_game_art.dart` | 게임 표지 아트·로고 고유색. UI 배경/버튼과 별도. |
| `packages/game_kit/lib/mosi_ui/mosi_game_art_yut_covers.dart` | 윷놀이 에디션 일러스트. 사용자 요청으로 개별 수정 보류. |
| `packages/game_yut/lib/src/hanji.dart` | 한지/민화 재질·그림. 사용자 요청으로 개별 수정 보류. |
| `packages/game_holdem/lib/shared/widgets/card_view.dart` | 카드 무늬 식별색. 홀덤 개별 수정 보류. |
| `lib/platform/home/tablet/widgets/detail/game_cinematic_frames.dart` | 캡처 프레임의 내부 색은 테마 변환 대신 동일 fixture로 다시 생성해야 합니다. 생성물을 직접 수정하지 않습니다. |

## 이미지/벡터 파일 전체 목록

총 533개. 각 상대 경로는 저장소 루트 기준입니다.

- `assets/game-assets/holdem/1/images/background/phone.webp`
- `assets/game-assets/holdem/1/images/background/tablet.webp`
- `assets/game-assets/holdem/1/images/cards/phone/back.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/10.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/2.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/3.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/4.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/5.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/6.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/7.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/8.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/9.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/a.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/j.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/k.webp`
- `assets/game-assets/holdem/1/images/cards/phone/clubs/q.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/10.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/2.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/3.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/4.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/5.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/6.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/7.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/8.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/9.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/a.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/j.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/k.webp`
- `assets/game-assets/holdem/1/images/cards/phone/diamonds/q.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/10.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/2.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/3.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/4.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/5.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/6.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/7.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/8.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/9.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/a.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/j.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/k.webp`
- `assets/game-assets/holdem/1/images/cards/phone/hearts/q.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/10.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/2.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/3.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/4.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/5.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/6.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/7.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/8.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/9.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/a.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/j.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/k.webp`
- `assets/game-assets/holdem/1/images/cards/phone/spades/q.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/back.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/10.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/2.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/3.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/4.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/5.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/6.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/7.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/8.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/9.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/a.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/j.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/k.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/clubs/q.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/10.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/2.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/3.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/4.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/5.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/6.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/7.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/8.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/9.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/a.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/j.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/k.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/diamonds/q.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/10.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/2.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/3.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/4.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/5.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/6.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/7.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/8.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/9.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/a.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/j.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/k.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/hearts/q.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/10.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/2.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/3.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/4.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/5.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/6.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/7.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/8.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/9.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/a.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/j.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/k.webp`
- `assets/game-assets/holdem/1/images/cards/tablet/spades/q.webp`
- `assets/game-assets/holdem/1/images/layout/chair.webp`
- `assets/game-assets/holdem/1/images/layout/table.webp`
- `assets/game-assets/holdem/2/images/background/phone.webp`
- `assets/game-assets/holdem/2/images/background/tablet.webp`
- `assets/game-assets/holdem/2/images/cards/back.webp`
- `assets/game-assets/holdem/2/images/layout/chair.webp`
- `assets/game-assets/holdem/2/images/layout/table.webp`
- `assets/game-assets/holdem/preview.webp`
- `assets/images/backgrounds/store_mafia_trailer.webp`
- `assets/images/button/googleLoginButton.png`
- `assets/images/button/google_g_logo.svg`
- `assets/images/icons/app_icon.png`
- `assets/images/logo/2.0x/mosigame_loading_icon.png`
- `assets/images/logo/2.0x/mosigame_logo.png`
- `assets/images/logo/2.0x/mosigame_logo_dark.png`
- `assets/images/logo/2.0x/mosigame_symbol.png`
- `assets/images/logo/2.0x/mosigame_symbol_loading.png`
- `assets/images/logo/3.0x/mosigame_loading_icon.png`
- `assets/images/logo/3.0x/mosigame_logo.png`
- `assets/images/logo/3.0x/mosigame_logo_dark.png`
- `assets/images/logo/3.0x/mosigame_symbol.png`
- `assets/images/logo/3.0x/mosigame_symbol_loading.png`
- `assets/images/logo/google_g.svg`
- `assets/images/logo/mosigame_app_icon.svg`
- `assets/images/logo/mosigame_loading_icon.png`
- `assets/images/logo/mosigame_loading_icon.svg`
- `assets/images/logo/mosigame_logo.png`
- `assets/images/logo/mosigame_logo.svg`
- `assets/images/logo/mosigame_logo_dark.png`
- `assets/images/logo/mosigame_logo_dark.svg`
- `assets/images/logo/mosigame_logo_stacked.svg`
- `assets/images/logo/mosigame_logo_stacked_dark.svg`
- `assets/images/logo/mosigame_symbol.png`
- `assets/images/logo/mosigame_symbol.svg`
- `assets/images/logo/mosigame_symbol_dark.svg`
- `assets/images/logo/mosigame_symbol_loading.png`
- `assets/images/logo/mosigame_symbol_loading.svg`
- `assets/images/logo/mosigame_symbol_white.svg`
- `assets/images/logo/mosigame_wordmark.svg`
- `assets/images/logo/mosigame_wordmark_dark.svg`
- `assets/images/others/codeExample.png`
- `assets/images/widgets/layout/ipad.webp`
- `assets/lobby_cinematic/eleven/phone_1_g1.webp`
- `assets/lobby_cinematic/eleven/phone_2_g4.webp`
- `assets/lobby_cinematic/eleven/phone_3_p02.webp`
- `assets/lobby_cinematic/eleven/phone_4_p04.webp`
- `assets/lobby_cinematic/eleven/phone_5_p08.webp`
- `assets/lobby_cinematic/final_call/call_000.webp`
- `assets/lobby_cinematic/final_call/call_001.webp`
- `assets/lobby_cinematic/final_call/call_002.webp`
- `assets/lobby_cinematic/final_call/call_003.webp`
- `assets/lobby_cinematic/final_call/call_004.webp`
- `assets/lobby_cinematic/final_call/call_005.webp`
- `assets/lobby_cinematic/final_call/call_006.webp`
- `assets/lobby_cinematic/final_call/call_007.webp`
- `assets/lobby_cinematic/final_call/call_008.webp`
- `assets/lobby_cinematic/final_call/call_009.webp`
- `assets/lobby_cinematic/final_call/call_010.webp`
- `assets/lobby_cinematic/final_call/call_011.webp`
- `assets/lobby_cinematic/final_call/call_012.webp`
- `assets/lobby_cinematic/final_call/call_013.webp`
- `assets/lobby_cinematic/final_call/call_014.webp`
- `assets/lobby_cinematic/final_call/call_015.webp`
- `assets/lobby_cinematic/final_call/call_016.webp`
- `assets/lobby_cinematic/final_call/call_017.webp`
- `assets/lobby_cinematic/final_call/call_018.webp`
- `assets/lobby_cinematic/final_call/call_019.webp`
- `assets/lobby_cinematic/final_call/call_020.webp`
- `assets/lobby_cinematic/final_call/call_021.webp`
- `assets/lobby_cinematic/final_call/call_022.webp`
- `assets/lobby_cinematic/final_call/phone_1_turn.webp`
- `assets/lobby_cinematic/final_call/phone_2_pick.webp`
- `assets/lobby_cinematic/final_call/phone_3_swap.webp`
- `assets/lobby_cinematic/final_call/phone_4_wait.webp`
- `assets/lobby_cinematic/final_call/phone_5_call.webp`
- `assets/lobby_cinematic/final_call/phone_5_call_hold_150.webp`
- `assets/lobby_cinematic/final_call/phone_5_call_hold_300.webp`
- `assets/lobby_cinematic/final_call/phone_5_call_hold_450.webp`
- `assets/lobby_cinematic/final_call/phone_5_call_hold_580.webp`
- `assets/lobby_cinematic/final_call/phone_6_called.webp`
- `assets/lobby_cinematic/final_call/reveal_000.webp`
- `assets/lobby_cinematic/final_call/reveal_001.webp`
- `assets/lobby_cinematic/final_call/reveal_002.webp`
- `assets/lobby_cinematic/final_call/reveal_003.webp`
- `assets/lobby_cinematic/final_call/reveal_004.webp`
- `assets/lobby_cinematic/final_call/reveal_005.webp`
- `assets/lobby_cinematic/final_call/reveal_006.webp`
- `assets/lobby_cinematic/final_call/reveal_007.webp`
- `assets/lobby_cinematic/final_call/reveal_008.webp`
- `assets/lobby_cinematic/final_call/reveal_009.webp`
- `assets/lobby_cinematic/final_call/reveal_010.webp`
- `assets/lobby_cinematic/final_call/reveal_011.webp`
- `assets/lobby_cinematic/final_call/reveal_012.webp`
- `assets/lobby_cinematic/final_call/reveal_013.webp`
- `assets/lobby_cinematic/final_call/reveal_014.webp`
- `assets/lobby_cinematic/final_call/reveal_015.webp`
- `assets/lobby_cinematic/final_call/reveal_016.webp`
- `assets/lobby_cinematic/final_call/reveal_017.webp`
- `assets/lobby_cinematic/final_call/reveal_018.webp`
- `assets/lobby_cinematic/final_call/reveal_019.webp`
- `assets/lobby_cinematic/final_call/reveal_020.webp`
- `assets/lobby_cinematic/final_call/reveal_021.webp`
- `assets/lobby_cinematic/final_call/reveal_022.webp`
- `assets/lobby_cinematic/final_call/reveal_023.webp`
- `assets/lobby_cinematic/final_call/reveal_024.webp`
- `assets/lobby_cinematic/final_call/reveal_025.webp`
- `assets/lobby_cinematic/final_call/reveal_026.webp`
- `assets/lobby_cinematic/final_call/reveal_027.webp`
- `assets/lobby_cinematic/final_call/reveal_028.webp`
- `assets/lobby_cinematic/final_call/reveal_029.webp`
- `assets/lobby_cinematic/final_call/reveal_030.webp`
- `assets/lobby_cinematic/final_call/reveal_031.webp`
- `assets/lobby_cinematic/final_call/reveal_032.webp`
- `assets/lobby_cinematic/final_call/reveal_033.webp`
- `assets/lobby_cinematic/final_call/reveal_034.webp`
- `assets/lobby_cinematic/final_call/reveal_035.webp`
- `assets/lobby_cinematic/final_call/reveal_036.webp`
- `assets/lobby_cinematic/final_call/reveal_037.webp`
- `assets/lobby_cinematic/final_call/reveal_038.webp`
- `assets/lobby_cinematic/final_call/reveal_039.webp`
- `assets/lobby_cinematic/final_call/reveal_040.webp`
- `assets/lobby_cinematic/final_call/reveal_041.webp`
- `assets/lobby_cinematic/final_call/reveal_042.webp`
- `assets/lobby_cinematic/final_call/reveal_043.webp`
- `assets/lobby_cinematic/final_call/reveal_044.webp`
- `assets/lobby_cinematic/final_call/reveal_045.webp`
- `assets/lobby_cinematic/final_call/reveal_046.webp`
- `assets/lobby_cinematic/final_call/reveal_047.webp`
- `assets/lobby_cinematic/final_call/reveal_048.webp`
- `assets/lobby_cinematic/final_call/reveal_049.webp`
- `assets/lobby_cinematic/final_call/reveal_050.webp`
- `assets/lobby_cinematic/final_call/reveal_051.webp`
- `assets/lobby_cinematic/final_call/reveal_052.webp`
- `assets/lobby_cinematic/final_call/reveal_053.webp`
- `assets/lobby_cinematic/final_call/reveal_054.webp`
- `assets/lobby_cinematic/final_call/reveal_055.webp`
- `assets/lobby_cinematic/final_call/reveal_056.webp`
- `assets/lobby_cinematic/final_call/reveal_057.webp`
- `assets/lobby_cinematic/final_call/reveal_058.webp`
- `assets/lobby_cinematic/final_call/reveal_059.webp`
- `assets/lobby_cinematic/final_call/reveal_060.webp`
- `assets/lobby_cinematic/final_call/reveal_061.webp`
- `assets/lobby_cinematic/final_call/reveal_062.webp`
- `assets/lobby_cinematic/final_call/tablet_1_turn.webp`
- `assets/lobby_cinematic/final_call/tablet_2_others.webp`
- `assets/lobby_cinematic/final_call/tablet_3_called.webp`
- `assets/lobby_cinematic/liars/tablet.webp`
- `assets/lobby_cinematic/russian_roulette/fire_000.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_000.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_001.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_002.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_003.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_004.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_005.webp`
- `assets/lobby_cinematic/russian_roulette/outcome_006.webp`
- `assets/lobby_cinematic/russian_roulette/phone_1_select.webp`
- `assets/lobby_cinematic/russian_roulette/phone_2_chosen.webp`
- `assets/lobby_cinematic/russian_roulette/phone_6_outcome.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_000.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_001.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_002.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_003.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_004.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_005.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_006.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_007.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_008.webp`
- `assets/lobby_cinematic/russian_roulette/phone_fire_009.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_000.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_001.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_002.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_003.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_004.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_005.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_006.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_007.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_008.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_009.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_010.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_011.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_012.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_013.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_014.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_015.webp`
- `assets/lobby_cinematic/russian_roulette/reveal_016.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_000.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_001.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_002.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_003.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_004.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_005.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_006.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_007.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_008.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_009.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_010.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_011.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_012.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_013.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_014.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_015.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_016.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_017.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_018.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_019.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_020.webp`
- `assets/lobby_cinematic/russian_roulette/rotate_021.webp`
- `assets/lobby_cinematic/russian_roulette/tablet_1_select.webp`
- `assets/lobby_cinematic/russian_roulette/tablet_2_chosen.webp`
- `packages/game_eleven/assets/tutorial/phone_g1.webp`
- `packages/game_eleven/assets/tutorial/phone_g4.webp`
- `packages/game_eleven/assets/tutorial/phone_g6.webp`
- `packages/game_eleven/assets/tutorial/phone_p01.webp`
- `packages/game_eleven/assets/tutorial/phone_p02.webp`
- `packages/game_eleven/assets/tutorial/phone_p03.webp`
- `packages/game_eleven/assets/tutorial/phone_p04.webp`
- `packages/game_eleven/assets/tutorial/phone_p05.webp`
- `packages/game_eleven/assets/tutorial/phone_p06.webp`
- `packages/game_eleven/assets/tutorial/phone_p07.webp`
- `packages/game_eleven/test/shared/goldens/phone_hand.png`
- `packages/game_eleven/test/shared/goldens/phone_parts.png`
- `packages/game_eleven/test/shared/goldens/tablet_parts.png`
- `packages/game_eleven/test/shared/goldens/tablet_tiles.png`
- `packages/game_final_call/assets/games/final_call/images/layout/chair.png`
- `packages/game_final_call/assets/games/final_call/images/layout/table.png`
- `packages/game_final_call/assets/games/final_call/images/modal/modal_image_door.webp`
- `packages/game_holdem/assets/images/background/phone.webp`
- `packages/game_holdem/assets/images/background/tablet.webp`
- `packages/game_holdem/assets/images/cards/back.webp`
- `packages/game_holdem/assets/images/layout/chair.webp`
- `packages/game_holdem/assets/images/layout/table.webp`
- `packages/game_kit/assets/images/character/astronaut.webp`
- `packages/game_kit/assets/images/character/bandage.webp`
- `packages/game_kit/assets/images/character/bucket.webp`
- `packages/game_kit/assets/images/character/burger.webp`
- `packages/game_kit/assets/images/character/capmask.webp`
- `packages/game_kit/assets/images/character/catcher.webp`
- `packages/game_kit/assets/images/character/cone.webp`
- `packages/game_kit/assets/images/character/cupnoodle.webp`
- `packages/game_kit/assets/images/character/disguise.webp`
- `packages/game_kit/assets/images/character/goggles.webp`
- `packages/game_kit/assets/images/character/hood.webp`
- `packages/game_kit/assets/images/character/lampshade.webp`
- `packages/game_kit/assets/images/character/milk.webp`
- `packages/game_kit/assets/images/character/parcel.webp`
- `packages/game_kit/assets/images/character/popcorn.webp`
- `packages/game_kit/assets/images/character/pot.webp`
- `packages/game_kit/assets/images/character/scarf.webp`
- `packages/game_kit/assets/images/character/tissue.webp`
- `packages/game_kit/assets/images/character/watermelon.webp`
- `packages/game_kit/assets/images/character/welder.webp`
- `packages/game_kit/assets/images/covers/holdem_cardbox.webp`
- `packages/game_kit/assets/images/covers/poker_cardbox.png`
- `packages/game_kit/assets/images/covers/strategy_yut_cover.png`
- `packages/game_kit/assets/images/covers/strategy_yut_cover.svg`
- `packages/game_kit/assets/images/covers/strategy_yut_edition_cover.png`
- `packages/game_kit/assets/images/covers/strategy_yut_edition_cover.svg`
- `packages/game_kit/assets/images/covers/yut_cover.png`
- `packages/game_kit/assets/images/covers/yut_cover.svg`
- `packages/game_kit/assets/images/others/network_unavailable.webp`
- `packages/game_kit/assets/images/patch/game_update.webp`
- `packages/game_kit/assets/images/phone_result/border_crown.webp`
- `packages/game_kit/assets/images/reconnect/game_controller.webp`
- `packages/game_kit/assets/images/reconnect/star.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/background/A.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/background/K.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/background/Q.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/background/background.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/background/background_phone.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_fold.png`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_home.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_liar.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_retry.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_submit.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/liar_button_down.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/liar_button_up.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/liar_ring_up.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/cards/card_count.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/cards/finishCard.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_again_black.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_home_black.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_out.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_role.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_role_phone.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_setting.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_setting_phone.png`
- `packages/game_liars_poker/assets/games/liars_poker/images/layout/layout_chair.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/layout/layout_table.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/modal/modal_image_door.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/other/stamp.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_ace_black.svg`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_ace_white.png`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_king_black.svg`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_king_white.png`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_queen_black.svg`
- `packages/game_liars_poker/assets/games/liars_poker/images/table/table_queen_white.png`
- `packages/game_mafia/assets/games/mafia/images/background/A.png`
- `packages/game_mafia/assets/games/mafia/images/background/K.png`
- `packages/game_mafia/assets/games/mafia/images/background/Q.png`
- `packages/game_mafia/assets/games/mafia/images/background/background_citizen_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_citizen_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_cult_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_cult_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_executioner_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_executioner_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_jester_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_jester_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_mafia_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_mafia_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_morning.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_morning_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_night.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_night_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_serial_killer_win.webp`
- `packages/game_mafia/assets/games/mafia/images/background/background_serial_killer_win_phone.webp`
- `packages/game_mafia/assets/games/mafia/images/background/bird/night_bird0.webp`
- `packages/game_mafia/assets/games/mafia/images/background/bird/night_bird1.webp`
- `packages/game_mafia/assets/games/mafia/images/background/bird/night_bird2.webp`
- `packages/game_mafia/assets/games/mafia/images/background/bird/night_bird3.webp`
- `packages/game_mafia/assets/games/mafia/images/banner/banner_citizen_lose.webp`
- `packages/game_mafia/assets/games/mafia/images/banner/banner_citizen_win.webp`
- `packages/game_mafia/assets/games/mafia/images/banner/banner_mafia_lose.webp`
- `packages/game_mafia/assets/games/mafia/images/banner/banner_mafia_win.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_arsonist.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_back.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_beast.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_bodyguard.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_citizen.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_cult_leader.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_cultist.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_detective.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_disguiser.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_doctor.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_executioner.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_framer.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_gangster.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_hunter.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_information.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_jester.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_madam.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_mafia.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_mafia_boss.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_mafia_roleblocker.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_mason.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_mayor.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_medium.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_member.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_miller.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_pied_piper.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_police.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_politician.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_recruiter.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_reporter.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_roleblocker.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_serial_killer.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_sheriff.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_silencer.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_soldier.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_spy.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_survivor.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_thief.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_traitor.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_vampire.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_vigilante.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_watcher.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_witness.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/role_yakuza.webp`
- `packages/game_mafia/assets/games/mafia/images/cards/white_a.png`
- `packages/game_mafia/assets/games/mafia/images/cards/white_back.png`
- `packages/game_mafia/assets/games/mafia/images/cards/white_joker.png`
- `packages/game_mafia/assets/games/mafia/images/cards/white_k.png`
- `packages/game_mafia/assets/games/mafia/images/cards/white_q.png`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_out.png`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_role.webp`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_setting.webp`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_setting_black.png`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_setting_white.png`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_tip.webp`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_tip_book.png`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_tip_bulb.webp`
- `packages/game_mafia/assets/games/mafia/images/icons/icon_tip_light.webp`
- `packages/game_mafia/assets/games/mafia/images/other/dead_message.webp`
- `packages/game_mafia/assets/games/mafia/images/other/exit_revolver.webp`
- `packages/game_mafia/assets/games/mafia/images/other/moon.webp`
- `packages/game_mafia/assets/games/mafia/images/other/result_characters.webp`
- `packages/game_mafia/assets/games/mafia/images/other/reveal_arrow.svg`
- `packages/game_mafia/assets/games/mafia/images/other/sun.webp`
- `packages/game_mafia/assets/games/mafia/images/other/talk_phone.png`
- `packages/game_mafia/assets/games/mafia/images/other/talk_tablet.webp`
- `packages/game_mafia/assets/games/mafia/images/other/vote_box.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_beast.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_citizen.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_cult_leader.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_detective.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_doctor.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_executioner.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_gangster.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_jester.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_madam.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_mafia.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_medium.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_police.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_politician.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_reporter.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_serial_killer.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_soldier.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_spy.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_thief.webp`
- `packages/game_mafia/assets/games/mafia/images/roles/role_icon_vigilante.webp`
- `packages/game_russian_roulette/assets/games/russian_roulette/images/layout_chair.png`
- `packages/game_russian_roulette/assets/games/russian_roulette/images/layout_table.png`
- `packages/game_yut/assets/images/bg_holo_phone.webp`
- `packages/game_yut/assets/images/bg_holo_tablet.webp`
- `packages/game_yut/assets/images/board_holo.webp`
- `packages/game_yut/assets/images/board_oak.webp`
- `packages/game_yut/assets/images/button_book.webp`
- `packages/game_yut/assets/images/button_coin.webp`
- `packages/game_yut/assets/images/piece_blue.webp`
- `packages/game_yut/assets/images/piece_green.webp`
- `packages/game_yut/assets/images/piece_red.webp`
- `packages/game_yut/assets/images/piece_white.webp`
- `packages/game_yut/assets/images/stick_back.webp`
- `packages/game_yut/assets/images/stick_back_backdo.webp`
- `packages/game_yut/assets/images/stick_front.webp`
- `packages/game_yut/assets/images/stick_front_backdo.webp`

## 원본 색상 리터럴이 존재하는 코드 파일 인덱스

아래 130개는 `Color(0x...)` 검색 결과입니다. 토큰 정의, 의미/재질 색상, 비활성 테마 폴백, `pick(role, original)`의 원본 인자도 포함하므로 모두 미적용 UI나 변경 불가능 색상이라는 뜻은 아닙니다. Preview·테스트·생성 파일은 제외합니다. 실제 색상 적용 여부는 호출부의 역할/팔레트 경계로 판단합니다.

| 파일 | 리터럴 수 |
| --- | ---: |
| `lib/game_assets/game_asset_prepare.dart` | 1 |
| `lib/platform/auth/widgets/auth_design.dart` | 12 |
| `lib/platform/auth/widgets/auth_gate.dart` | 1 |
| `lib/platform/auth/widgets/first_launch_guide.dart` | 2 |
| `lib/platform/home/howtoplay/widgets/how_to_play_pieces.dart` | 1 |
| `lib/platform/home/phone/screens/phone_room_join.dart` | 8 |
| `lib/platform/home/phone/screens/phone_room_nickname.dart` | 14 |
| `lib/platform/home/phone/screens/phone_room_waiting.dart` | 5 |
| `lib/platform/home/phone/widgets/phone_game_kick_notice.dart` | 16 |
| `lib/platform/home/phone/widgets/phone_join_scanner.dart` | 4 |
| `lib/platform/home/phone/widgets/phone_room_leave_transition.dart` | 2 |
| `lib/platform/home/phone/widgets/room_code_entry.dart` | 5 |
| `lib/platform/home/store/screens/tablet_store_game_detail.dart` | 1 |
| `lib/platform/home/store/screens/tablet_store_screen.dart` | 78 |
| `lib/platform/home/tablet/screens/tablet_game_detail.dart` | 2 |
| `lib/platform/home/tablet/widgets/detail/game_cinematic.dart` | 66 |
| `lib/platform/home/tablet/widgets/detail/game_detail_parts.dart` | 22 |
| `lib/platform/home/tablet/widgets/detail/game_detail_previews.dart` | 27 |
| `lib/platform/home/tablet/widgets/tablet_book_carousel.dart` | 1 |
| `lib/platform/home/tablet/widgets/tablet_room_panel.dart` | 5 |
| `lib/platform/profile/widgets/phone_profile_menu.dart` | 18 |
| `lib/platform/startup/startup_splash.dart` | 3 |
| `lib/platform/theme/platform_theme.dart` | 28 |
| `packages/game_eleven/lib/game_theme.dart` | 7 |
| `packages/game_eleven/lib/shared/noir/noir_tokens.dart` | 35 |
| `packages/game_eleven/lib/shared/widgets/rule_summary.dart` | 2 |
| `packages/game_eleven/lib/tutorial/eleven_quick_tutorial.dart` | 3 |
| `packages/game_eleven/lib/tutorial/eleven_tutorial.dart` | 8 |
| `packages/game_final_call/lib/game_theme.dart` | 10 |
| `packages/game_final_call/lib/phone/phone_board.dart` | 1 |
| `packages/game_final_call/lib/phone/src/board_state.dart` | 1 |
| `packages/game_final_call/lib/phone/widgets/game_actions.dart` | 5 |
| `packages/game_final_call/lib/phone/widgets/top_bar.dart` | 2 |
| `packages/game_final_call/lib/shared/widgets/party_pop.dart` | 1 |
| `packages/game_final_call/lib/tablet/widgets/result_overlay.dart` | 21 |
| `packages/game_final_call/lib/tutorial/final_call_tutorial.dart` | 10 |
| `packages/game_holdem/lib/game_theme.dart` | 16 |
| `packages/game_holdem/lib/phone/phone_board.dart` | 6 |
| `packages/game_holdem/lib/phone/widgets/top_bar.dart` | 1 |
| `packages/game_holdem/lib/shared/widgets/table_ui.dart` | 6 |
| `packages/game_holdem/lib/tablet/animations/action_motion.dart` | 10 |
| `packages/game_holdem/lib/tablet/screens/table_screen.dart` | 5 |
| `packages/game_holdem/lib/tablet/tablet_board.dart` | 2 |
| `packages/game_kit/lib/core/diagnostics/dev_error_overlay.dart` | 11 |
| `packages/game_kit/lib/core/theme/game_shadow_colors.dart` | 5 |
| `packages/game_kit/lib/core/update/cracked_logo.dart` | 1 |
| `packages/game_kit/lib/mosi_ui/mosi_connection.dart` | 7 |
| `packages/game_kit/lib/mosi_ui/mosi_connection_band.dart` | 2 |
| `packages/game_kit/lib/mosi_ui/mosi_design.dart` | 119 |
| `packages/game_kit/lib/mosi_ui/mosi_game_art.dart` | 259 |
| `packages/game_kit/lib/mosi_ui/mosi_game_art_holdem_cover.dart` | 8 |
| `packages/game_kit/lib/mosi_ui/mosi_game_art_yut_covers.dart` | 772 |
| `packages/game_kit/lib/mosi_ui/mosi_game_modal.dart` | 26 |
| `packages/game_kit/lib/mosi_ui/mosi_motion.dart` | 1 |
| `packages/game_kit/lib/penalty/roulette.dart` | 39 |
| `packages/game_kit/lib/phone/animations/card_receive_animation.dart` | 5 |
| `packages/game_kit/lib/phone/widgets/exit_modal.dart` | 7 |
| `packages/game_kit/lib/phone/widgets/game_action_tour.dart` | 4 |
| `packages/game_kit/lib/phone/widgets/result_dialog.dart` | 1 |
| `packages/game_kit/lib/phone/widgets/ripple_dialog.dart` | 1 |
| `packages/game_kit/lib/phone/widgets/rotate_hint.dart` | 1 |
| `packages/game_kit/lib/phone/widgets/rulebook_dialog.dart` | 1 |
| `packages/game_kit/lib/player_layouts/widgets/player_layout_editor.dart` | 3 |
| `packages/game_kit/lib/recovery/widgets/game_connection_led.dart` | 7 |
| `packages/game_kit/lib/recovery/widgets/game_interruption_layer.dart` | 8 |
| `packages/game_kit/lib/recovery/widgets/game_reconnect_screen.dart` | 5 |
| `packages/game_kit/lib/rulebook/game_rule_summary.dart` | 1 |
| `packages/game_kit/lib/shared/animations/mat_unroll_animation.dart` | 3 |
| `packages/game_kit/lib/shared/widgets/game_announcement_layer.dart` | 3 |
| `packages/game_kit/lib/shared/widgets/time_up_warning.dart` | 3 |
| `packages/game_kit/lib/tablet/animations/card_deal_animation.dart` | 3 |
| `packages/game_kit/lib/tablet/animations/deck_showcase_shuffle_animation.dart` | 2 |
| `packages/game_kit/lib/tablet/widgets/game_rulebook_dialog.dart` | 3 |
| `packages/game_kit/lib/tablet/widgets/game_settings_dialog.dart` | 17 |
| `packages/game_kit/lib/tutorial/game_tutorial.dart` | 33 |
| `packages/game_kit/lib/widgets/game_exit_route.dart` | 10 |
| `packages/game_liars_poker/lib/game_liars_poker.dart` | 1 |
| `packages/game_liars_poker/lib/game_theme.dart` | 26 |
| `packages/game_liars_poker/lib/phone/screens/game_screen.dart` | 1 |
| `packages/game_liars_poker/lib/phone/src/board_state.dart` | 1 |
| `packages/game_liars_poker/lib/phone/widgets/hand_card_stack.dart` | 7 |
| `packages/game_liars_poker/lib/phone/widgets/my_profile_plate.dart` | 7 |
| `packages/game_liars_poker/lib/phone/widgets/penalty_status.dart` | 2 |
| `packages/game_liars_poker/lib/phone/widgets/timeout_notice.dart` | 5 |
| `packages/game_liars_poker/lib/phone/widgets/truth_count_hint.dart` | 19 |
| `packages/game_liars_poker/lib/phone/widgets/turn_timer.dart` | 6 |
| `packages/game_liars_poker/lib/shared/widgets/card_face_view.dart` | 12 |
| `packages/game_liars_poker/lib/shared/widgets/pressable_button.dart` | 17 |
| `packages/game_liars_poker/lib/shared/widgets/rule_summary.dart` | 8 |
| `packages/game_liars_poker/lib/shared/widgets/wood_table_background.dart` | 8 |
| `packages/game_liars_poker/lib/tablet/animations/round_start_reveal.dart` | 8 |
| `packages/game_liars_poker/lib/tablet/animations/truth_lie_shuffle_animation.dart` | 1 |
| `packages/game_liars_poker/lib/tablet/src/board_state.dart` | 2 |
| `packages/game_liars_poker/lib/tablet/widgets/penalty_skipped_notice.dart` | 6 |
| `packages/game_liars_poker/lib/tablet/widgets/result.dart` | 5 |
| `packages/game_liars_poker/lib/tutorial/liars_quick_tutorial.dart` | 11 |
| `packages/game_liars_poker/lib/tutorial/liars_tutorial.dart` | 18 |
| `packages/game_mafia/lib/game_theme.dart` | 14 |
| `packages/game_mafia/lib/phone/phone_board.dart` | 2 |
| `packages/game_mafia/lib/phone/widgets/execution_view.dart` | 3 |
| `packages/game_mafia/lib/phone/widgets/night_action_view.dart` | 3 |
| `packages/game_mafia/lib/phone/widgets/result_view.dart` | 3 |
| `packages/game_mafia/lib/phone/widgets/role_card_layer.dart` | 4 |
| `packages/game_mafia/lib/phone/widgets/spectator_roster_view.dart` | 3 |
| `packages/game_mafia/lib/shared/models/role.dart` | 1 |
| `packages/game_mafia/lib/shared/widgets/flip_card.dart` | 1 |
| `packages/game_mafia/lib/shared/widgets/noir.dart` | 5 |
| `packages/game_mafia/lib/tablet/screens/day_view.dart` | 2 |
| `packages/game_mafia/lib/tablet/screens/execution_view.dart` | 3 |
| `packages/game_mafia/lib/tablet/screens/game_layout.dart` | 2 |
| `packages/game_mafia/lib/tablet/screens/noir_table.dart` | 3 |
| `packages/game_mafia/lib/tablet/screens/phase_views.dart` | 2 |
| `packages/game_mafia/lib/tablet/screens/result_view.dart` | 3 |
| `packages/game_mafia/lib/tablet/widgets/role_setup_card.dart` | 10 |
| `packages/game_russian_roulette/lib/game_russian_roulette.dart` | 1 |
| `packages/game_russian_roulette/lib/src/phone.dart` | 17 |
| `packages/game_russian_roulette/lib/src/preview.dart` | 6 |
| `packages/game_russian_roulette/lib/src/rule_summary.dart` | 5 |
| `packages/game_russian_roulette/lib/src/stage.dart` | 3 |
| `packages/game_russian_roulette/lib/src/tablet.dart` | 1 |
| `packages/game_russian_roulette/lib/src/theme.dart` | 16 |
| `packages/game_russian_roulette/lib/src/tutorial.dart` | 2 |
| `packages/game_template/lib/game_theme.dart` | 1 |
| `packages/game_yut/lib/game_yut.dart` | 1 |
| `packages/game_yut/lib/src/board.dart` | 7 |
| `packages/game_yut/lib/src/hanji.dart` | 56 |
| `packages/game_yut/lib/src/phone.dart` | 18 |
| `packages/game_yut/lib/src/tablet.dart` | 10 |
| `packages/game_yut/lib/src/theme.dart` | 41 |
| `packages/game_yut/lib/src/widgets.dart` | 29 |
