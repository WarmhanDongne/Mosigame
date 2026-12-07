# REVIEW-C · 레인 C 서버 룰 변경 검수 (#248)

## 2026-11-29 06:55 KST · 1회차 · 판정 PASS

- 대상: `~/Developer/projects/project00-lanes/v2-lane-c` / `eleven-v2/lane-c-server` / HEAD `4ade9597`, 미커밋 변경
  (LOG-C 06:49 "검수 요청: 예")
- 바뀐 파일: `functions/src/eleven/{game,rules,types}.ts`, `functions/test/eleven-{emulator,game,rules,scenarios}.test.mjs`,
  `docs/planning/eleven-lanes/LOG-C.md`, `docs/planning/eleven-lanes/lane-c/SYSTEM_MAP_DELTA.md`. 소유권(LANE-C 2절) 밖 변경 없음.

### Claude 재실행 (lane-c `functions/`)

| 명령 | 결과 |
| --- | --- |
| `npm run build` | PASS, exit 0 |
| `npm run lint` | PASS, exit 0 |
| `node --test test/*.test.mjs` | PASS 687 · SKIP 1(에뮬레이터) · FAIL 0, exit 0 |
| 실행 전후 `git status --porcelain` | 동일 |

에뮬레이터(`ELEVEN_EMULATOR=1`)는 레인 LOG의 PASS 1을 근거로 하고 Claude는 재실행하지 않았다.

### LANE-C 4절 항목별

| 항목 | 판정 | 근거 |
| --- | --- | --- |
| 1 공용 뽑기 11장 | PASS | `ELEVEN_DRAW_TILES` 0–9·11. callable 범위는 `ELEVEN_DRAW_TILES.length - 1`(=10)로 자동 확장, `pickElevenDrawSlot`이 실제 `slots.length`로 재검증. 테스트: slot 0·10 허용, 11 거절 |
| 2 최종 동점 무승부 | PASS | `decideElevenAfterRound` 11라운드 동점 → `finish`/`winnerUid: null`/`allRounds`, `finishReason: "draw"`. `finalTie`·`tieDraw` 타입·분기 삭제, 남은 것은 호환 상수 `LEGACY_FINAL_TIE_PURPOSE`(주석 있음) 1개 |
| 3 `private.played` | PASS | `applySubmission`(직접·자동 공통) 안에서 push → 같은 transaction. 생성 시 `[]`, `normalizeElevenGame`에서 복원. 직접·자동 섞기 순서, 다시하기 초기화, RTDB 왕복 테스트 있음. rules상 `private/$uid`는 본인만 읽기 |
| 4 진행 중 게임 호환 | PASS | 옛 `finalTie`의 `drawPick`(pick·complete_phase)·`drawReveal`(complete_phase) → 무승부 종료로 정리(선택안을 LOG에 기록). 옛 9장 배치는 원래 범위 유지 테스트 |
| 5 테스트 | PASS | 옛 동점 뽑기 단언을 무승부 단언으로 교체. 삭제된 `assertBoundary` 2개는 없어진 뽑기 단계의 것이고 종료 시점 `assertBoundary`는 유지. 금지 키에 `played` 추가. 약해진 단언 없음 |
| 6 에뮬레이터 | PASS(LOG 근거) | 11라운드 동점 → 무승부, 라운드마다 본인 `played` 길이·마지막 값, 다시하기 뒤 `null` |
| 7 시스템 맵 초안 | PASS | `lane-c/SYSTEM_MAP_DELTA.md` — 병합 때 Claude가 HTML에 반영 |

### 확인한 동작 변화 (FIX 아님, 병합 때 참고)

- `finishElevenGame`이 이제 모든 종료에서 `public.draw`를 지운다. 정상 흐름에서는 `drawReveal` 완료 때 이미 지워지므로
  영향은 (a) 옛 `finalTie` 정리, (b) 첫 선공 뽑기 도중 수동·인원 부족 종료뿐이다. 클라이언트에서
  `packages/game_eleven/lib/phone/noir_view.dart:94`의 `pub.winnerUid ?? pub.draw?.winnerUid` 대체값은 옛 `tieDraw`용이라
  무승부에서 잘못된 승자를 보일 여지가 있었으나 이제 `draw`가 없어 안전하다. 레인 A 검수 때 이 대체값을 지웠는지 본다.
- 혼합 버전 기간(TEST 배포 후 옛 앱): 옛 앱은 뽑기 9칸만 그리고 `finishReason: "draw"`를 모를 수 있다. ELEVEN은 운영(main)에
  없어 TEST 실기기만 해당 — 실기기 검증은 새 앱 빌드로 한다.

### 사소한 의견 (선택, 병합 판단에 영향 없음)

- `game.ts` `leaderUid: decision.winnerUid!`: 조기 종료는 항상 승자가 있으나 타입이 `string | null`이 되어 단언이 필요해졌다.
  `ElevenAfterRound`의 `finish`를 `earlyEnd`(winnerUid: string)·`allRounds`(string | null)로 나누면 단언이 없어진다.
- `SYSTEM_MAP_DELTA.md`의 callables 항목은 코드 변경처럼 읽히지만 실제로는 상수에서 자동 확장된 것이다. HTML 반영 때 문구 조정.

### 수정 지시

없음. 병합 가능.
