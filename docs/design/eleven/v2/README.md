# ELEVEN 새 UI (v2) 디자인 기준

- 원본: Claude 디자인 캔버스 'ELEVEN · 화면 디자인'(아티팩트 6ea11ac6-e281-491d-9726-f891fca89aa7)
  **Page 1**, 2026-11-29 판(version 1795900824-f1fc). Page 2는 이전 시안 A 기록이라 구현 대상이 아니다.
- 룰 원본: 노션 'ELEVEN 게임 룰 및 정책'(2026-11-29 변경: 첫 선공 공용 뽑기 0–9·11 11장, 11라운드 뒤
  총점 동점이면 무승부, 최종 동점 뽑기 삭제).
- 관련 이슈: #248 · 브랜치 `hajun_일레븐새UI_248`.
- `boards/*.dc.html`은 캔버스 보드 원본 그대로다(편집 금지). 브라우저로 열면 `support.js`가 없어
  일부 반복·연출이 안 보일 수 있으므로 **CSS·마크업·`renderVals()`을 직접 읽어** 값을 가져온다.
  보드 목록과 크기: `boards.tsv`. 이전 v1 기준(`../screens/*.png`, `../screens.md`, `../motion.md`)과
  다르면 v2가 우선한다.

## 1. 화면 ID 대응

### 태블릿 (가로, 1194×834 기준으로 맞춤. 보드는 1194×834 또는 1760×1240 캔버스)

| 새 ID | 보드 | 상태(계약 phase) | 비고 |
| --- | --- | --- | --- |
| T01-F4 | `DrawFace4T01-dl4w` | `drawPick` picks 0 | 마주 앉기, A 차례 |
| T02-F4 | `DrawFace4T02-3jxg` | `drawPick` picks 1 | A 뽑음, B 차례 |
| T02-F4-2 | `DrawFace4T02b-ois9` | `drawPick` picks 2 직후 ~ `drawReveal` 전 | 공개 직전 |
| T03-F4 | `DrawFace4T03-c7kw` | `drawReveal` | 숫자 공개 |
| T03-F4-D | `DrawFace4T03D-fxds` | `drawReveal` 연출 | 딤 → '선공' → 언딤 |
| F4B | `DrawFace4Bands-rxb6` | `drawPick` 전체 | 자리 띠 차례 표시(14s 한 시계) |
| 연결 | `DrawToGameV2` | `drawReveal` → `firstSubmit`(R1) | 카드 11장 → 11칸 전적판 |
| T04-N | `T04N-d74e` | `firstSubmit` | 선공 고르는 중, 링 타이머 |
| T04-N-11 | `T04N11` | `firstSubmit` R11 | 전적 10칸 가득, 마지막 타일 |
| T05-N | `T05N-jj6c` | `secondSubmit` | 선공 제출 완료, 후공 차례 |
| T06-N | `T06N-k9sd` | 후공 `autoSubmitted` | 시간 초과 · 후공 자동 제출 |
| T06-N-A | `T06NF-bvhe` | 선공 `autoSubmitted` | 시간 초과 · 선공 자동 제출 |
| T07-N-D | `T07ND-2wll` | `roundResult` 승패 | 딤 → 카드 모으기 → 승리/패배 → 복귀 → 언딤 (4.0초) |
| T08-N-D | `T08ND-z02t` | `roundResult` 동점 | 딤 → DRAW → 언딤 |
| T09-N-R | `T09NR-ap4x` | `roundResult` → 다음 `firstSubmit` | 칸 이동 → 선공 크림 차오름 |
| T10-N-D | `T10ND-344k` | `roundResult` → `finished`(earlyEnd) | 조기 종료 연출 × 2 |
| T11-N-D | `T11ND-98o7` | R11 `roundResult` → `finished`(allRounds) | 게임 종료 연출 × 2 |
| T13-N | `T13N-nrnu` | `finished` 승자 있음 | 가로 마주 앉기 승리/패배 |
| T13-D-N | `T13DN-xpio` | `finished` `finishReason: draw` | 무승부, 다시하기/HOME |
| 남은 타일 표기 | `NoirTabletFaceBoardRem1Label2-li66` | 모든 본게임 | 남은 타일 1단계·라벨 26px |
| 규칙 창 01·03·04·05 | `NoirTabletRules*` | 규칙 `?` | 확정 룰 문구(02 카드 구성은 기존 유지) |
| 설정 창 | `NoirTabletSettings` | 설정 | develop 기준 그대로(변경 없음 확인용) |

