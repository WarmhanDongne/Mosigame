# REVIEW-B · 레인 B 태블릿 화면 검수 (#248)

## 2026-11-29 08:05 KST · 1회차 · 판정 FIX (3건)

- 대상: `~/Developer/projects/project00-lanes/v2-lane-b` / `eleven-v2/lane-b-tablet` / HEAD `4ade9597`, 미커밋 변경
  (LOG-B 07:41·07:44 "검수 요청: 예")
- 바뀐 파일: `lib/tablet/{providers/game_stage,src/board_state,src/phase_clock,src/v2_copy,tablet_board,widgets/draw_grid,widgets/noir_board}.dart`,
  `test/tablet/*` 8개, `LOG-B.md`. 소유권(LANE-B 2절) 밖 변경 없음. 디자인 가드 허용 목록 비어 있음.

### Claude 재실행

| 명령 | 결과 |
| --- | --- |
| `packages/game_eleven`: `flutter test --no-pub` | PASS 177 · skip 37(검수 캡처), exit 0 |
| 루트: `flutter analyze --no-pub packages/game_eleven` | No issues, exit 0 |
| `dart format --output=none --set-exit-if-changed lib/tablet test/tablet` | 0 changed, exit 0 |
| 실행 전후 `git status --porcelain` | 동일 |
| 검수 이미지 | `review_out/v2-lane-b/` 39장 |

### 확인된 것 (PASS)

- 화면 결정: T11·T12·T13-B·`finalTie` 없음. `pub.isDraw`를 `isNaturalGameResult`보다 먼저 봐 T13-D-N에 머묾(방 자동 복귀 없음).
  수동·인원 부족은 `closing`.
- 숫자·점수 비공개: 본 게임 칸·남은 타일은 색만. 점수는 T13-N·T13-D-N `최종 점수`에서만. 남은 타일 수는 history 색 + 현재 라운드
  공개 색으로 계산(T09 캡처 4라운드 후 7장 합 일치).
- 선공 뽑기 11장(`elevenDrawSlotCount`), 6+5 배치, 차례 쪽 크림·링. 뽑기 → 본게임 연결 프레임 00000–06240.
- 링 타이머: 서버 `turnDeadlineAt` 기준, 51000 프레임 경고 색, 0초 사라짐.
- `phase_clock`: `drawReveal` 1,830ms(= flip 400 + 딤 200 + 팝 130 + 유지 900 + 아웃 200), `roundResult` 2,100ms
  (`ElevenV2NextRoundMotion.resultEnd`). 모두 토큰 합으로 계산, 서버 deadline·입력과 무관. LANE-B 4.6이 허용한 변경이며 LOG에 이유 있음.
- 규칙 창 문구: `rulebookMarkdown`의 01·03·04·05가 `NoirTabletRules*` 보드 원문과 일치, 02는 기존 유지.
- 설정 창: develop과 같은 `TabletGameSettingsDialog` 연결(LOG 확인).

### FIX-1 · 전적 칸 WIN/LOSE 표기와 '선' 표식이 보드와 다름

- 위치: `lib/tablet/widgets/noir_board.dart` `_roundColumn`(현재 `if (!big && entry != null)` 표기 1개).
- 보드(`T09NR-ap4x`, `T04N-d74e`):
  - 지난 라운드 칸마다 **표기 2개** — 각 사람 자기 결과. 위쪽 사람(seat 1) 것은 `.wl.b`(`bottom: calc(50% + 136px)`, 180° 회전),
    아래쪽 사람(seat 0) 것은 `.wl.a`(`top: calc(50% + 136px)`). 색 WIN `.wl.w` #e23a3a, LOSE `.wl.l` #8f8576, DRAW `.wl.d` #141414 →
    `ElevenV2Colors.win`·`mutedOnDim`·`ElevenNoirColors.ink` 등 기존 토큰. 글자 20px Stencil 700(`ElevenNoirText`).
  - 현재는 seat 0 기준 표기 1개만, 회전 없이 가운데에 있어 위쪽 사람은 자기 결과와 반대인 문구를 본다.
  - 각 칸의 그 라운드 선공 타일 왼쪽 위에 빨강 **'선' 표식**(`.sun`, 큰 칸·작은 칸 크기 다름). 다음 라운드 선공이 정해진 빈 칸에는
    `sunIn`. 현재 구현에 없음. 선공은 history의 `firstUid`(또는 해당 라운드 기록)에서 가져온다.
- 문구: 'WIN'·'LOSE'·'DRAW'를 문자열로 쓰지 말고 `ElevenTabletV2Copy.win/lose/draw`, '선'은 보드 원문으로 `v2_copy.dart`에 추가.
- 테스트: `screen_widget_test`에 칸별 표기 2개(위쪽 회전)·선 표식 위치를 key로 확인하는 단언 추가.

### FIX-2 · 검수 이미지 누락

- LANE-B 5절은 README 1절의 모든 ID 캡처를 요구한다. 없는 것: `F4B`(자리 띠, 뽑기 picks 0·1 각각 `F4B-a`·`F4B-b`),
  `RulesWindow-01`·`-03`·`-04`·`-05`, `Settings`. 남은 타일 표기는 T04-N으로 대신한다(추가 불필요).
