# 게임 룰북·안내 디자인 가이드 (Claude용 프롬프트)

새 게임을 만들거나 기존 게임의 화면을 디자인할 때, **게임 안 규칙 요약판(룰북)** 과
**조작 안내 모션**을 이 문서의 구조와 느낌으로 만든다. 2026-11 라이어스 포커·파이널콜·러시안 룰렛
작업에서 정해진 결정이다.

- 공용 코드: `packages/game_kit/lib/rulebook/game_rule_summary.dart`
- 게임별 내용 예시: `game_liars_poker/lib/shared/widgets/rule_summary.dart`,
  `game_final_call/lib/shared/widgets/rule_summary.dart`, `game_russian_roulette/lib/src/rule_summary.dart`,
  `game_eleven/lib/shared/widgets/rule_summary.dart`(튜토리얼이 없어 태블릿도 '알겠어요' 하나)
- 디자인 원본(Claude Design 캔버스): "모시겜 룰북 · 태블릿과 휴대폰" — B안 보드 6장

---

## 0. 바로 붙여 쓰는 프롬프트

> 새 게임 **{게임 이름}**({gameId})의 게임 안 룰북을 `docs/design/GAME_RULEBOOK_GUIDE.md` 구조로 만들어 줘.
> 1. 먼저 그 게임의 규칙 문서(`game_copy`/`rulesMarkdown`)와 실제 화면 위젯을 읽고, ①시작 ②내 차례에 고르는 것 ③결과,
>    아래 칸 두 개(꼭 알아야 할 규칙 / 승리 조건)에 무엇이 들어갈지 표로 정리해 줘.
> 2. 코드에 넣기 전에 Claude Design에 태블릿 1장 + 휴대폰 1장(그 게임의 휴대폰 방향)을 실제 코드 값으로 그려서 보여 줘.
> 3. 내가 확인하면 `GameRuleSummaryContent`로 옮기고, 태블릿 메뉴·휴대폰 상단 규칙 버튼에 연결해 줘.

---

## 1. 원칙 (어기지 않는다)

1. **규칙이 주인공이다.** 문단을 쓰지 않는다. 한 칸 = 그림 + 제목 한 줄 + 설명 한두 줄.
2. **한 화면에 다 보인다.** 넘김·스크롤·탭 없음. 게임 중에 급히 열어도 1초 안에 찾는다.
3. **흐름은 세 단계다.** ① 시작 → ② 내 차례에 고르는 것 → ③ 결과.
   - ②는 반드시 "**둘(셋) 중 하나**"로 쓰고 선택지 사이에 **'또는'** 동그라미를 넣는다.
     (예: 카드 내기 *또는* LIAR!, 한 장 가져오기 *또는* CALL!, 돌리기 *또는* 방패 *또는* 안 하기)
   - 플레이어가 "내 차례에 뭘 할 수 있지?"를 가장 먼저 알게 하는 것이 목적이다.
4. **상자로 감싸지 않는다.** 칸은 가는 선(글씨색 22~30%)으로만 나눈다.
5. **그림은 실제 코드 그림이다.** 카드·버튼·아이콘·프로필은 게임에서 쓰는 위젯을 그대로 쓴다.
   비슷하게 다시 그리지 않는다. 사람은 `MosiFace` 프로필 캐릭터로 그린다(웃는 얼굴 동그라미 금지).
6. **색은 로비 게임 색이다.** `MosiGameArt.of(gameId).detailTheme`(설명보기 색, 없으면 선반 색)에서
   `GameRulePalette.fromShelf`로 만든다. 흰 판을 쓰지 않는다.
7. **드문 예외는 뺀다.** FOLD·포카드처럼 가끔 나오는 규칙은 룰북에 넣지 않는다(그 상황에 화면이 알려 준다).
   꼭 필요한 작전은 작은 '팁' 꼬리표 한 줄로만 넣는다.
8. **문구 규칙**
   - 제목은 동사로 짧게: "5장씩 받기", "한 장 가져오기", "멈춘 자리가 맞아요".
   - 단계 설명은 두 줄, 긴 보충 설명은 네 줄 이내로 표시한다. `\n`을 직접 넣지 않고
     `MosiBalancedText`가 공백 단위로 균형을 맞춘다. 네 단어 이상이면 한 단어만 마지막
     줄에 남기지 않으며, 필요한 경우 글자 크기를 최대 15%까지 줄인다.
   - 숫자는 숫자로: 1~3장, 30초, 16칸 중 4칸, −1/−2.
   - 승리 칸 제목은 "마지막까지 살아남으세요"처럼 **행동을 권하는 말**로 쓴다("~가 이깁니다"는 아래 설명으로).
   - 라이어스는 '룰렛' 대신 **'벌칙'** 이라고 쓴다.
   - 게임 이름 알약, "한 판은 이렇게 돌아갑니다" 같은 머리 문장은 넣지 않는다. 맨 위는 **'게임 규칙'** 크게.
   - 네 언어(ko/en/zh-Hans/zh-Hant)를 모두 넣는다.