삭제: 이전 T11(최종 동점 뽑기)·T12(동점 뽑기 결과)·T13-B(동점 뽑기로 승패 결정). 옛 토스트 기반
T04–T10 레이아웃은 위 N 시리즈로 대체한다.

### 휴대폰 (가로 844×390)

| 새 ID | 보드 | 상태 | 비고 |
| --- | --- | --- | --- |
| P01 | `NoirPhoneDrawWait-cu5l` | 뽑기 중 대기 | |
| P02 | `NoirStyledSelect-mdhn` | 선공 · 타일 선택 중 | |
| P03 | `NoirStyledLocked-ry2t` | 후공 · 미리 선택, 제출 잠김 | |
| P03-D | `NoirPhoneTurnOther-mwd3` | 상대 차례 | **배경 먹색** |
| P04 | `NoirStyledSubmitted-rdvl` | 선공 · 제출 완료 | |
| P05 | `NoirPhoneSecondSubmit-2aqi` | 후공 · 제출 가능 | 낸 순서 번호 표시 |
| P05-C | `NoirPhoneTurnMine-dgxs` | 내 차례 | **배경 크림 #efe6d6** |
| P-Turn | `NoirPhoneTurnSwitch-ys1a` | 상대 ↔ 내 차례 전환 | 배경·상태 칩·제출 버튼 색 전환 |
| P06 | `NoirPhoneTimeout-cpuf` | 본인 `submission.auto` | 1.5초 표시 뒤 G6 |
| P07 | `NoirPhoneLastTile-l0xi` | 마지막 타일 1개(R11) | |
| P08 | `NoirPhoneGameEnd-agc7` | 종료 · 이긴 사람 | |
| P09 | `NoirPhoneGameEndLose-8b3r` | 종료 · 진 사람 | |
| P10 | `NoirPhoneGameDraw` | 종료 · 무승부 | 신규 |
| G1 | `NoirPhoneDrawGuide-kdc7` | 뽑기 · 내 차례 | |
| G2 | `NoirPhoneDrawOtherWait-1536` | 뽑기 · 상대가 먼저 | |
| G3 | `NoirPhoneDrawPicked-88xl` | 뽑기 · 뽑은 뒤 대기 | |
| G4 | `NoirPhoneDrawResultWin-qt5y` | 뽑기 결과 · 내가 선공 | |
| G5 | `NoirPhoneDrawResultLose-6kxp` | 뽑기 결과 · 상대 선공 | |
| G6 | `NoirPhoneRoundResultWait-9u9q` | 후공 제출 직후 ~ `roundResult` | 두 휴대폰 공통. 옛 P07·P08 대체 |
| G7 | `NoirPhoneEarlyEndWait-w7ra` | 조기 종료 안내 | |

삭제: 이전 G8(최종 동점 뽑기 안내), 옛 P07(후공 제출 완료 대기)·P08(결과·다음 라운드 전환).
휴대폰 ID가 v1과 달라졌다(v1 P09 → v2 P07, v1 P10/P11 → v2 P08/P09).

### 참고만 (구현 대상 아님, 차이 보고만)

`Main-pfut`(상세 · 플레이 미리보기), `Parts-bowm`, `SpineS1-pdb9`, `CoverH1-5tlp`, `SeatTableC1-tae6`,
`NoirColorPalette-9xdv`(색 현황 분석), `MotionKitNoir-9vjk`(옛 모션 키트), `IntTabletNow`·`IntTablet2P`
(연결 끊김 예외: 공통 game_kit 창이라 이번 이슈 범위 밖. 하준 결정 대기).

## 2. 모션 키트 v2 (`MotionKitV2.dc.html`, 확정값)

옛 토스트 연출(등장 0.2 · 유지 0.8 · 퇴장 0.2)은 새 UI에서 쓰지 않는다. 값은 공유 토큰
`ElevenV2Motion*`(`lib/shared/noir/noir_motion.dart`)에 있다.

