# ELEVEN v2 레인 B · 태블릿 화면·모션 v2 (#248)

먼저 `docs/planning/eleven-lanes/LANES-COMMON.md`를 읽고 그 규칙을 모두 따른다.
작업 트리: `~/Developer/projects/project00-lanes/v2-lane-b`, 브랜치 `eleven-v2/lane-b-tablet`.

## 1. 목표

현재 태블릿 화면(v1 시안 A: 상단 정보 칩·토스트·시간바·최종 동점 뽑기)을 디자인 캔버스 Page 1의 새
태블릿 UI(v2: 마주 앉기, 가운데 11칸 전적판, 차례 쪽 크림/대기 쪽 먹색, 링 타이머, 딤→문구→언딤)로
바꾼다. 가로 1194×834 기준. 태블릿 진행(`complete_phase`·`timeout_turn` 호출 시점), 소리 신호
(`lib/tablet/src/sound_cues.dart`), 퇴장·복구·다시하기는 유지한다.

## 2. 수정 가능 경로

- `packages/game_eleven/lib/tablet/**` (새 파일 `lib/tablet/src/v2_copy.dart` 포함)
- `packages/game_eleven/test/tablet/**`
- `docs/planning/eleven-lanes/LOG-B.md`
- `packages/game_eleven/review_out/v2-lane-b/**` (git 제외)

`lib/preview/**`(로비 미리보기·자리 화면)는 수정하지 않는다. 보드 `Main-pfut`·`SeatTableC1-tae6`와
현재 미리보기가 다르면 차이만 LOG에 적는다.

## 3. 먼저 읽을 것

1. `docs/design/eleven/v2/README.md` 1절 태블릿 표, 2절 모션 키트 v2 전부
2. 태블릿 보드: `DrawFace4*`, `DrawToGameV2`, `T04N*`, `T05N*`, `T06N*`, `T07ND*`, `T08ND*`, `T09NR*`,
   `T10ND*`, `T11ND*`, `T13N*`, `T13DN*`, `NoirTabletFaceBoardRem1Label2-li66`(남은 타일 표기),
   `NoirTabletRules*`, `NoirTabletSettings`, `MotionKitV2`
3. `docs/engineering/ELEVEN_GAME_CONTRACT.md` 3절(무승부), 4절, 7절
4. 현재 코드: `lib/tablet/tablet_board.dart`, `lib/tablet/src/board_state.dart`, `lib/tablet/src/phase_clock.dart`,
   `lib/tablet/src/sound_cues.dart`, `lib/tablet/providers/game_stage.dart`(`resolveElevenTabletScreen`),
   `lib/tablet/widgets/**`, `lib/shared/**`

## 4. 만들 것

1. **화면 결정** `resolveElevenTabletScreen`을 v2 ID로 바꾼다. 지운다: T11·T12·T13-B, `finalTie` 분기.
   T13-D-N은 `pub.isDraw`.
2. **선공 뽑기**(T01-F4 → T02-F4 → T02-F4-2 → T03-F4 → T03-F4-D, F4B 자리 띠): 뒤집힌 카드 **11장**
   (`elevenDrawSlotCount`), 두 사람이 마주 앉은 배치, 차례 쪽 2/3 크림 띠(`ElevenV2DrawMotion`), 고른 카드가
   자리에서 사라지고 내 칸에 뒷면, 두 칸 동시 공개(가로 뒤집기), 딤 → '선공' 팝 → 언딤.
   카드 색: 공개 숫자는 짝수·11 흑, 홀수 백(`ElevenTileColor.of`).
3. **뽑기 → 본게임 연결**(`DrawToGameV2`, `ElevenV2DrawToGameMotion`): 뽑은 두 카드 접힘 → 11장이 가운데
   11칸으로 비행(카드당 시차) → 납작해짐 → 칸이 위아래로 열려 1라운드 전적판.
