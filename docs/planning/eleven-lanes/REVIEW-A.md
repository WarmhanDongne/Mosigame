# REVIEW-A · 레인 A 휴대폰 화면 검수 (#248)

## 2026-11-29 07:10 KST · 1회차 · 판정 FIX (2건)

- 대상: `~/Developer/projects/project00-lanes/v2-lane-a` / `eleven-v2/lane-a-phone` / HEAD `4ade9597`, 미커밋 변경
  (LOG-A 06:56 "검수 요청: 예")
- 바뀐 파일: `lib/phone/{noir_view,providers/game_stage,src/board_state,src/v2_copy,widgets/tile_rack}.dart`,
  `test/phone/*` 6개, `LOG-A.md`. 소유권(LANE-A 2절) 밖 변경 없음. 디자인 가드 허용 목록 비어 있음(새 항목 없음).

### Claude 재실행

| 명령 | 결과 |
| --- | --- |
| `packages/game_eleven`: `flutter test --no-pub` | PASS 166 · skip 27(검수 캡처), exit 0 |
| 루트: `flutter analyze --no-pub packages/game_eleven` | No issues, exit 0 |
| `dart format --output=none --set-exit-if-changed lib/phone test/phone` | 0 changed, exit 0 |
| 실행 전후 `git status --porcelain` | 동일 |
| 검수 이미지 | `review_out/v2-lane-a/` 25장(P01–P10, G1–G7, P03-D, P05-C, P02/P05-small, P-Turn 4프레임) 확인 |

### 확인된 것 (PASS)

- 화면 ID: G8·옛 P07/P08·`finalTie` 사용이 `lib/phone/**`에 없음. P10은 `pub.isDraw`를 먼저 보고 결과 화면에 머묾(방 자동 복귀 없음,
  `game_stage_test` 고정). 수동·인원 부족 종료는 `closing` 유지.
- REVIEW-C 참고 항목: `noir_view.dart`의 `pub.winnerUid ?? pub.draw?.winnerUid` 대체값 삭제됨.
- 차례 배경: P03-D `#1f1e1d`, P05-C `#efe6d6` 정확. P-Turn 00000/00250/00500/00700 배경이 1f1e1d → 87827a(중간) → efe6d6 → efe6d6로
  0.5s linear. 칩 흔들림·제출 버튼 팝·진동 1회, 복원(`_previousPhase == null`)·동작 줄이기는 연출 없이 최종 상태.
- 낸 순서 배지: `private.playOrderOf`만 사용, `played` 없으면 배지 없음(테스트 있음). P04·P06 배지 순서 정상.
- 숫자 비공개: 상대 숫자 표시 없음. 문구: `ElevenScreenCopy` 우선, 이름 자리는 닉네임(`$who`), 보드 전용 문구 6개는 `v2_copy.dart`.
- 기존 동작 테스트: 제출 1회 명령, P03 잠김, P07 마지막 타일 제출, 퇴장·복구(`phone_board` 쪽 테스트 무변경) 유지. 삭제·교체된 테스트는
  v1 화면 ID·G8·토스트 흐름 대상이며 LOG에 이유 있음.

### FIX-1 · 선공 자동 제출 뒤 G6가 아니라 P04로 가야 함

- 위치: `lib/phone/providers/game_stage.dart` `resolveElevenPhoneScreen`의 `case ElevenPhoneStage.firstSubmitted`
  (`autoHoldElapsed ? g6RoundResultWait : p06AutoSubmitted`).
- 문제: 선공이 시간 초과로 자동 제출되면 1.5초 뒤 G6 "결과 확인 중 · 태블릿에서 결과를 확인해요"가 나온다. 그 시점은 후공이 아직
  고르는 중이다. G6 보드 제목은 "후공 제출 직후 두 휴대폰 공통", P04 보드는 "후공 차례 · 상대가 고르는 중이에요"라서 P04가 맞다.
  README의 "P06 1.5초 뒤 G6"은 후공 자동 제출(또는 두 색 공개 이후) 기준으로 읽는다.
- 수정: `firstSubmitted`에서 자동 제출이고 hold가 끝났으면 일반 선공 제출과 같은 규칙을 따른다 — 두 색이 모두 공개됐으면 G6, 아니면 P04.
  (함수 위쪽 공통 P06 분기는 그대로.)
- 테스트: `screen_test.dart`에 "선공 자동 제출 → P06 → hold 뒤 P04 → 후공 제출(두 색 공개) 뒤 G6" 추가. 후공 자동 제출 → P06 → G6
  기존 단언 유지.

### FIX-2 · 16:9 등 비율이 다른 화면에서 차례 배경이 화면 전체를 채우지 않음