- 규칙 창·설정 창은 실제 `_openRules`·`_openSettings`로 연 상태를 찍는다.

### FIX-3 · 화면 문구 직접 문자열

- `noir_board.dart:844` `'무승부'` 등 위젯 안 한국어·영문 직접 문자열을 `ElevenScreenCopy`(있으면) 또는 `v2_copy.dart` 상수로 옮긴다
  (LANES-COMMON 5절). `grep -nE "'[가-힣A-Z]{2,}" lib/tablet/**/*.dart`로 남은 것을 확인한다(`v2_copy.dart` 제외).

### 참고 (FIX 아님)

- 보드 `T09NR`·`T04N`의 `.sc`(점수 64px)는 "점수는 태블릿에 그리지 않는다"(LANES-COMMON 5절·규칙 창 01)와 충돌한다. 레인이 점수를 그리지
  않은 판단이 맞다. 다음 LOG에 "보드 `.sc`와 규칙 충돌 → 규칙 따름"을 적는다.
- 진행 중 옛 9장 뽑기(TEST 배포 직후에만 존재)는 태블릿이 11칸을 그려 9·10번 칸을 고르면 서버가 `invalidSlot`으로 거절한다. 클라이언트는
  배치 길이를 모른다(server-only). TEST 배포 전 진행 중 방을 정리하는 것으로 처리하고 코드 변경은 하지 않는다.
- `roundResult` 2.1s에 `complete_phase` → 서버 다음 라운드 deadline이 시작되고, T09 링은 3.8s에 그려진다. 링이 약 58s에서 시작하는 것은
  계약("연출이 deadline을 늦추지 않는다")대로다.
- 공유 파일 요청(`game_copy.dart` 이관, `timing.dart` 정리, 시스템 맵)은 병합 때 Claude가 반영한다.

### 다음

"REVIEW-B.md 반영": FIX-1·2·3만 고치고 LANES-COMMON 9절 검증·`review_out` 재생성 후 LOG-B에 "검수 요청: 예".

## 2026-11-29 08:30 KST · 2회차 · 판정 PASS

- 대상: LOG-B 08:19 "REVIEW-B 1회차 FIX 3건 반영"·08:21 "검수 캡처 참가자 상태와 최종 검증 확인", HEAD `4ade9597` 미커밋 변경.
  공유 파일 변경 없음(`ElevenNoirText.firstBadge`·`firstBadge` 토큰은 S0 기준에 이미 있음).

### Claude 재실행

| 명령 | 결과 |
| --- | --- |
| `packages/game_eleven`: `flutter test --no-pub` | PASS 178 · skip 38(검수 캡처), exit 0 |
| 루트: `flutter analyze --no-pub packages/game_eleven` | No issues, exit 0 |
| `dart format --output=none --set-exit-if-changed lib/tablet test/tablet` | 0 changed, exit 0 |
| 실행 전후 `git status --porcelain` | 동일 |
| 디자인 가드 허용 목록 | 비어 있음 |
| 검수 이미지 | 46장 |

### FIX 판정

| 항목 | 판정 | 근거 |
| --- | --- | --- |
| FIX-1 전적 표기·선 표식 | PASS | `_historyResult`가 칸마다 seat 1(180° 회전, 위)·seat 0(아래) 각자 결과를 그림. WIN `ElevenV2Colors.win`·LOSE `mutedOnDim`·DRAW `ink`. T09-N-R-03400에서 위·아래 표기가 서로 반대로 맞음. `_firstBadge`가 history `firstUid` 타일 왼쪽 위에 '선'(큰 칸·작은 칸 크기 구분), 위쪽 사람이 선공인 경우 테스트 있음 |
| FIX-2 검수 이미지 | PASS | `F4B-a`·`F4B-b`, `RulesWindow-01/03/04/05`, `Settings` 추가. 규칙·설정은 실제 열기 함수로 캡처. RulesWindow-04 문구 = 보드 원문 |
| FIX-3 직접 문자열 | PASS | `lib/tablet/**`(`v2_copy.dart` 제외)에 한국어·영문 화면 문자열 없음. `firstBadge`·`finalDraw`·`remainingSeconds` 추가(병합 때 4개 언어 이관) |

### 병합 때 Claude가 할 것 (FIX 아님)

- `test/tablet/screen_fixtures.dart` history 픽스처가 모든 라운드 `firstUid: 'a'`라 "이긴 사람이 다음 선공" 규칙과 맞지 않는다(T09 캡처의 '선'
  표식이 모두 아래쪽). 코드는 history `firstUid`를 그대로 쓰므로 정상이며, 병합 뒤 픽스처를 결과에 맞는 `firstUid`로 고치고 캡처를 다시 만든다.
- LOG 보드·규칙 충돌 기록(`.sc` 점수 → 규칙 따름) 확인.

### 결론

레인 B 검수 PASS. 레인 A·B·C 모두 PASS — 병합 단계로 넘어간다.
