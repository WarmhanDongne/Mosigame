# 한글 줄바꿈 규칙 (한 글자 단위로 잘려 내려가는 현상 방지)

## 현상
한글은 기본 설정에서 **음절(글자) 사이 어디서든** 줄이 나뉩니다.
그래서 폭이 조금만 모자라도 `…할 수 있으며, 철회 이후에는 통계를 전송하지 않습` / `니다.` 처럼
단어 중간이 끊기거나 마지막 한두 글자만 다음 줄로 내려갑니다.

- 웹(Claude Design·HTML): CSS 기본값 `word-break: normal`이 한글을 글자 단위로 끊습니다.
- Flutter: `Text`가 한글을 글자 단위로 끊습니다(띄어쓰기 단위 옵션 없음).

## 디자인할 때 (Claude Design / HTML)
- 모든 artboard의 `<helmet>` 기본 규칙에 넣습니다.
  `body{margin:0;word-break:keep-all;overflow-wrap:break-word}`
  - `keep-all`: 한글도 띄어쓰기에서만 줄을 나눔
  - `overflow-wrap:break-word`: 띄어쓰기 없는 아주 긴 단어(URL 등)만 예외로 끊음
- 버튼·칩·라벨처럼 한 줄이어야 하는 글자는 `white-space: nowrap; flex-shrink: 0`.
- 좁은 칸에 긴 문장을 넣지 말고, 필요하면 의도한 위치에 `<br>`로 직접 나눕니다.
- 확인할 때 "마지막 줄에 한두 글자만 남았는지", "단어 중간이 끊겼는지"를 꼭 봅니다.

## 코드에 적용할 때 (Flutter)
- 1~2줄짜리 짧은 안내·제목: `MosiBalancedText`(game_kit/mosi_ui) 사용.
  공백 단위로 균형 있게 나누고, 안 되면 글자 크기를 조금 줄입니다.
- 여러 줄 본문(약관, 룰북 설명 등): 단어 안 글자 사이에 `⁠`(WORD JOINER)를 넣어
  Flutter가 단어 중간에서 끊지 못하게 합니다.
  예: `game_kit/lib/rulebook/game_rule_summary.dart`의 `_keepRuleWordsTogether`.
  → 공용 헬퍼로 빼서 같은 방식을 쓰는 것을 권장합니다.
- 버튼·칩 라벨: `maxLines: 1` + `softWrap: false`, 부족하면 `FittedBox(fit: BoxFit.scaleDown)`.
- 새 문구를 넣으면 `test/lobby_text_fit_test.dart` 같은 글자 맞춤 테스트로 작은 화면에서도 확인합니다.
