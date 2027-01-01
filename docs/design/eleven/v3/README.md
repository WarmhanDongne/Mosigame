# ELEVEN 디자인 기준 v3 (원목 책상 · 수사 보드)

2026-12-31부터 게임 화면의 기준이다. 이전 v2(`../v2/README.md`)는 과거 기록으로만 남긴다.
관련 이슈: [#392](https://github.com/WarmhanDongne/Mosigame/issues/392)

## 원본

- Claude 디자인 아티팩트 “일레븐 반투명 시안 비교”의 **최종** 묶음(버전 `1798643376-b3fc`).
- 기준 크기: 태블릿 1194×834, 휴대폰 844×390.
- 시안은 이미지로 구운 3D 장면이다. 앱은 실시간 3D 없이 같은 배치·색·시간을
  `CustomPainter`와 공용 캐릭터 그림으로 그린다.

## 값이 사는 곳

| 무엇 | 파일 |
| --- | --- |
| 색·크기·좌표 | `packages/game_eleven/lib/shared/noir/noir_tokens.dart`의 `ElevenDesk*`, `ElevenRoom*` |
| 시간 | `packages/game_eleven/lib/shared/noir/noir_motion.dart`의 `ElevenIntroMotion`, `ElevenDeskMotion`, `ElevenRoomMotion` |
| 타일·도장·종이·장갑·왕관 그리기 | `packages/game_eleven/lib/shared/widgets/desk_art.dart` |
| 시작 인트로의 어둠과 손전등 | `packages/game_eleven/lib/shared/widgets/torch_art.dart` |
| 캐릭터 동작 이름 | `packages/game_eleven/lib/shared/widgets/character_act.dart` |
| 태블릿 장면 순서와 그리기 | `packages/game_eleven/lib/tablet/animations/` |
| 휴대폰 장면 순서와 그리기 | `packages/game_eleven/lib/phone/animations/` |
| 손패 정렬 규칙 | `packages/game_eleven/lib/phone/providers/hand_order.dart` |
| 문구 | `packages/game_eleven/lib/game_copy.dart` |

## 화면과 서버 단계

| 시안 | 화면 | 조건 |
| --- | --- | --- |
| A0 | 시작 인트로 "손전등 수색" | 막 시작한 `drawPick`, 아직 아무도 뽑지 않음 |
| T1-1·2, P1-1·2·3 | 카드 뽑기 | `drawPick` |
| T1-4, P1-4·5 | 선공 공개 | `drawReveal` |
| T2-1, P2-1·P2-3 | 선공이 고르는 중 / 후공 미리 고르기 | `firstSubmit` |
| T2-2, P2-2 | 후공이 고르는 중 / 제출 완료 | `secondSubmit` |
| P2-5 | 남은 시간 10초 | 내 제출 차례 |
| T2-6, P2-6 | 시간 초과 자동 제출 | `submission.auto`, `currentRound.autoSubmitted` |
| T2-5, P2-7 | 라운드 결과 | `roundResult` |
| P3-1 | 조기 종료 안내 | `finished`, `finishDetail: earlyEnd` |
| T3-3·4, P3-2·3·4 | 승리·패배·무승부 | `finished` |

## 지켜야 할 결정

- 태블릿은 기다리는 쪽이 갈색, 차례인 쪽이 크림색이다. 차례는 물결로 넘어간다.
  물결은 바뀌는 절반마다 화면 왼쪽에서 오른쪽으로 지나간다.
- 캐릭터는 휴대폰과 태블릿 중 한 곳에만 있다. 제출하면 휴대폰에서 끙끙 밀고 태블릿에서 이어 민다.
  차례가 온 사람의 캐릭터는 태블릿에서 나간 뒤 휴대폰에 내려온다. 그동안 타일은 고를 수 있지만,
  제출과 남은 시간 표시는 캐릭터가 온 뒤에 나온다(2026-12-31 확정). 앱에서만 막고 서버의 60초는 그대로 흐르므로,
  남은 시간이 10초 이내면 기다리지 않고 낼 수 있다.
- 두 번째로 카드를 낸 사람은 자리로 돌아가지 않고 카드 옆에 있다가 바로 부딪친다. 첫 번째 사람은 자리에서 뛰어온다.
- 휴대폰에 늘어놓은 타일에도 낼 때와 같은 빨간 점과 안쪽 테두리 선을 그린다(`ElevenTileArt.paintMarks`).
- 남은 시간 숫자는 태블릿과 휴대폰에서 같은 순간에 바뀐다(`GameTurnCountdown.onWholeSeconds`).
- 카드를 낼 때(휴대폰·태블릿 밀기)와 승패를 확인할 때(카드 부딪히기와 도장)는 캐릭터가 등을 보인다
  (2026-12-31 확정). 장갑은 카드 위, 몸 아래에 둔다. 기다릴 때·선공 뽑기·종료 화면에서는 앞을 본다.
- 휴대폰은 태블릿보다 먼저 선공·라운드 점수·승패를 말하지 않는다.
- 태블릿은 숫자·합·판정 이유를 보여 주지 않는다. 라운드 중에는 점수도 휴대폰에만 있다.
- 제출은 빨간 `제출하기` 버튼을 한 번 눌러서 한다(2026-12-31 확정, 먼저 넣었던 밀어서 제출은 취소). 글자에는 타일 이름을
  넣지 않고 화면 읽기에만 "백 7 제출하기"로 알린다. 빠르게 두 번 눌러도 한 번만 낸다.
- 손패 정렬은 `정렬` 버튼을 누르면 옆으로 펼쳐지는 숫자순·색깔순·내 순서 중에서 고른다(2026-12-31 확정, 시안
  "정렬 7번 · 위치와 크기"의 7. 원래 버튼). "최종" 탭의 누를 때마다 바뀌는 버튼은 쓰지 않는다.
- 휴대폰의 상태 안내(코르크 종이, 상단 안내 칸, 종료 화면 아래 띠)는 앱에 들어 있는 IBM Plex Sans KR 600으로 쓴다
  (`ElevenNoirText.status`, 2026-12-31 확정). 900은 iPhone에서 "를"의 ㄹ처럼 획이 많은 글자가 뭉쳐서 쓰지 않는다.
  상단 안내 문구는 시안과 같은 22이고, 긴 문구만 칸에 맞게 줄인다.
- 누를 수 없는 표시는 버튼처럼 그리지 않는다. 코르크 종이·점수 칸·안내 칸이 여기에 해당한다.
- 종료 버튼은 한 사람이 누르면 양쪽이 함께 잠긴다.
- 시간 초과 전에 낸 제출이 연출 때문에 늦지 않도록, 밀기 연출은 서버 응답을 기다리지 않고 시작한다.
  거절되면 캐릭터가 카드를 들고 돌아온다.

## 시작 인트로 "손전등 수색" (시안 A0, 2027-01-01 반영)

새 판이 시작되면 4.4초 동안 튼다. 두 기기가 같은 시간표(`ElevenIntroMotion`)를 쓴다.

| 초 | 태블릿 | 휴대폰 |
| --- | --- | --- |
| 0~0.3 | 불이 꺼져 있다 | 같음 |
| 0.3 | 손전등이 켜지고 한 번 깜박인다 | 빛이 종이를 훑는다 |
| 1.15 | 아래 캐릭터가 들켜 펄쩍 뛰고 얼었다가 제자리로 달린다 | |
| 1.8 | | 빛이 커지며 "태블릿을 보세요"를 다 비춘다 |
| 2.05 | 위 캐릭터가 들킨다 | |
| 2.5~3.4 | 빛이 가운데 카드 더미와 양쪽 방향 ELEVEN을 비춘다 | |
| 3.5 | 불이 켜지고 메뉴 버튼이 나온다 | 불이 켜진다 |
| 4.05~4.35 | ELEVEN 글자가 사라진다 | |
| 4.4 | 가운데 더미에서 카드가 펼쳐진다 | 뽑기 안내로 바뀐다 |

- 인트로와 카드 펼치기가 끝나야 카드를 누를 수 있다.
- 도는 사이에 뽑은 카드가 서버에서 오면 인트로를 접고 바로 카드부터 펼친다.
- 다시 하기로 새 판이 시작돼도 튼다. 동작 줄이기에서는 틀지 않는다.
- 시작한 지 15초가 지난 판에 다시 들어오면 화면과 시작 소리를 모두 틀지 않는다(`ElevenTiming.justStarted`).
- 휴대폰에는 인트로 동안 캐릭터가 없다. 두 기기가 시작하는 시각의 차이는 따로 맞추지 않는다.

## 소리 (2027-01-02 확정)

태블릿에서만 낸다. 사용자가 소리보드에서 듣고 정했다. 파일과 출처는 `packages/game_eleven/lib/game_sounds.dart`에 있다.

| 순간 | 소리 | 파일 |
| --- | --- | --- |
| 인트로에서 불이 켜질 때부터 판 내내 | SHADY | `background.m4a` |
| 카드 11장이 펼쳐질 때 | 촤아악 펼치고 착 | `card_deal.mp3` |
| 뽑은 카드를 내려놓을 때 | 카드 탁 | `card_place.mp3` |
| 숫자가 공개될 때 | 부드러운 카드 | `card_flip.mp3` |
| 차례가 상대에게 넘어갈 때, 다음 라운드가 시작될 때 | 짧게 스륵 | `turn_wave.mp3` |
| 카드를 미는 세 번(시간 초과는 두 번) | 아주 작게 스윽 | `card_push_1~3.mp3` |
| 카드가 칸에 놓일 때 | 쿵 | `card_slam.mp3` |
| 두 카드가 부딪칠 때 | 부드러운 카드 | `card_bump.mp3` |
| 도장이 찍힐 때 | 전통 고무도장 | `stamp.mp3` |
| 제출 마감 5초 전부터 | 말랑한 뽁, 점점 높게 | `timer.mp3` |
| 점수가 굴러갈 때 | 폭신한 가죽 톡톡톡 | `score_roll.mp3` |
| 왕관이 내려올 때 | 밝은 타다(무승부는 없음) | `win.mp3` |

- 캐릭터가 달려가는 장면에는 소리를 넣지 않는다.
- 시작 인트로 소리(`intro.m4a`)는 예전 것을 그대로 두었다. 배경음악과 겹치지 않도록 SHADY를 2.5초에서 3.5초로 늦췄다.
- SHADY와 Freesound에서 온 효과음은 아직 미리듣기 음질이다. 원본을 받으면 같은 이름으로 바꾼다.

## 시안과 일부러 다른 곳

- 인트로 첫 0.2초에 불이 꺼지는 과정을 넣었다. 게임 화면이 열린 뒤에 시작하므로 갑자기 검어지지 않게 한다.
- 들킨 캐릭터는 눈을 크게 뜨는 대신 눈을 깜박이지 않는다. 공용 캐릭터 그림에 놀란 눈이 없다.
- 캐릭터 그림은 시안의 예시 대신 공용 캐릭터(`CharacterTopArt`)를 쓴다. 위에서 본 그림이 없는 옛 캐릭터는 프로필 그림으로 대신한다.
- 뒤로 도는 그림은 `packages/game_kit/assets/images/character_turn/<이름>.webp`(45°·옆·135°·뒷모습 2×2칸)이다.
  로비 시안의 원본 3D 모델 24종을 앞모습 그림(`character_top/`)과 같은 각도·크기·발 위치로 렌더했다.
  새 캐릭터를 더할 때는 이 그림도 함께 만든다. 없으면 앞모습 그대로 나온다.
- 10초 경고는 시안에서 휴대폰에만 있지만, 앞선 결정(#270)대로 태블릿에도 켠다. 모양은 시안처럼 가장자리만 붉다.
- 카메라 구멍이 있는 휴대폰에서는 정렬 버튼과 제출하기 버튼을 안쪽으로 옮긴다.
- 왕관·장갑·먼지는 3D가 아니라 평면 그림이다.

## 확인 방법

```bash
flutter run -t lib/preview/eleven_tablet_show.dart
flutter run -t lib/preview/eleven_phone_show.dart
```

시안과 나란히 볼 정지 화면은 `packages/game_eleven`에서 만든다(`review_out/`, 커밋하지 않음).

```bash
ELEVEN_REVIEW=1 flutter test --no-pub --update-goldens test/tablet/review_capture_test.dart
ELEVEN_REVIEW=1 flutter test --no-pub --update-goldens test/phone/review_capture_test.dart
```