4. **본게임 판**(T04-N, T04-N-11, T05-N): 가운데 11칸 전적판(지난 라운드 칸에 양쪽 색·WIN/LOSE/동점 표기,
   현재 라운드 칸 크게), 양쪽 '상대 남은 타일' 표기(남은 타일 보드의 1단계·라벨 26px), 차례 쪽 크림·대기 쪽
   먹색(한 시계 `t`, `ElevenV2TurnMotion`), 링 타이머(`ElevenV2RingMotion`, 서버 `turnDeadlineAt` 기준,
   마지막 10초 경고, 0초 사라짐). 점수는 그리지 않는다.
5. **시간 초과**(T06-N, T06-N-A): `autoSubmitted`가 생긴 쪽 카드가 그쪽 가장자리에서 칸으로 직선 진입
   (`ElevenV2AutoSubmitMotion`).
6. **라운드 결과**(T07-N-D, T08-N-D): 딤 → WIN/LOSE(양쪽 방향) 또는 DRAW → 언딤(`ElevenV2ResultMotion`),
   낸 두 칸은 딤 위. 이어서 **다음 라운드**(T09-N-R, `ElevenV2NextRoundMotion`): 지난 큰 칸 → 작은 칸, 다음
   칸 → 큰 칸, 대기 쪽 크림 걷힘, 새 선공 쪽 크림 차오름 → 링 시작. `complete_phase` 호출 시점은 기존
   phase_clock 규칙을 유지하되 연출 길이와 맞춘다(바꾸면 이유를 LOG에).
7. **종료 연출**: T10-N-D(조기 종료, 결과 연출 × 2), T11-N-D(11라운드 결과 → 게임 종료 연출 × 2) →
   **최종 결과** T13-N(가로 마주 앉기 승리/패배, 최종 점수 `x : y`는 여기서만 표시) / T13-D-N(무승부),
   다시하기·HOME 버튼은 기존 동작에 연결.
8. **규칙 창**: 01 게임 방법·03 승패 판정·04 선공 뽑기(11장)·05 게임 종료(무승부) 문구를 보드 원문으로.
   02 카드 구성은 현재 유지. 설정 창은 develop과 같은지 확인만.
9. `MediaQuery.disableAnimations`, 재접속 복원(연출 없이 최종 상태)을 모든 연출에 적용.

## 5. 테스트와 검수 산출물

- `test/tablet/screen_widget_test.dart` 등: 위 화면 ID 각각을 서버 snapshot으로 그려 핵심 표시·숫자 비공개
  (본 게임 숫자·점수 없음, T13에서만 점수)·차례 쪽 색을 확인한다. 뽑기 11칸 선택 → 명령 호출(slotIndex 0–10),
  T13-D-N 무승부가 방 자동 복귀를 하지 않음, 링 타이머가 서버 deadline을 따름을 포함한다.
- `history_timing_test`·`phase_clock_test`·`sound_cues_test`는 v2 연출 길이에 맞게 고치되 단언을 약하게
  바꾸지 않는다(바꾼 이유를 LOG에).
- `test/tablet/review_capture_test.dart`: `review_out/v2-lane-b/`에 1절의 모든 ID. 모션:
  T03-F4-D `00000/00200/00330/01230/01430`, 연결 `00000/01440/02640/04560/06240`,
  T07-N-D `00000/00200/00400/01300/01500`, T09-N-R `02500/03100/03400/03800`,
  링 경고 `T04-N-ring-50000/51000/59900`(남은 10초 전후).
- LANES-COMMON 9절 검증을 모두 실행하고 LOG-B.md에 남긴 뒤 "검수 요청: 예".

## 6. 완료 기준

- 위 화면·연출이 보드 구조·색·문구·시간대로 그려지고 위젯 테스트가 있다.
- `finalTie`·T11/T12/T13-B 사용이 `lib/tablet/**`에 없다. 옛 토스트 연출을 태블릿 본게임에서 쓰지 않는다.
- 디자인 가드 허용 목록에 새 항목 없음. 패키지 테스트·analyze·format·경계 검사 PASS, 레인 밖 변경 없음.
- Claude 검수 PASS(REVIEW-B.md).