| 번호 | 연출 | 값 |
| --- | --- | --- |
| 01 | 차례 전환 · 턴 색 | 0.5s linear, 한 시계 `t`(0=A 차례, 1=B 차례). 차례 = 크림 `#efe6d6`, 대기 = 먹색 `#1f1e1d`. 라운드 숫자(45%)·남은 타일 글자·LOSE 글자·링 위치가 같은 `t`로 바뀜 |
| 02 | 링 타이머 | 60s linear, 12시에서 시계 방향으로 줄어듦. 선 6px `#c9242a`, 바탕 선 `#d8ccb8`(어두운 면 `#4a4540`). 남은 10초: 약 1s `#e23a3a` 9→10px, 크기 1→1.04→1.06, 깜빡임 3번 0.24s → 빠른 3번 0.12s. 0초: 링 사라짐 |
| 03 | 시간 초과 자동 제출 | 링 0 순간, 카드가 내 쪽 가장자리에서 칸으로 직선 진입 translateY 190→0 · 0.56s · 첫 0.12s 투명도 0→1 · 기울기·튕김 없음 |
| 04 | 라운드 결과 · 카드 모으기 (2026-11-29 갱신, 보드 version 1795943979-d476) | 4.0초 한 시계: 0.6–0.8s 딤 0→0.86·두 제출 카드가 큰 칸에서 딤 위로 → 0.8–1.2s 카드 이동(A 중심 x 330, B 864) → 1.2–1.4s 문구 팝(.94→1.04→1, A 중심 (790,625), B (404,208) 180°) → 2.3–2.5s 문구 아웃(.97) → 2.5–2.9s 카드 복귀 · 2.7–2.9s 언딤 → 2.95s 카드 사라짐. 문구 승리 `#e23a3a` · 패배 `#b9ae9c` · 동점 크림 · 900 132px · 자간 14 · 외곽선 10. T10/T11-N-D(5.6초)는 이어서 2.7–2.9s 딤 0.4 → 3.1–3.3s 0.86 → 3.3–3.5s '게임 조기 종료'/'게임 종료' 112px 자간 10 팝 → 4.4–4.6s 아웃 → 4.6–4.8s 언딤 → T13. 코드: `ElevenV2ResultTimeline` |
| 05 | 다음 라운드 | 0–2.95s 04 연출 → 새 라운드 진입 뒤 0.4s 지난 큰 칸→작은 칸, 다음 칸→큰 칸(0.6s) → 1.0s 대기 쪽 크림 걷힘 → 1.3s 새 선공 쪽 크림 차오름 → 1.7s 링 시작 (간격은 이전과 같고 시작만 2.95s로 늦춤) |
| 06 | 첫 선공 뽑기 · 자리 띠 | 차례 쪽 2/3 크림 차오름 0.3s · 넘길 때 걷힘 0.24s → 상대 차오름 0.4s. 공개: 두 칸 동시에 가로 뒤집힘 0.4s. 선공 안내: 딤 0.2s → '선공' 0.13s 팝(1.04) → 유지 0.9s → 아웃 0.2s → 전체 크림 |
| 07 | 뽑기 → 본게임 | 0–1.44s 유지 → 1.44–2.4s 뽑은 두 카드 가로로 접힘·뒷면 복귀 → 2.64–4.56s 11장이 11칸 자리로 비행 cubic-bezier(.6,0,.3,1) 카드당 40ms 시차 → 4.56–5.28s 납작해지며 사라짐·배경 먹색/크림 → 4.8–6.24s 칸이 위아래로 열림 cubic-bezier(.2,.9,.3,1.15) → 남은 타일·링 |
| 08 | 공통 | 한 장면의 값은 하나의 시계에서 계산. 팝 .94→1.04→1, 퇴장 .97. 딤 `#0e0d0c` 86% 0.2s. 동작 줄이기면 마지막 정지 상태만 |

## 3. 휴대폰 차례 배경 (P03-D / P05-C / P-Turn)

- 내 차례: 무대 배경 크림 `#efe6d6`(무늬 없음), 상태 칩 빨강 `#c9242a`·크림 글자, 제출 버튼 빨강.
- 상대 차례·대기: 무대 배경 먹색 `#1f1e1d`(무늬 없음), 상태 칩 크림, 제출 버튼 `#e7dccb`·글자 `#8f8576`.
- 흑 타일은 크림 테두리 + 바깥 먹선(`box-shadow 0 5px 0 #141414, 0 0 0 2px #141414`).
- 전환: P-Turn 보드의 `stBg`·`barC`·`subC` 키프레임(배경 0.5s, 칩 ±4px 흔들림, 제출 버튼 1.04 팝).
- 낸 순서: 쓴 타일 오른쪽 위에 빨강 번호 배지(`.ord`, 1부터). 계약상 본인 손패 사용 순서는 본인
  private 기록에서 계산한다(상대 정보 아님).
