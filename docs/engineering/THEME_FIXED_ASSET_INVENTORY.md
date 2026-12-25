# 테마 고정 에셋과 의미 색상 목록

확인: 2026-12-09 / #341 / jinsung. 2026-12-26에 없어진 파일을 목록에서 지웠습니다. 파일 존재 목록이며 실제 번들 포함·화면 사용 여부를 뜻하지 않습니다. 과거 버전 game-assets도 포함합니다.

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
| `packages/game_liars_poker/lib/shared/widgets/card_face_view.dart` | 진실/거짓 및 카드 심볼의 의미. |
| `packages/game_kit/lib/mosi_ui/mosi_game_art.dart` | 게임 표지 아트·로고 고유색. UI 배경/버튼과 별도. |
| `packages/game_kit/lib/mosi_ui/mosi_game_art_yut_covers.dart` | 윷놀이 에디션 일러스트. 사용자 요청으로 개별 수정 보류. |
| `packages/game_yut/lib/src/hanji.dart` | 한지/민화 재질·그림. 사용자 요청으로 개별 수정 보류. |

## 이미지/벡터 파일 전체 목록

총 102개. 각 상대 경로는 저장소 루트 기준입니다.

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
- `packages/game_final_call/assets/games/final_call/images/layout/chair.webp`
- `packages/game_final_call/assets/games/final_call/images/layout/table.webp`
- `packages/game_final_call/assets/games/final_call/images/modal/modal_image_door.webp`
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
- `packages/game_kit/assets/images/covers/strategy_yut_cover.png`
- `packages/game_kit/assets/images/covers/strategy_yut_cover.svg`
- `packages/game_kit/assets/images/covers/strategy_yut_edition_cover.webp`
- `packages/game_kit/assets/images/covers/strategy_yut_edition_cover.svg`
- `packages/game_kit/assets/images/covers/yut_cover.webp`
- `packages/game_kit/assets/images/covers/yut_cover.svg`
- `packages/game_kit/assets/images/phone_result/border_crown.webp`
- `packages/game_kit/assets/images/reconnect/game_controller.webp`
- `packages/game_kit/assets/images/reconnect/star.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/button/button_fold.png`
- `packages/game_liars_poker/assets/games/liars_poker/images/cards/card_count.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_out.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_role.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_role_phone.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/icons/icon_setting.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/layout/layout_chair.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/layout/layout_table.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/modal/modal_image_door.webp`
- `packages/game_liars_poker/assets/games/liars_poker/images/other/stamp.webp`
- `packages/game_russian_roulette/assets/games/russian_roulette/images/layout_chair.webp`
- `packages/game_russian_roulette/assets/games/russian_roulette/images/layout_table.webp`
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

아래 90개는 `Color(0x...)` 검색 결과입니다. 토큰 정의, 의미/재질 색상, 비활성 테마 폴백, `pick(role, original)`의 원본 인자도 포함하므로 모두 미적용 UI나 변경 불가능 색상이라는 뜻은 아닙니다. Preview·테스트·생성 파일은 제외합니다. 실제 색상 적용 여부는 호출부의 역할/팔레트 경계로 판단합니다.

| 파일 | 리터럴 수 |
| --- | ---: |
| `lib/game_assets/game_asset_prepare.dart` | 1 |
| `lib/platform/auth/widgets/auth_design.dart` | 12 |
| `lib/platform/auth/widgets/auth_gate.dart` | 1 |
| `lib/platform/auth/widgets/first_launch_guide.dart` | 2 |
| `lib/platform/home/phone/screens/phone_room_waiting.dart` | 5 |
| `lib/platform/home/phone/widgets/phone_game_kick_notice.dart` | 16 |
| `lib/platform/home/phone/widgets/phone_join_scanner.dart` | 4 |
| `lib/platform/home/phone/widgets/phone_room_leave_transition.dart` | 2 |
| `lib/platform/home/phone/widgets/room_code_entry.dart` | 5 |
| `lib/platform/home/tablet/widgets/tablet_book_carousel.dart` | 1 |
| `lib/platform/home/tablet/widgets/tablet_room_panel.dart` | 5 |
| `lib/platform/startup/startup_splash.dart` | 3 |
| `lib/platform/theme/platform_theme.dart` | 28 |
| `packages/game_eleven/lib/game_theme.dart` | 7 |
| `packages/game_eleven/lib/shared/noir/noir_tokens.dart` | 35 |
| `packages/game_eleven/lib/shared/widgets/rule_summary.dart` | 2 |
| `packages/game_final_call/lib/game_theme.dart` | 10 |
| `packages/game_final_call/lib/phone/phone_board.dart` | 1 |
| `packages/game_final_call/lib/phone/src/board_state.dart` | 1 |
| `packages/game_final_call/lib/phone/widgets/game_actions.dart` | 5 |
| `packages/game_final_call/lib/phone/widgets/top_bar.dart` | 2 |
| `packages/game_final_call/lib/shared/widgets/party_pop.dart` | 1 |
| `packages/game_kit/lib/core/diagnostics/dev_error_overlay.dart` | 11 |
| `packages/game_kit/lib/core/theme/game_shadow_colors.dart` | 5 |
| `packages/game_kit/lib/core/update/cracked_logo.dart` | 1 |
| `packages/game_kit/lib/mosi_ui/mosi_connection.dart` | 7 |
| `packages/game_kit/lib/mosi_ui/mosi_connection_band.dart` | 2 |
| `packages/game_kit/lib/mosi_ui/mosi_design.dart` | 119 |
| `packages/game_kit/lib/mosi_ui/mosi_game_art.dart` | 259 |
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
| `packages/game_liars_poker/lib/tablet/widgets/result.dart` | 5 |
| `packages/game_liars_poker/lib/tutorial/liars_quick_tutorial.dart` | 11 |
| `packages/game_liars_poker/lib/tutorial/liars_tutorial.dart` | 18 |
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