9. **'게임 설명 다시 보기' 버튼을 강조한다(태블릿만).** 아래 왼쪽 고정, '알겠어요'와 다른 색의 채움 버튼 + ▶ 동그라미.
   누르면 게임 시작 전 튜토리얼(`GameTutorial`)을 다시 띄운다. **휴대폰에는 두지 않고 '알겠어요' 하나를 판 너비로 둔다.**
10. **단계마다 머리글을 단다.** ②의 "내 차례에는 둘 중 하나"처럼 ①·③에도 강조색 머리글(`GameRuleStep.label`)을 단다
    (예: ① `GameRuleCopy.start` '게임 시작', ③ '라운드 끝' · 'LIAR가 나오면' · '모두 고르면').
    **번호 동그라미 ①②③은 태블릿에만** 붙이고, 휴대폰은 머리글 글씨만 남긴다(세로는 ①·③ 머리글도 생략).
11. **설명 글씨는 잘 보이게.** 연한 `fgDim` 대신 본문 색 투명도 .94(`dimAlpha`), 굵기 500,
    크기는 태블릿 15.5 · 휴대폰 세로 14 · 가로 12.5가 기본이다.
12. **바탕은 글씨가 잘 읽히는 색으로.** 로비 색이 채도 높은 빨강처럼 작은 글씨를 죽이면 `GameRulePalette(...)`로
    밝은 바탕 + 진한 글씨를 직접 정하고, 게임 색은 번호·머리글·'알겠어요'에만 쓴다(러시안 룰렛 참고).

---

## 2. 배치와 크기

### 태블릿 (1040×680, `MosiGameModalFrame`이 화면에 맞춰 줄임)

```text
게임 규칙(32)                                                [×](44)
① 게임 시작(17)    →  ② 내 차례에는 둘 중 하나(17, 강조색)   →  ③ 라운드 끝(17)
   그림(높이142)        그림120 [또는48] 그림120               그림(142)
   제목18/설명15.5                                             제목/설명
─────────────────────────────────────────────────────────────── (가는 선)
 꼭 알아야 할 규칙 (flex 135)      │  마지막까지 살아남으세요 (flex 100)
[▶ 게임 설명 다시 보기](252×56)                         [알겠어요](168×56)
```
단계 폭 비율 ① 80 : ② 210 : ③ 100. 패딩 24/28. 태블릿 모달 전체는
`TabletGameSideBar`가 안전 영역의 `Alignment.center`에 배치하며 위·아래로 치우치지 않는다.

### 휴대폰 세로 (366×726 = 화면 높이 86%, 넘치면 줄임)
'게임 규칙'(24) → ① 가로 줄(그림·글) → ─ → ②(머리글, 그림70, 또는42) → ─ → ③ 가로 줄 → ─ → 아래 칸들(세로로) → '알겠어요'(판 너비, 높이48).
그림이 큰 게임은 `GameRuleChoice.artHeight`로 ② 높이를 늘린다(라이어스 Liar 버튼 84 → 86).

### 휴대폰 가로 (720×351 = 화면 높이 90%)
'게임 규칙'(22) → ①→②→③ 한 줄(머리글 13.5, 그림60/64, 제목14, 설명12.5) → ─ → 아래 칸 둘(세로선) → '알겠어요'(판 너비, 높이40).

선택지가 셋이면 '또는'은 0.72배로 줄어든다(코드가 자동 처리).

---

## 3. 색 정하기

```dart
final palette = GameRulePalette.fromShelf(
  MosiGameArt.of('my_game').detailTheme,
  // 아래는 필요할 때만 덮어쓴다.
  tutorialBg: ...,   // '알겠어요'(btnBg)와 겹치면 다른 색으로
  shadow: ...,       // 태블릿 판 그림자
  hairlineAlpha: .3, // 바탕이 밝거나 채도가 높으면 .3
);
```

| 자리 | 기본값 | 라이어스 | 파이널콜 | 러시안 룰렛 |
| --- | --- | --- | --- | --- |
| 바탕 | ground | 먹갈 #2B1F1B | 파랑 #2F6FD0 | **크림 #F4EDE0**(직접 정함) |
| 글씨 | fg | 뼈색 #F2EADB | 흰색 | 먹색 #121110 |
| 설명 글씨 | fg .94 | 뼈색 .94 | 흰색 .94 | 먹색 .9 |
| 강조(단계 이름·화살표·또는) | accB | 금 #E2C27E | 노랑 #F2E14C | 빨강 #B3201F |
| 알겠어요 | btnBg/btnFg | 빨강/뼈색 | 노랑/남색 | 빨강/크림 |
| 게임 설명 다시 보기(태블릿) | 강조색/deep | 금/먹 | **흰/남색**(덮어씀) | 먹/크림 |
| 번호 ①②③(태블릿) | btnBg | 빨강 | 노랑 | 빨강 |

---

