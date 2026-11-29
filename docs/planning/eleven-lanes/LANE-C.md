# ELEVEN v2 레인 C · 서버 룰 변경·통합 테스트 (#248)

먼저 `docs/planning/eleven-lanes/LANES-COMMON.md`를 읽고 그 규칙을 모두 따른다(5·6절 디자인·스크린샷
규칙은 이 레인에 해당하지 않는다).
작업 트리: `~/Developer/projects/project00-lanes/v2-lane-c`, 브랜치 `eleven-v2/lane-c-server`.

## 1. 목표

2026-11-29 노션 룰 변경을 서버에 반영하고, 갱신된 계약(`docs/engineering/ELEVEN_GAME_CONTRACT.md`)대로
동작하는지 테스트로 고정한다. 배포는 하지 않는다(TEST 배포는 병합·검수 뒤 하준 승인으로 Claude가 한다).

## 2. 수정 가능 경로

- `functions/src/eleven/**`
- `functions/test/eleven-*.test.mjs`, `functions/emulator-tests/eleven-*.mjs`
- `docs/planning/eleven-lanes/LOG-C.md`, `docs/planning/eleven-lanes/lane-c/**`(초안 문서)

`functions/src/` 중 eleven 밖(공통 `game-interruption/**` 등), `database.rules.json`, 앱·패키지 코드는 수정
금지다. 필요하면 LOG "공유 파일 요청".

## 3. 먼저 읽을 것

1. `docs/engineering/ELEVEN_GAME_CONTRACT.md` 전체(특히 2·3·4.1·4.2·4.4·5절, 9절 마지막 줄)
2. `functions/src/eleven/{rules,game,callables,types}.ts`
3. `functions/test/eleven-{rules,game,scenarios,emulator}.test.mjs`, `functions/emulator-tests/eleven-rules.mjs`
4. 참고: `functions/src/final-call/game.ts`의 `finishReason: "draw"`

## 4. 만들 것

1. **공용 뽑기 11장**: `ELEVEN_DRAW_TILES` = 0–9·11, 배치 `server.draw.slots` 11개, `pick_draw_tile`
   slotIndex 0–10 검증. 뽑기는 손패를 소모하지 않는다. 숫자가 모두 달라 동점 없음.
2. **최종 동점 뽑기 삭제·무승부**: 11라운드 뒤 점수가 같으면 `drawPick(finalTie)`로 가지 않고
   `finishReason: "draw"`, `winnerUid` 없음(null), `finishDetail: "allRounds"`로 끝낸다. `finalTie`
   purpose·`tieDraw` detail·관련 분기와 타입을 지운다. 조기 종료·11라운드 승부 종료는 그대로.
3. **`private.played`**: 본인 제출(직접 제출·시간 초과 자동 제출 모두)이 반영되는 같은 transaction에서
   `game/private/{uid}/played` 끝에 값을 붙인다. 새 게임 시작·다시하기 때 빈 배열(RTDB는 빈 배열을 저장하지
   않으므로 키 없음)로 시작한다. 공개 경로·로그·응답에 넣지 않는다.
4. **진행 중 게임 호환**: 배포 시점에 TEST에서 진행 중인 게임이 옛 `finalTie` 뽑기 phase에 있을 수 있다.
   `complete_phase`/`pick_draw_tile`이 옛 `purpose: "finalTie"` 상태를 받으면 무승부 종료로 정리하거나
   명확한 거절을 돌려준다 — 어느 쪽인지 LOG에 적고 테스트로 고정한다. 옛 9장 배치(`slots` 9개)로 진행 중인
   첫 선공 뽑기는 그 배치 길이로 범위를 검증한다.
5. **테스트**: `eleven-rules`·`eleven-game`·`eleven-scenarios`를 새 룰로 갱신(옛 동점 뽑기 단언은 무승부
   단언으로 바꾼다. 다른 단언은 약하게 바꾸지 않는다). 추가할 것: 11장 뽑기 slot 0·10 허용, 11 거절;
   11라운드 동점 → draw 종료와 public 필드; 조기 종료 경계 회귀; `played` 순서(직접·자동 제출 섞기),
   다시하기 뒤 초기화; 매 전이에서 public에 실제 숫자·합·판정 유형·공개 전 배치·`played`가 없음.
6. **에뮬레이터 시나리오**(`ELEVEN_EMULATOR=1`일 때만): 한 판 11라운드 동점 → 무승부 종료를 callable로
   확인. 막히면 BLOCKED.
7. **시스템 맵 갱신 초안**(`docs/planning/eleven-lanes/lane-c/SYSTEM_MAP_DELTA.md`): `MOSIGAME_SYSTEM_MAP.html`의
   ELEVEN 부분에서 바뀔 화면 흐름·데이터 필드·Functions 동작 목록(병합 때 Claude가 HTML에 옮김).

## 5. 검증

- `functions/`: `npm run build`, `npm run lint`, `node --test test/*.test.mjs` 모두 exit 0
  (에뮬레이터 테스트는 skip). 에뮬레이터를 썼다면 `ELEVEN_EMULATOR=1 node --test test/eleven-emulator.test.mjs`
  결과와 종료 뒤 정리 상태.
- 루트 `python3 tool/check_package_boundaries.py --max 0` — 기존 1건 외 새 위반 0건(LANES-COMMON 9절).
- 실행 전후 `git status --porcelain` 비교. LOG-C.md 기록 후 "검수 요청: 예".

## 6. 완료 기준

- 4절 1–7 완료(또는 BLOCKED 이유가 LOG에 있음), 테스트 PASS.
- `finalTie`·`tieDraw`가 `functions/src/eleven/**`에 없다(4절 4의 호환 처리 상수 제외, 주석으로 표시).
- Claude 검수 PASS(REVIEW-C.md).
