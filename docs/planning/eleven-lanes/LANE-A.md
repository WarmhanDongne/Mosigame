# ELEVEN v2 레인 A · 휴대폰 화면 (#248)

먼저 `docs/planning/eleven-lanes/LANES-COMMON.md`를 읽고 그 규칙을 모두 따른다.
작업 트리: `~/Developer/projects/project00-lanes/v2-lane-a`, 브랜치 `eleven-v2/lane-a-phone`.

## 1. 목표

현재 휴대폰 화면(v1 시안 A, 토스트 기반)을 디자인 캔버스 Page 1의 새 휴대폰 화면(v2)으로 바꾼다.
가로 844×390 기준. 기존 동작(로컬 선택·제출 명령·예비 `timeout_turn`·퇴장 창·복구 레이어·
승부 없는 종료 시 방 복귀·다시하기)은 유지한다. 한국어로 먼저 완성한다(번역은 병합 단계).

## 2. 수정 가능 경로

- `packages/game_eleven/lib/phone/**` (새 파일 `lib/phone/src/v2_copy.dart` 포함)
- `packages/game_eleven/test/phone/**`
- `docs/planning/eleven-lanes/LOG-A.md`
- `packages/game_eleven/review_out/v2-lane-a/**` (git 제외)

## 3. 먼저 읽을 것

1. `docs/design/eleven/v2/README.md` 1절 휴대폰 표, 2절(01 차례 전환), 3절(차례 배경·낸 순서)
2. 휴대폰 보드 전부: `NoirPhone*`, `NoirStyled*` (`docs/design/eleven/v2/boards/`)
3. `docs/engineering/ELEVEN_GAME_CONTRACT.md` 3절(무승부), 4.2절(`played`), 7절(화면 대응)
4. 현재 코드: `lib/phone/phone_board.dart`, `lib/phone/noir_view.dart`, `lib/phone/src/board_state.dart`,
   `lib/phone/providers/game_stage.dart`(`resolveElevenPhoneScreen`), `lib/phone/widgets/**`, `lib/shared/**`

## 4. 만들 것

1. **화면 결정** `resolveElevenPhoneScreen`을 v2 ID로 바꾼다(P01–P10, G1–G7, 차례 배경 플래그).
   - 지운다: G8(최종 동점 뽑기), 옛 P07(후공 제출 완료 대기)·P08(결과 전환), `finalTie` 분기.
   - G6: 후공 제출이 반영된 뒤(`secondSubmit`에서 두 색 모두 공개 또는 `roundResult`) 두 휴대폰 공통.
   - P06: 본인 `submission.auto`면 `ElevenV2PhoneMotion.timeoutHold`(1.5초) 보여 준 뒤 G6.
   - P07: 제출 phase이고 본인 `tiles` 길이 1(R11).
   - P08/P09: `finishReason: winner`, 본인 승/패. P10: `pub.isDraw`(무승부, A·B 공통 화면).
   - G7: 조기 종료 안내.
2. **차례 배경**(P05-C / P03-D / P-Turn): 본인 = `turnUid`면 무대 `ElevenV2Colors.turnCream`,
   아니면 `turnInk`(무늬 없음). 상태 칩·제출 버튼 색도 보드대로. 차례가 바뀔 때 P-Turn 연출
   (`ElevenV2TurnMotion.duration`, 칩 ±`phoneShakeOffset`, 제출 버튼 `phoneSubmitPop`, 진동 1회)을 한 번.
   뽑기·안내 화면(P01, G1–G7)과 종료 화면(P08–P10)의 배경은 각 보드를 따른다.
3. **흑 타일 테두리**: 크림 테두리 + 바깥 먹선(README 3절). 공유 `noir_tile.dart`로 표현이 안 되면
   레인 안 래퍼로 감싸고, 공유 위젯 변경이 필요하면 공유 파일 요청.
4. **낸 순서 배지**: 쓴 타일 오른쪽 위 빨강 번호(`private.playOrderOf(tile)`). 서버가 `played`를
   보내기 전(레인 C 병합 전)에는 배지가 없어도 오류 없이 그린다.
5. **화면별 마크업**: 각 보드의 상단 바(플레이어 칩·상태 칩·규칙 `?`·나가기), 손패 2줄(흑
   `[0,2,4,6,8,11]`, 백 `[1,3,5,7,9]`), 오른쪽 패널, 안내 카드(P01·G1–G7), 종료 화면(P08–P10)을 보드
   배치대로 맞춘다. 문구는 보드 원문.
6. 작은 화면(667×375)과 12자 이상 닉네임에서 넘침 없이 그린다(말줄임).

## 5. 테스트와 검수 산출물

- `test/phone/screen_widget_test.dart` 등: P01–P10, G1–G7, P05-C/P03-D 각각 대표 상태를 서버 snapshot으로
  그려 핵심 문구·버튼 활성·숫자 비공개(상대 숫자 없음)·차례 배경 색을 확인한다. P02 제출 → 명령 호출,
  P03 제출 잠김, P06 1.5초 뒤 G6, P07 마지막 타일 제출, P10 무승부가 방 자동 복귀를 하지 않음을 포함한다.
- 기존 테스트 중 v1 화면 ID·G8·옛 P07/P08을 확인하던 것은 v2 기준으로 바꾸고, 바꾼 이유를 LOG에 적는다.
  제출·시간 초과·퇴장·복구 동작 테스트는 지우거나 약하게 바꾸지 않는다.
- `test/phone/review_capture_test.dart`: `review_out/v2-lane-a/`에 P01–P10, G1–G7, P03-D, P05-C,
  `P02-small`·`P05-small`(667×375). 모션: P-Turn 상대→내 차례 `P-Turn-00000/00250/00500/00700`.
- LANES-COMMON 9절 검증을 모두 실행하고 LOG-A.md에 남긴 뒤 "검수 요청: 예".

## 6. 완료 기준

- 위 화면이 보드 구조·색·문구대로 그려지고 위젯 테스트가 있다.
- `finalTie`·G8 사용이 `lib/phone/**`에 없다.
- 디자인 가드 허용 목록에 새 항목 없음. 패키지 테스트·analyze·format·경계 검사 PASS, 레인 밖 변경 없음.
- Claude 검수 PASS(REVIEW-A.md).
