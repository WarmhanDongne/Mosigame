# ELEVEN 시스템 맵 변경 초안 · 레인 C

확인일: 2026-11-29 (KST)
병합 대상: `docs/engineering/MOSIGAME_SYSTEM_MAP.html`의 ELEVEN 흐름·데이터·Functions 설명.
이 파일은 HTML을 직접 수정하지 않는 레인 C의 변경 목록이다.

## 화면·단계 흐름

- 첫 선공 공용 뽑기는 0–9·11의 11장이다. `drawPick(firstPlayer)`에서 태블릿 T01-F4 → T02-F4가 서로 다른 위치를 고르고, `drawReveal(firstPlayer)`에서 T03-F4(-D)와 휴대폰 P01·G1–G5에 두 숫자를 함께 공개한다. 큰 숫자가 1라운드 선공이며 개인 손패는 줄지 않는다.
- `firstSubmit` → `secondSubmit` → `roundResult`의 60초 제한, 색 공개, 직전 결과, 다음 선공 결정은 유지한다. 휴대폰은 `private.played`로 본인이 낸 타일 순서를 표시한다. 자동 제출도 같은 순서에 포함된다.
- `roundResult` 완료 시 점수 차가 남은 라운드보다 크면 `finished(earlyEnd)`로 이동한다. 11라운드 뒤 승부가 나면 `finished(winner, allRounds)`, 동점이면 `finished(draw, allRounds)`로 이동한다. 최종 동점 공용 뽑기 단계와 T11·T12·T13-B·G8 관련 설명·예시 행은 삭제한다. 무승부 결과는 T13-D-N·P10이다.
- 기존 HTML의 ELEVEN 단계 표, 설명문, 예시·캡처 문구에 남아 있는 '9장', 'slotIndex 0–8', '최종 동점 뽑기', `tieDraw`, 옛 P 화면 번호를 v2 계약의 화면 ID와 규칙으로 교체한다. 이미지 파일 이름은 실제 레인 A·B 검수 산출물과 병합 시 대조한다.

## Firebase 데이터 경계

- `game/server/draw.slots`: 새 게임은 0–9·11을 섞은 11개 값. 공개 전 배치는 server-only다. 배포 전에 시작한 첫 선공 뽑기는 기존 9개 배치를 그대로 완료할 수 있다.
- `game/public/draw.purpose`: 새 게임에는 `firstPlayer`만 있다. 두 번째 선택이 반영될 때만 `revealed`에 숫자를 공개한다. `game/public`에는 본 게임의 실제 숫자·합·판정 유형·`played`를 두지 않는다.
- `game/private/{uid}/played`: 본인이 직접 낸 값과 시간 초과 자동 제출 값을 순서대로 저장한다. 새 게임·다시하기 직후는 빈 배열이며 RTDB에는 키가 없을 수 있다. 다른 참가자와 태블릿은 읽을 수 없다.
- `game/public/finishReason`: `draw`를 추가한다. 11라운드 동점 결과는 `winnerUid: null`(RTDB에서는 키 없음 가능), `finishDetail: allRounds`다. `finishDetail: tieDraw`는 더 이상 생성하지 않는다.

## Functions·파일 위치

- `functions/src/eleven/rules.ts`: 공용 뽑기 11장, 최종 동점 무승부 결정, 조기 종료 경계.
- `functions/src/eleven/game.ts`: `played`를 제출과 같은 transaction에 기록하고, 11라운드 무승부를 종료하며, 옛 최종 동점 뽑기 상태를 무승부로 정리한다.
- `functions/src/eleven/callables.ts`: `game_eleven_pick_draw_tile`의 새 입력 범위 0–10. 실제 배치 길이는 게임 상태에서 다시 확인한다. `game_eleven_complete_phase`는 옛 최종 동점 상태를 정리할 수 있다.
- `functions/src/eleven/types.ts`: `draw` 종료 사유와 `private.played`를 포함하고, 새 `finalTie`·`tieDraw` 상태는 제외한다.
- 배포 함수 이름과 기존 callable 역할은 그대로다. TEST 배포·실기기 검수·HTML 반영은 병합 단계에서 진행한다.
