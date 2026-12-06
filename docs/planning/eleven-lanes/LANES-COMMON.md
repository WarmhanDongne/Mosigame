# ELEVEN 새 UI(v2) 레인 공통 규칙 (레인 A·B·C 모두) · #248

이슈 #248 '[기능개선] ELEVEN 새 UI 적용과 최종 동점·선공 뽑기 룰 변경'. 2026-11-25 S5 레인 방식
(git 기록 `b7dd24d5^:docs/planning/eleven-lanes/`)을 이번 작업에 맞게 다시 쓴 것이다.
레인 지시문(LANE-A/B/C.md)은 이 파일을 먼저 읽은 뒤 읽는다.

## 1. 출발점과 작업 트리

- 출발점: S0 기준 커밋(브랜치 `hajun_일레븐새UI_248`, 커밋 제목 "기능개선: ELEVEN 새 UI 공통 기반과
  룰 변경 계약 정리"). 레인 worktree는 `scripts/eleven_lanes.sh`가 만든다.

  | 레인 | 폴더 | 브랜치 |
  | --- | --- | --- |
  | A 휴대폰 | `~/Developer/projects/project00-lanes/v2-lane-a` | `eleven-v2/lane-a-phone` |
  | B 태블릿 | `~/Developer/projects/project00-lanes/v2-lane-b` | `eleven-v2/lane-b-tablet` |
  | C 서버·통합 | `~/Developer/projects/project00-lanes/v2-lane-c` | `eleven-v2/lane-c-server` |

- 자기 worktree 폴더 안에서만 작업한다. 다른 레인 폴더와 원본 `project00` 폴더는 읽기만 한다.
- 브랜치를 바꾸거나 새로 만들지 않는다. rebase·reset·stash·merge를 하지 않는다.
- 커밋·push·배포·새 dependency·`validate --full`·운영 Firebase 접근·TEST Firebase 배포를 하지
  않는다(하준 승인 대상). 결과는 커밋하지 않은 채 worktree에 남긴다. 병합은 Claude Code가 한다.
- AGENTS.md 1절(Issue·담당자 브랜치)은 레인에 적용하지 않는다(이슈 #248, 기능 브랜치는 Claude가 관리).
  그 밖의 AGENTS.md 규칙(생성 파일 직접 수정 금지, 서버 권위, 데이터 경계)은 따른다.

## 2. 기준 문서

1. `docs/design/eleven/v2/README.md` — 화면 ID 대응표, 모션 키트 v2, 휴대폰 차례 배경. **v1
   (`docs/design/eleven/screens*`, `motion.md`)과 다르면 v2가 우선**한다.
2. `docs/design/eleven/v2/boards/*.dc.html` — 디자인 캔버스 보드 원본(편집 금지). 마크업·CSS·
   `renderVals()`에서 배치·크기·문구를 읽는다. `boards.tsv`에 보드 크기가 있다.
3. `docs/engineering/ELEVEN_GAME_CONTRACT.md` — 2026-11-29 갱신(뽑기 11장, 최종 동점 무승부
   `finishReason: "draw"`, `private.played`, 화면 대응 7절).

## 3. S0에서 이미 한 것 (레인은 그대로 쓴다)

- `lib/shared/models/tiles.dart`: `elevenDrawTiles` 0–9·11, `elevenDrawSlotCount` 11.
- `lib/shared/services/public_state_mapper.dart`: `ElevenPublicSnapshot.isDraw`. `ElevenDrawPurpose.finalTie`는
  화면 사용이 사라지면 병합 때 지운다 — **새 코드에서 쓰지 말고, 기존 사용은 자기 레인에서 없앤다.**
- `lib/shared/services/private_state_mapper.dart`: `ElevenPrivateSnapshot.played`, `playOrderOf(tile)`.
- `lib/shared/noir/noir_tokens.dart`: `ElevenV2Colors`(turnCream·turnInk·dim·ring*·mutedOnDim·buttonOff·
  resultSlot·resultOutline·win·lose·drawWord).
- `lib/shared/noir/noir_motion.dart`: `ElevenV2Curves`, `ElevenV2TurnMotion`, `ElevenV2RingMotion`,
  `ElevenV2AutoSubmitMotion`, `ElevenV2ResultMotion`, `ElevenV2NextRoundMotion`, `ElevenV2DrawMotion`,
  `ElevenV2DrawToGameMotion`, `ElevenV2PhoneMotion`.

## 4. 파일 소유권

| 영역 | 레인에서 |
| --- | --- |
| `docs/design/eleven/**`, `docs/engineering/**` | 읽기만 |
| `functions/**`, `database.rules.json` | 레인 C만 수정 |
| `packages/game_eleven/lib/shared/**`, `lib/game_copy.dart`, `lib/game_theme.dart`, `lib/game_eleven.dart`, `lib/game_sounds.dart` | 수정 금지 |
| `packages/game_eleven/test/shared/**`, `test/support/**` | 수정 금지 |
| `packages/game_kit/**`, 다른 게임 패키지, 앱 `lib/**` | 수정 금지 |
| `pubspec.yaml`, `assets/**`, arb, `tool/**`, `scripts/**` | 수정 금지 |
| `docs/planning/**`(자기 LOG 제외) | 수정 금지 |
| 자기 레인 경로(각 지시문 2절)와 `docs/planning/eleven-lanes/LOG-<레인>.md` | 수정 |

공유 파일 수정이 필요하면 고치지 말고 LOG의 "공유 파일 요청"에 적는다. 병합 때 한 번에 반영한다.

## 5. 디자인 값 규칙 (레인 A·B)

- 색·글꼴·연출 시간·곡선은 숫자로 쓰지 않는다. 다음에서만 가져온다.
  - 색: `ElevenV2Colors` 우선, 없으면 `ElevenNoirColors`
  - 글자: `ElevenNoirText`(`lib/shared/noir/noir_text.dart`)
  - 모션: `ElevenV2*Motion`, `ElevenV2Curves`(옛 `ElevenToastMotion`·`ElevenRoundFlowMotion`·
    `ElevenGameEndFlowMotion`·토스트 스케줄은 새 UI에서 쓰지 않는다)
  - 타일: `lib/shared/widgets/noir_tile.dart`
- 크기·위치 숫자(px)는 보드 마크업에서 읽어 레이아웃 계산에 쓴다. 토큰에 같은 값이 있으면 토큰을 쓴다.
- `test/shared/design_guard_test.dart`가 `lib/phone/**`, `lib/tablet/**`에서 `Color(0x`, `Colors.`,
  `fontFamily:`, `TextStyle(` 직접 생성, 숫자 `Duration(`, `Curves.`, `Cubic(`을 찾으면 실패한다.
  허용 목록(`test/phone|tablet/design_guard_allowlist.dart`)에 새 항목을 더하지 않는다. 화면을 바꿔
  그 줄이 사라지면 허용 목록에서도 지운다.
- 토큰에 없는 색·시간이 필요하면 만들지 말고 LOG "공유 파일 요청"에 이름·값·보드 위치를 적는다.
  그 부분만 가장 가까운 토큰으로 두고 `// TODO(#248 토큰 요청)` 주석을 달고 계속한다.
- **문구**: `ElevenScreenCopy`(`lib/game_copy.dart`)에 같은 문구가 있으면 쓴다. 보드에만 있는 새 문구는
  레인 전용 파일(`lib/phone/src/v2_copy.dart` / `lib/tablet/src/v2_copy.dart`)에 한국어 원문 그대로 상수로
  두고 LOG "공유 파일 요청"에 적는다(병합 때 `game_copy.dart` 4개 언어로 옮김). 문구를 지어내지 않는다.
- 사람 표시: 문구의 이름 자리에는 실제 닉네임, 아바타·표식 원 안의 글자는 좌석(seatIndex 0 = A, 1 = B).
- 숫자 비공개: 태블릿 본 게임 칸·전적칸은 색만 그린다. 휴대폰은 본인 숫자만. 점수는 태블릿에 그리지
  않는다(규칙 창 01 "점수는 태블릿에 나오지 않아요"). 공개된 공용 뽑기 숫자(`draw.revealed`)는 그린다.
- 연출은 상태가 바뀔 때 한 번만 재생하고, 재접속·복원 때는 연출 없이 최종 상태로 그린다.
  `MediaQuery.disableAnimations`면 마지막 정지 상태만 보여 준다(모션 v2 08).
- 연출이 서버 deadline을 늦추지 않는다. 링 타이머는 서버 `turnDeadlineAt` 기준이다. 입력은 연출 중에도
  막지 않는다(계약 3절).
- 무승부: `pub.isDraw`를 `isNaturalGameResult`보다 먼저 본다. 무승부를 승부 없는 종료(방 자동 복귀)로
  처리하지 않는다(계약 3절).

## 6. 검수용 스크린샷·모션 프레임

- 도우미: `test/support/eleven_test_support.dart` — `setUpAll(loadElevenTestFonts)`,
  `captureElevenReview(tester, finder, lane: 'v2-lane-a', name: 'P05-C')` → `review_out/<lane>/<name>.png`.
  캡처 테스트는 `skip: elevenReviewSkip`으로 묶는다.
- 만들기: `packages/game_eleven`에서
  `ELEVEN_REVIEW=1 flutter test --no-pub --update-goldens test/<phone|tablet>/review_capture_test.dart`
- 이름: v2 화면 ID(`T04-N`, `P05-C`), 변형은 뒤에 붙임(`T07-N-D-lose`). 모션은 `<ID>-<ms 5자리>`
  (예 `T09-N-R-03400`), 시작 기준 ms는 v2 README 2절 시점을 쓴다.
- 크기: 휴대폰 844×390, 태블릿 1194×834, devicePixelRatio 1. `review_out/`은 git 제외.

## 7. 검수와 반복

- 레인을 끝내면 LOG에 "검수 요청: 예"를 적는다. Claude가 `docs/planning/eleven-lanes/REVIEW-<레인>.md`에
  화면 ID별 차이·수정 지시·판정(PASS/FIX)을 쓴다.
- "REVIEW-A.md 반영" 같은 지시를 받으면 그 파일의 FIX 항목만 고치고 스크린샷을 다시 만든다.
- 3회째에도 FIX가 남으면 Claude가 하준에게 보고한다.

## 8. 멈춤 조건

다음이면 LOG에 `BLOCKED: <이유>`를 적고 그 항목만 멈춘다. 다른 레인을 기다리지 않는다.
- 계약·공유 파일·새 dependency·다른 패키지 변경이 필요하다.
- 보드끼리 값이 다르거나 보드와 계약이 다르다(어느 쪽을 따랐는지 함께 적는다).
- 기존 동작(제출·예비 시간 초과·퇴장·복구·방 복귀·다시하기·소리)을 깨야만 진행할 수 있다.

## 9. 검증 (각 레인이 끝날 때)

- 레인 A·B: `packages/game_eleven`에서 `flutter test --no-pub` 전체 PASS, 저장소 루트에서
  `flutter analyze --no-pub packages/game_eleven` No issues
- `dart format --output=none --set-exit-if-changed <바꾼 Dart 경로>` exit 0
- 저장소 루트: `python3 tool/check_package_boundaries.py --max 0` — S0 기준 커밋에 develop에서 온 기존 위반 1건
  (`game_final_call/lib/tutorial/final_call_tutorial.dart`)이 있다. 이 1건 외 새 위반 0건이면 통과로 본다.
- 레인 C: `functions/`에서 `npm run build`, `npm run lint`, `node --test test/*.test.mjs`
- 실행 전후 `git status --porcelain`을 비교해 자기 레인 경로 밖 변경이 없는지 확인한다.

## 10. LOG 형식 (`docs/planning/eleven-lanes/LOG-<레인>.md`)

```text
## <날짜 시각 KST> <한 줄 요약>
작업 트리: <폴더> / <브랜치> / HEAD <짧은 해시>
바꾼 파일: <경로 목록>
실행: <명령> → PASS/FAIL/BLOCKED, exit <코드>
화면·연출 진행: <ID 목록과 상태(완료/진행/BLOCKED)>
공유 파일 요청: <파일 · 바꿀 내용 · 이유> 또는 없음
BLOCKED: <이유> 또는 없음
남은 일: <목록>
검수 요청: 예/아니오
```

LOG는 덧붙이기만 한다. 앞의 기록을 지우거나 고치지 않는다.