## 4. 코드 뼈대 (새 게임)

```dart
// lib/shared/widgets/rule_summary.dart
final GameRulePalette myGameRulePalette =
    GameRulePalette.fromShelf(MosiGameArt.of('my_game').detailTheme);

GameRuleSummaryContent myGameRuleContent(GameRuleSize size) {
  final tablet = size == GameRuleSize.tablet;
  return GameRuleSummaryContent(
    start: GameRuleStep(art: /* 실제 위젯, 크기는 size로 */, title: ..., body: ...),
    turn: GameRuleChoice(
      label: '내 차례에는 둘 중 하나',
      options: [GameRuleStep(...), GameRuleStep(...)],
    ),
    result: GameRuleStep(...),
    notes: [
      /* 꼭 알아야 할 규칙 한 칸 */,
      GameRuleNote(
        art: GameRuleSurvivorIcon(size: tablet ? 46 : 36), // 팀전은 GameRuleTeamIcon
        title: GameRuleCopy.survive,
        body: '끝까지 남은 한 명이 이깁니다',
      ),
    ],
  );
}

// 태블릿 메뉴: roleDialogBuilder: (_) => TabletGameRuleSummary(
//   palette: myGameRulePalette, content: myGameRuleContent,
//   onReplayTutorial: () => replayGameTutorial(context,
//     tutorial: const MyGameTutorial(), device: GameTutorialStandaloneDevice.tablet))
// 휴대폰: showPhoneRippleDialog(builder: (_) => PhoneGameRuleSummary(...device: phone, uid: 내 uid))
```

공용 조각: `GameRuleNote`(그림+제목+설명, `below`로 팁), `GameRuleTip`(꼬리표 한 줄),
`GameRuleSurvivorIcon`·`GameRuleTeamIcon`(MosiFace + 왕관), `GameRuleScope.of(context)`(색·글자 크기).
아래 칸은 넘치면 자동으로 줄어든다(긴 언어 대비). 그래도 en·zh에서 한 번 눈으로 확인한다.

---

## 5. 조작 안내 모션 (게임 시작 전 투어·턴 안내)

룰북과 같은 느낌으로, 게임 화면 위 안내는 **"화면이 스스로"** 보여 준다.

1. 할 곳만 남기고 나머지는 어둡게(약 76%). 밝은 구멍 테두리에 은은한 빛.
2. **실제 요소가 움직인다**(카드가 살짝 뜨고, 버튼이 한 번 눌리고). 손가락 그림·따로 떠 있는 선·원 금지.
3. 방향이 필요할 때만 쉐브론(›) 하나.
4. 글은 어두운 빈자리에 **한 줄**만(예: "여기서 카드를 골라요").
5. 두 단계 행동은 어둠이 옮겨 간다(손패 → 제출 버튼).
6. **절대 대신 누르지 않는다.** 안내를 닫는 터치는 그대로 아래 화면에 전달한다.
7. 한 번 본 안내는 다시 띄우지 않는다(`GameTourSeenStore`, 기기 기준).
8. 공용 위젯: `game_kit/lib/phone/widgets/game_action_tour.dart`(`GameActionTour`, `GameTourStep`).

---

## 6. 디자인 작업 순서 (Claude Design)

1. 실제 위젯 코드에서 크기·색·간격 값을 읽는다. 추정하지 않는다.
2. 캔버스에 태블릿 보드 + 휴대폰 보드를 그린다(휴대폰은 실제 게임 화면 위에 띄운 모습 + 판만 1:1).
3. 사용자 확인 전에는 코드에 넣지 않는다. 코멘트는 그 스레드에 답하고 세션에는 한 줄만.
4. 확인 후 `GameRuleSummaryContent`로 옮긴다. `flutter analyze`와 해당 패키지 테스트를 돌린다.

## 7. 완료 체크리스트

- [ ] ①②③이 그 게임의 실제 규칙 문서와 맞다(규칙에 없는 동작을 만들지 않았다)
- [ ] ②가 "둘(셋) 중 하나"이고 사이에 '또는'이 있다
- [ ] 상자 없이 선으로만 나뉜다, 넘김·스크롤이 없다
- [ ] 그림이 모두 실제 위젯/에셋이다(카드·버튼·MosiFace)
- [ ] 색이 `fromShelf(로비 색)`에서 왔고(글씨가 안 보이면 직접 정함) '게임 설명 다시 보기'와 '알겠어요' 색이 다르다
- [ ] ①②③ 모두 머리글이 있고, 번호와 '게임 설명 다시 보기'는 태블릿에만 있다
- [ ] 설명 글씨가 연하지 않다(`dim` 투명도 .9 이상)
- [ ] '게임 설명 다시 보기'가 그 게임 튜토리얼을 연다
- [ ] 네 언어 문구가 있고, en·zh에서 넘치지 않는다
- [ ] 태블릿(1194×834)·휴대폰 세로(390×844)·가로(844×390)에서 화면으로 확인했다