- 위치: `lib/phone/noir_view.dart` — 차례 배경 `ColoredBox`가 `FittedBox` 안 844×390 무대에만 있고, 바깥은
  `board_state.dart` `Scaffold(backgroundColor: ElevenNoirColors.table)`이다.
- 문제: 667×375 같은 기기에서 내 차례(크림) 무대 위아래로 먹색 띠가 생긴다. P02-small·P05-small 캡처는 테스트용 기본 `Scaffold`
  (분홍빛 흰색 254,247,255) 위에서 찍혀 실제 띠 색을 보여 주지 못한다.
- 수정: 차례 배경(같은 `Color.lerp`·같은 `turnProgress`)을 `FittedBox` 바깥, 화면 전체를 채우는 층으로 옮기거나 같은 값을 바깥 배경에도
  준다. 뽑기·안내·종료 화면은 지금처럼 보드 배경. 숫자 색 금지 규칙 그대로(토큰만).
- 검수 이미지: `P02-small`·`P05-small`을 실제 휴대폰 배경 층이 포함되도록 다시 찍고, 상대 차례 작은 화면 `P03-D-small`을 추가한다.
  위아래 띠가 무대 배경과 같은 색이어야 한다.

### 참고 (FIX 아님)

- P05-C 오른쪽 패널은 P05 보드 문구("이 타일을 낼까요?", "제출하면 취소할 수 없어요")를 쓴다. P05-C 보드는 "선택한 타일"만 있고 안내
  한 줄이 없다. 같은 상태의 두 보드가 문구만 다르며, 배경 연구 보드인 P05-C보다 P05 문구를 따른 판단을 인정한다.
- P-Turn 00000 프레임에서 문구·타이머는 이미 새 차례 내용이고 색만 전환된다. 보드 키프레임(`stBg`·`barC`·`subC`)이 색만 다루므로 허용.
- 픽스처 닉네임이 'A'·'B'라 좌석 글자와 구분되지 않는다. 다음 반복 때 한 픽스처만 실제 닉네임(예 '하준')으로 바꾸면 이름 자리/좌석 글자
  검수가 쉬워진다(선택).
- 공유 파일 요청(`v2_copy.dart` 6개 → `game_copy.dart` 4개 언어)은 병합 때 Claude가 반영한다.

### 다음

"REVIEW-A.md 반영": FIX-1·FIX-2만 고치고, LANES-COMMON 9절 검증과 `review_out` 재생성 후 LOG-A에 "검수 요청: 예".

## 2026-11-29 07:45 KST · 2회차 · 판정 PASS

- 대상: LOG-A 07:34 "REVIEW-A 1회차 FIX-1·FIX-2 반영", HEAD `4ade9597` 미커밋 변경.

### Claude 재실행

| 명령 | 결과 |
| --- | --- |
| `packages/game_eleven`: `flutter test --no-pub` | PASS 168 · skip 28(검수 캡처), exit 0 |
| 루트: `flutter analyze --no-pub packages/game_eleven` | No issues, exit 0 |
| `dart format --output=none --set-exit-if-changed lib/phone test/phone` | 0 changed, exit 0 |
| 실행 전후 `git status --porcelain` | 동일 |
| 검수 이미지 | 26장(`P03-D-small` 추가) |

### FIX 판정

| 항목 | 판정 | 근거 |
| --- | --- | --- |
| FIX-1 선공 자동 제출 | PASS | `firstSubmitted`에서 자동 제출 전용 G6 분기 삭제 → 공통 P06 hold 뒤 두 색 공개 전 P04, 공개 뒤 G6. `screen_test` "first auto submission returns to P04 until the second color arrives"가 P06 → P04 → G6 고정, 후공 자동 제출 → G6 기존 단언 유지 |
| FIX-2 차례 배경 전체 채움 | PASS | `noir_view.dart`가 같은 `turnBackground`(같은 `Color.lerp`·`turnProgress`)를 `FittedBox` 바깥 `ColoredBox`에도 칠함. 차례 단계가 아니거나 종료 화면이면 기존 `ElevenNoirColors.table`. 667×375 여백 픽셀: P02-small·P05-small `#efe6d6`, P03-D-small `#1f1e1d` — 무대 배경과 같음 |

1회차 PASS 항목에는 영향 없음(변경 파일이 `game_stage`·`noir_view`·테스트 3개로 한정). 참고 항목(P05-C 문구, 픽스처 닉네임)은 그대로 둔다.

### 결론

레인 A 검수 PASS. 병합은 레인 B 검수 뒤 세 레인 함께(하준 결정 2026-11-29).
