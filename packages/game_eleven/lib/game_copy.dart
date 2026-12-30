// [game_copy.dart] 는 ELEVEN에서만 쓰는 화면 문구를 모아 두는 파일이다.
//
// - [Package] : ELEVEN
// - [Copy] : 게임 화면 문구의 번역 키(getter)
//
// 노션 개발 계획 S4·Q64: 다국어 구조와 키는 앱 골격에서 만들고, 한국어로 화면을 완성한 뒤
// S7(2026-11-25)에 en·zh-Hans·zh-Hant 번역을 GameLocale.select로 일괄 적용했다.
// 게임 이름은 ko 일레븐, en·zh-Hans·zh-Hant ELEVEN(하준 결정 2026-11-25, 계약 10절 1).
// 한국어는 시안 원문 그대로다(test/shared/screen_copy_test.dart). 실기기에서 언어별 긴 문장·
// 잘림·줄바꿈은 S8에서 확인한다.
// 공통 문구(GAME START, 인원 부족 등)는 game_kit의 GameFlowCopy를 쓴다.
// v1 화면 전용 문구(토스트·최종 동점 뽑기·점수판 등)는 #248 정리에서 삭제했다.

// ========================[ import ]==========================
import 'package:game_kit/localization/game_locale.dart';

// ============================================================

abstract final class ElevenCopy {
  static String get title => GameLocale.select(
    ko: '일레븐',
    en: 'ELEVEN',
    zhHans: 'ELEVEN',
    zhHant: 'ELEVEN',
  );

  static String round(int round) => GameLocale.select(
    ko: '$round / 11 라운드',
    en: 'Round $round / 11',
    zhHans: '第 $round / 11 回合',
    zhHant: '第 $round / 11 回合',
  );

  static String get firstPlayerDraw => GameLocale.select(
    ko: '선공 뽑기',
    en: 'First-player draw',
    zhHans: '先手抽签',
    zhHant: '先手抽籤',
  );

  static String pickTurn(String nickname) => GameLocale.select(
    ko: '$nickname 님이 타일을 고르세요',
    en: '$nickname, pick a tile',
    zhHans: '请 $nickname 选牌',
    zhHant: '請 $nickname 選牌',
  );

  static String drawWinnerFirst(String nickname) => GameLocale.select(
    ko: '$nickname 님이 선공입니다',
    en: '$nickname goes first',
    zhHans: '$nickname 先手',
    zhHant: '$nickname 先手',
  );

  static String choosing(String nickname) => GameLocale.select(
    ko: '$nickname 님이 고르는 중',
    en: '$nickname is choosing',
    zhHans: '$nickname 正在选择',
    zhHant: '$nickname 正在選擇',
  );

  static String get first =>
      GameLocale.select(ko: '선공', en: 'First', zhHans: '先手', zhHant: '先手');
  static String get second =>
      GameLocale.select(ko: '후공', en: 'Second', zhHans: '后手', zhHant: '後手');

  static String roundWinner(String nickname) => GameLocale.select(
    ko: '$nickname 님 승리',
    en: '$nickname wins',
    zhHans: '$nickname 获胜',
    zhHant: '$nickname 獲勝',
  );

  static String get roundTie =>
      GameLocale.select(ko: '동점', en: 'Tie', zhHans: '平局', zhHant: '平局');

  static String winner(String nickname) => GameLocale.select(
    ko: '$nickname 님 최종 승리',
    en: '$nickname wins the game',
    zhHans: '$nickname 最终获胜',
    zhHant: '$nickname 最終獲勝',
  );

  static String earlyEnd(int remaining, int gap) => GameLocale.select(
    ko: '남은 $remaining라운드보다 점수 차($gap)가 커 조기 종료',
    en: 'Ended early: the gap ($gap) is larger than the $remaining rounds left',
    zhHans: '分差（$gap）大于剩余的 $remaining 回合，提前结束',
    zhHant: '分差（$gap）大於剩餘的 $remaining 回合，提前結束',
  );

  static String get black =>
      GameLocale.select(ko: '흑', en: 'Black', zhHans: '黑', zhHant: '黑');
  static String get white =>
      GameLocale.select(ko: '백', en: 'White', zhHans: '白', zhHant: '白');

  static String get submit =>
      GameLocale.select(ko: '제출', en: 'Submit', zhHans: '提交', zhHant: '提交');

  static String get submitted => GameLocale.select(
    ko: '제출 완료 · 상대를 기다리는 중',
    en: 'Submitted · Waiting for opponent',
    zhHans: '已提交 · 等待对手',
    zhHant: '已提交 · 等待對手',
  );

  static String get restart => GameLocale.select(
    ko: '다시 하기',
    en: 'Play again',
    zhHans: '再来一局',
    zhHant: '再來一局',
  );
  static String get toLobby => GameLocale.select(
    ko: '대기실로',
    en: 'To lobby',
    zhHans: '返回大厅',
    zhHant: '返回大廳',
  );
}

/// 시안 A(느와르) 화면 문구 키입니다(S5-0b). 원문은 docs/design/eleven/screens.md
/// 4절의 화면별 “문구” 열이고, 값은 그 원문 그대로입니다. 레인 A·B는 이 파일을
/// 고치지 않고 아래 키만 씁니다. 번역은 S7에서 GameLocale.select로 번역을 적용했다.
///
/// - [who]는 화면에 보이는 사람 표시입니다. 시안은 좌석 표시 “A”/“B”로 그렸습니다.
/// - 숫자·점수·시간 자체(“7”, “6 : 2”, “0:42”)는 문구가 아니라 값이므로 키가 없습니다.
/// - 원문의 줄바꿈 `<br>`은 `\n`입니다(T09, T10 토스트).
abstract final class ElevenScreenCopy {
  // ===========================================================================
  // 태블릿 공통 (T01–T13)
  // ===========================================================================

  /// 상태 pill: T13 “승리”.
  static String get pillWin =>
      GameLocale.select(ko: '승리', en: 'Win', zhHans: '胜利', zhHant: '勝利');

  /// 상태 pill: T13 “패배”.
  static String get pillLose =>
      GameLocale.select(ko: '패배', en: 'Defeat', zhHans: '失败', zhHant: '失敗');

  /// 메뉴 버튼 aria: “게임 규칙 열기”.
  static String get menuRules => GameLocale.select(
    ko: '게임 규칙 열기',
    en: 'Open game rules',
    zhHans: '打开游戏规则',
    zhHant: '打開遊戲規則',
  );

  /// 메뉴 버튼 aria: “게임 설정 열기”.
  static String get menuSettings => GameLocale.select(
    ko: '게임 설정 열기',
    en: 'Open game settings',
    zhHans: '打开游戏设置',
    zhHant: '打開遊戲設定',
  );

  // --- 전적판 (T04–T09) ------------------------------------------------------

  /// 선공 칸 배지: “선”.
  static String get firstBadge =>
      GameLocale.select(ko: '선', en: '1st', zhHans: '先', zhHant: '先');

  // --- 중앙 종료 문구 ----------------------------------------------------------

  /// T10 “게임 조기 종료”.
  static String get toastEarlyEnd => GameLocale.select(
    ko: '게임 조기 종료',
    en: 'Game ended early',
    zhHans: '游戏提前结束',
    zhHant: '遊戲提前結束',
  );

  /// 프로토타입 ⑦ 11라운드 정상 종료 “게임 종료”.
  static String get toastGameOver => GameLocale.select(
    ko: '게임 종료',
    en: 'Game over',
    zhHans: '游戏结束',
    zhHant: '遊戲結束',
  );

  // --- 최종 결과 (T13) -------------------------------------------------------
  /// T13 머리 라벨 “최종 점수”.
  static String get finalScoreLabel => GameLocale.select(
    ko: '최종 점수',
    en: 'Final score',
    zhHans: '最终比分',
    zhHant: '最終比分',
  );

  /// 일찍 끝난 판의 머리 라벨 “조기 종료 · 최종 점수”.
  static String get finalScoreEarly => GameLocale.select(
    ko: '조기 종료 · 최종 점수',
    en: 'Early end · Final score',
    zhHans: '提前结束 · 最终比分',
    zhHant: '提前結束 · 最終比分',
  );

  /// 버튼 “다시하기”.
  static String get restart => GameLocale.select(
    ko: '다시하기',
    en: 'Play again',
    zhHans: '再来一局',
    zhHant: '再來一局',
  );

  /// 버튼 “HOME”.
  static String get home =>
      GameLocale.select(ko: 'HOME', en: 'HOME', zhHans: 'HOME', zhHant: 'HOME');

  // ===========================================================================
  // 휴대폰 공통 (P01–P10, G1–G7)
  // ===========================================================================
  /// 플레이어 칩: “나”.
  static String get me =>
      GameLocale.select(ko: '나', en: 'Me', zhHans: '我', zhHant: '我');

  /// 상단 점수 칩 aria: 시안 P05-W “점수 나 1, 상대 2”.
  static String scoreLabel(int mine, int theirs) => GameLocale.select(
    ko: '점수 나 $mine, 상대 $theirs',
    en: 'Score: me $mine, opponent $theirs',
    zhHans: '比分 我 $mine，对手 $theirs',
    zhHant: '比分 我 $mine，對手 $theirs',
  );

  /// 아이콘 버튼 aria: “규칙 보기”.
  static String get rules => GameLocale.select(
    ko: '규칙 보기',
    en: 'View rules',
    zhHans: '查看规则',
    zhHant: '查看規則',
  );

  /// 패널 값: “흑 6”, “백 7”.
  static String tileName(String color, int value) => GameLocale.select(
    ko: '$color $value',
    en: '$color $value',
    zhHans: '$color $value',
    zhHant: '$color $value',
  );

  /// 손패 선택 배지: “선택”.
  static String get selectedBadge =>
      GameLocale.select(ko: '선택', en: 'Selected', zhHans: '已选', zhHant: '已選');

  /// 제출 버튼: P02·P05·P09 “제출하기”.
  static String get submit =>
      GameLocale.select(ko: '제출하기', en: 'Submit', zhHans: '提交', zhHant: '提交');

  /// 안내: P02·P09 “제출하면 취소할 수 없어요”.
  static String get submitIsFinal => GameLocale.select(
    ko: '제출하면 취소할 수 없어요',
    en: 'You can\'t undo a submission',
    zhHans: '提交后无法撤回',
    zhHant: '提交後無法撤回',
  );

  /// 패널 라벨: P03·P05 “선택한 타일”.
  static String get selectedTile => GameLocale.select(
    ko: '선택한 타일',
    en: 'Selected tile',
    zhHans: '已选的牌',
    zhHant: '已選的牌',
  );

  /// 배지: P04·P07 “제출 완료”.
  static String get submittedBadge => GameLocale.select(
    ko: '제출 완료',
    en: 'Submitted',
    zhHans: '已提交',
    zhHant: '已提交',
  );

  /// 패널 라벨: P04·P07 “이번 라운드에 낸 타일”.
  static String get submittedTileLabel => GameLocale.select(
    ko: '이번 라운드에 낸 타일',
    en: 'Tile played this round',
    zhHans: '本回合出的牌',
    zhHant: '本回合出的牌',
  );

  /// 안내: P04 “태블릿에는 흑색만 보여요”, P07 “태블릿에는 백색만 보여요”.
  static String tabletShowsColorOnly(String color) => GameLocale.select(
    ko: '태블릿에는 $color색만 보여요',
    en: 'The tablet shows only the color ($color)',
    zhHans: '平板上只显示颜色（$color）',
    zhHant: '平板上只顯示顏色（$color）',
  );

  /// 대시 상자·안내: P04·P06·P07·G3 “결과는 태블릿에서 확인해요”.
  static String get resultOnTablet => GameLocale.select(
    ko: '결과는 태블릿에서 확인해요',
    en: 'See the result on the tablet',
    zhHans: '请在平板上查看结果',
    zhHant: '請在平板上查看結果',
  );

  // --- 상태 칩 태그 ----------------------------------------------------------
  /// 태그: P01·G1–G5 “선공 뽑기”.
  static String get tagFirstDraw => GameLocale.select(
    ko: '선공 뽑기',
    en: 'First-player draw',
    zhHans: '先手抽签',
    zhHant: '先手抽籤',
  );

  /// 태그: P02·P09 “5R · 선공”.
  static String tagFirst(int round) => GameLocale.select(
    ko: '${round}R · 선공',
    en: '${round}R · First',
    zhHans: '${round}R · 先手',
    zhHant: '${round}R · 先手',
  );

  /// 태그: P03·P05 “5R · 후공”.
  static String tagSecond(int round) => GameLocale.select(
    ko: '${round}R · 후공',
    en: '${round}R · Second',
    zhHans: '${round}R · 后手',
    zhHant: '${round}R · 後手',
  );

  /// 태그: P04 “5R · 후공 차례”.
  static String tagSecondTurn(int round) => GameLocale.select(
    ko: '${round}R · 후공 차례',
    en: '${round}R · Second\'s turn',
    zhHans: '${round}R · 后手回合',
    zhHant: '${round}R · 後手回合',
  );

  /// 태그: P06 “5R · 시간 초과”.
  static String tagTimeout(int round) => GameLocale.select(
    ko: '${round}R · 시간 초과',
    en: '${round}R · Time out',
    zhHans: '${round}R · 超时',
    zhHant: '${round}R · 超時',
  );

  /// 태그: P08·G6 “5R 결과”.
  static String tagRoundResult(int round) => GameLocale.select(
    ko: '${round}R 결과',
    en: '${round}R result',
    zhHans: '${round}R 结果',
    zhHant: '${round}R 結果',
  );

  /// 태그: G7 “조기 종료”.
  static String get tagEarlyEnd => GameLocale.select(
    ko: '조기 종료',
    en: 'Early end',
    zhHans: '提前结束',
    zhHant: '提前結束',
  );

  // --- P01 / G1 뽑기 내 차례 (결정 9: 같은 화면) ---------------------------------

  /// 제목: P01·G1 “태블릿에서 카드를 뽑아요”.
  static String get drawOnTablet => GameLocale.select(
    ko: '태블릿에서 카드를 뽑아요',
    en: 'Draw a card on the tablet',
    zhHans: '在平板上抽牌',
    zhHant: '在平板上抽牌',
  );

  /// 보조: P01·G1·G2 “더 큰 숫자를 뽑은 사람이 1라운드 선공이에요”.
  static String get drawRuleFirst => GameLocale.select(
    ko: '더 큰 숫자를 뽑은 사람이 1라운드 선공이에요',
    en: 'The higher number goes first in round 1',
    zhHans: '抽到较大数字的人在第 1 回合先手',
    zhHant: '抽到較大數字的人在第 1 回合先手',
  );

  // --- G2 상대가 먼저 뽑는 중 ---------------------------------------------------
  /// 상태·제목: “상대가 먼저 뽑고 있어요”. 휴대폰은 상대 닉네임을 표시하지 않아요.
  static String get drawOtherFirst => GameLocale.select(
    ko: '상대가 먼저 뽑고 있어요',
    en: 'Opponent is drawing first',
    zhHans: '对手正在先抽',
    zhHant: '對手正在先抽',
  );

  /// 본문: “상대가 뽑으면 내 차례예요”.
  static String get drawAfterOther => GameLocale.select(
    ko: '상대가 뽑으면 내 차례예요',
    en: 'My turn after my opponent draws',
    zhHans: '对手抽完后轮到我',
    zhHant: '對手抽完後輪到我',
  );

  // --- G3 뽑은 뒤 대기 --------------------------------------------------------
  /// 상태: “뽑았어요 · 상대를 기다려요”.
  static String get drawPickedWaiting => GameLocale.select(
    ko: '뽑았어요 · 상대를 기다려요',
    en: 'Drawn · Waiting for opponent',
    zhHans: '已抽 · 等待对手',
    zhHant: '已抽 · 等待對手',
  );

  /// 제목: “뽑았어요”.
  static String get drawPicked =>
      GameLocale.select(ko: '뽑았어요', en: 'Drawn', zhHans: '已抽', zhHant: '已抽');

  /// 본문: “상대가 뽑으면 두 숫자를 함께 공개해요”.
  static String get drawRevealTogether => GameLocale.select(
    ko: '상대가 뽑으면 두 숫자를 함께 공개해요',
    en: 'Both numbers are revealed after my opponent draws',
    zhHans: '对手抽完后同时公开两个数字',
    zhHant: '對手抽完後同時公開兩個數字',
  );

  // --- G4 / G5 뽑기 결과 ------------------------------------------------------
  /// 상태·제목: G4 “내가 선공이에요”.
  static String get drawIAmFirst => GameLocale.select(
    ko: '내가 선공이에요',
    en: 'I\'m first',
    zhHans: '我是先手',
    zhHant: '我是先手',
  );

  /// 상태·제목: G5 “상대가 선공이에요”.
  static String get drawOtherIsFirst => GameLocale.select(
    ko: '상대가 선공이에요',
    en: 'Opponent is first',
    zhHans: '对手是先手',
    zhHant: '對手是先手',
  );

  /// 그림 줄: G4·G5·G6 “vs”.
  static String get versus =>
      GameLocale.select(ko: 'vs', en: 'vs', zhHans: 'vs', zhHant: 'vs');

  /// 본문: G4 “7 vs 3 · 더 큰 숫자를 뽑았어요”.
  static String drawIWon(int mine, int theirs) => GameLocale.select(
    ko: '$mine vs $theirs · 더 큰 숫자를 뽑았어요',
    en: '$mine vs $theirs · I drew the higher number',
    zhHans: '$mine vs $theirs · 我抽到了较大的数字',
    zhHant: '$mine vs $theirs · 我抽到了較大的數字',
  );

  /// 본문: G5 “3 vs 7 · 상대가 더 큰 숫자를 뽑았어요”.
  static String drawOtherWon(int mine, int theirs) => GameLocale.select(
    ko: '$mine vs $theirs · 상대가 더 큰 숫자를 뽑았어요',
    en: '$mine vs $theirs · Opponent drew the higher number',
    zhHans: '$mine vs $theirs · 对手抽到了较大的数字',
    zhHant: '$mine vs $theirs · 對手抽到了較大的數字',
  );

  /// 보조: G4 “1라운드는 내가 먼저 내요”.
  static String get drawIPlayFirst => GameLocale.select(
    ko: '1라운드는 내가 먼저 내요',
    en: 'I play first in round 1',
    zhHans: '第 1 回合我先出',
    zhHant: '第 1 回合我先出',
  );

  /// 보조: G5 “1라운드는 상대 다음에 내요”.
  static String get drawIPlayAfter => GameLocale.select(
    ko: '1라운드는 상대 다음에 내요',
    en: 'I play after my opponent in round 1',
    zhHans: '第 1 回合我在对手之后出',
    zhHant: '第 1 回合我在對手之後出',
  );

  // --- P02 선공 선택 중 --------------------------------------------------------
  /// 상태: “타일을 고르고 제출하세요”.
  static String get firstChoose => GameLocale.select(
    ko: '타일을 고르고 제출하세요',
    en: 'Pick a tile and submit',
    zhHans: '选一张牌并提交',
    zhHant: '選一張牌並提交',
  );

  /// 패널 라벨: “이 타일을 낼까요?”.
  static String get confirmTile => GameLocale.select(
    ko: '이 타일을 낼까요?',
    en: 'Play this tile?',
    zhHans: '要出这张牌吗？',
    zhHant: '要出這張牌嗎？',
  );

  /// 패널 빈 자리(선택 전) 라벨: “타일을 골라 주세요”. 프로토타입 ② 휴대폰 A 0ms 프레임 원문.
  static String get pickTilePrompt => GameLocale.select(
    ko: '타일을 골라 주세요',
    en: 'Pick a tile',
    zhHans: '请选一张牌',
    zhHant: '請選一張牌',
  );

  /// 패널 빈 자리 값: “—”. 프로토타입 ② 원문.
  static String get emptyValue =>
      GameLocale.select(ko: '—', en: '—', zhHans: '—', zhHant: '—');

  // --- P03 후공 미리 선택 ------------------------------------------------------
  /// 안내: “선공 색을 본 뒤 바꿔도 돼요”.
  static String get preselectChangeLater => GameLocale.select(
    ko: '선공 색을 본 뒤 바꿔도 돼요',
    en: 'You can change after seeing the first color',
    zhHans: '看到先手颜色后还可以更换',
    zhHant: '看到先手顏色後還可以更換',
  );

  /// 잠긴 버튼: “선공 제출 후 제출 가능”.
  static String get submitLocked => GameLocale.select(
    ko: '선공 제출 후 제출 가능',
    en: 'Available after first player submits',
    zhHans: '先手提交后才能提交',
    zhHant: '先手提交後才能提交',
  );

  /// 안내: “내 차례는 상대 차례 이후 시작해요”.
  static String get myTurnAfter => GameLocale.select(
    ko: '내 차례는 상대 차례 이후 시작해요',
    en: 'My turn starts after my opponent\'s turn',
    zhHans: '我的回合在对手之后开始',
    zhHant: '我的回合在對手之後開始',
  );

  /// 결과 화면의 상대 이름 자리: “상대방”. 휴대폰은 상대 닉네임을 표시하지 않아요.
  static String get opponentLabel =>
      GameLocale.select(ko: '상대방', en: 'Opponent', zhHans: '对手', zhHant: '對手');

  // --- P04 선공 제출 완료 ------------------------------------------------------
  /// 상태: “상대가 고르는 중이에요”.
  static String get opponentChoosing => GameLocale.select(
    ko: '상대가 고르는 중이에요',
    en: 'Opponent is choosing',
    zhHans: '对手正在选择',
    zhHant: '對手正在選擇',
  );

  // --- P05 후공 제출 가능 ------------------------------------------------------
  /// 상태: “내 차례예요 · 타일을 고르고 제출하세요”.
  static String get secondChoose => GameLocale.select(
    ko: '내 차례예요 · 타일을 고르고 제출하세요',
    en: 'My turn · Pick a tile and submit',
    zhHans: '轮到我 · 选一张牌并提交',
    zhHant: '輪到我 · 選一張牌並提交',
  );

  // --- P06 시간 초과 자동 제출 --------------------------------------------------
  /// 상태: “시간이 지나 타일이 자동으로 제출됐어요”.
  static String get autoSubmittedStatus => GameLocale.select(
    ko: '시간이 지나 타일이 자동으로 제출됐어요',
    en: 'Time ran out, so a tile was submitted for me',
    zhHans: '时间到，已自动提交一张牌',
    zhHant: '時間到，已自動提交一張牌',
  );

  /// 배지: “자동 제출”.
  static String get autoSubmittedBadge => GameLocale.select(
    ko: '자동 제출',
    en: 'Auto-submitted',
    zhHans: '自动提交',
    zhHant: '自動提交',
  );

  /// 패널 라벨: “남은 타일 중 무작위로”.
  static String get autoSubmittedLabel => GameLocale.select(
    ko: '남은 타일 중 무작위로',
    en: 'Randomly from remaining tiles',
    zhHans: '从剩余牌中随机',
    zhHant: '從剩餘牌中隨機',
  );

  /// 안내: “이번 라운드에 냈어요”.
  static String get autoSubmittedNote => GameLocale.select(
    ko: '이번 라운드에 냈어요',
    en: 'Played this round',
    zhHans: '本回合已出',
    zhHant: '本回合已出',
  );

  // --- 결과·다음 라운드 전환 -------------------------------------------------------

  /// 선공 표식: “선공”.
  static String get firstMark =>
      GameLocale.select(ko: '선공', en: 'First', zhHans: '先手', zhHant: '先手');

  /// 후공 도장: “후공”.
  static String get secondMark =>
      GameLocale.select(ko: '후공', en: 'Second', zhHans: '后手', zhHant: '後手');

  // --- v3 태블릿 뽑기 표 -------------------------------------------------------
  /// 뽑을 사람 쪽 표: “카드를 한 장 고르세요”.
  static String get ticketPick => GameLocale.select(
    ko: '카드를 한 장 고르세요',
    en: 'Pick one card',
    zhHans: '请选一张牌',
    zhHant: '請選一張牌',
  );

  /// 기다리는 쪽 표: “상대가 고르는 중”.
  static String get ticketOtherPicking => GameLocale.select(
    ko: '상대가 고르는 중',
    en: 'Opponent is picking',
    zhHans: '对手正在选牌',
    zhHant: '對手正在選牌',
  );

  /// 두 장을 뒤집기 직전 표: “큰 숫자가 선공”.
  static String get ticketHighFirst => GameLocale.select(
    ko: '큰 숫자가 선공',
    en: 'Higher number goes first',
    zhHans: '数字大的先手',
    zhHant: '數字大的先手',
  );

  static String get ticketIAmFirst => GameLocale.select(
    ko: '내가 선공',
    en: 'You go first',
    zhHans: '我是先手',
    zhHant: '我是先手',
  );

  static String get ticketOtherIsFirst => GameLocale.select(
    ko: '상대가 선공',
    en: 'Opponent goes first',
    zhHans: '对手是先手',
    zhHant: '對手是先手',
  );

  // --- P09 마지막 타일 --------------------------------------------------------
  /// 상태: “마지막 타일이에요 · 밀어서 제출하세요”.
  static String get lastTileStatus => GameLocale.select(
    ko: '마지막 타일이에요 · 밀어서 제출하세요',
    en: 'Last tile · Slide to submit',
    zhHans: '最后一张牌 · 滑动提交',
    zhHant: '最後一張牌 · 滑動提交',
  );

  /// 패널 라벨: “마지막 남은 타일”.
  static String get lastTileLabel => GameLocale.select(
    ko: '마지막 남은 타일',
    en: 'Last remaining tile',
    zhHans: '最后一张牌',
    zhHant: '最後一張牌',
  );

  // --- P10 게임 종료 (결정 10: 진 사람도 승자 표시) ------------------------
  /// 승자 라벨: “WINNER”.
  static String get winnerLabel => GameLocale.select(
    ko: 'WINNER',
    en: 'WINNER',
    zhHans: 'WINNER',
    zhHant: 'WINNER',
  );

  // --- G6 라운드 결과 확인 안내 ---------------------------------------------------
  /// 상태: “결과 확인 중”.
  static String get resultChecking => GameLocale.select(
    ko: '결과 확인 중',
    en: 'Checking result',
    zhHans: '正在确认结果',
    zhHant: '正在確認結果',
  );

  /// 제목: “태블릿에서 결과를 확인해요”.
  static String get checkResultOnTablet => GameLocale.select(
    ko: '태블릿에서 결과를 확인해요',
    en: 'Check the result on the tablet',
    zhHans: '请在平板上查看结果',
    zhHant: '請在平板上查看結果',
  );

  /// 본문: “이번 라운드 승패와 점수가 태블릿에 표시돼요”.
  static String get resultShownOnTablet => GameLocale.select(
    ko: '이번 라운드 승패와 점수가 태블릿에 표시돼요',
    en: 'This round\'s result and score appear on the tablet',
    zhHans: '本回合胜负和分数显示在平板上',
    zhHant: '本回合勝負和分數顯示在平板上',
  );

  /// 보조: “이긴 사람이 다음 라운드 선공이에요”.
  static String get winnerGoesFirst => GameLocale.select(
    ko: '이긴 사람이 다음 라운드 선공이에요',
    en: 'The winner goes first next round',
    zhHans: '胜者在下一回合先手',
    zhHant: '勝者在下一回合先手',
  );

  // --- G7 조기 종료 안내 ------------------------------------------------------
  /// 상태: “게임 종료”.
  static String get gameOver => GameLocale.select(
    ko: '게임 종료',
    en: 'Game over',
    zhHans: '游戏结束',
    zhHant: '遊戲結束',
  );

  /// 제목: “게임이 일찍 끝났어요”.
  static String get earlyEndTitle => GameLocale.select(
    ko: '게임이 일찍 끝났어요',
    en: 'The game ended early',
    zhHans: '游戏提前结束了',
    zhHant: '遊戲提前結束了',
  );

  /// 본문: “남은 라운드를 모두 이겨도 결과가 바뀌지 않아요”.
  static String get earlyEndReason => GameLocale.select(
    ko: '남은 라운드를 모두 이겨도 결과가 바뀌지 않아요',
    en: 'Winning every remaining round can\'t change the result',
    zhHans: '即使赢下剩余所有回合，结果也不会改变',
    zhHant: '即使贏下剩餘所有回合，結果也不會改變',
  );

  /// 보조: “최종 결과는 태블릿과 이 화면에 곧 표시돼요”.
  static String get earlyEndSoon => GameLocale.select(
    ko: '최종 결과는 태블릿과 이 화면에 곧 표시돼요',
    en: 'The final result will appear on the tablet and here soon',
    zhHans: '最终结果即将显示在平板和此画面上',
    zhHant: '最終結果即將顯示在平板和此畫面上',
  );

  // --- v2 새 UI (2026-11-29, #248) ----------------------------------------------
  /// 상태 칩: P01·G1 “카드를 뽑아요”.
  static String get drawStatusPick => GameLocale.select(
    ko: '카드를 뽑아요',
    en: 'Draw a card',
    zhHans: '抽一张牌',
    zhHant: '抽一張牌',
  );

  /// 안내: G1 “태블릿의 뒤집힌 카드 11장 중 하나를 골라 주세요”.
  static String get drawPickEleven => GameLocale.select(
    ko: '태블릿의 뒤집힌 카드 11장 중 하나를 골라 주세요',
    en: 'Pick one of the 11 face-down cards on the tablet',
    zhHans: '请从平板上的 11 张背面卡牌中选一张',
    zhHant: '請從平板上的 11 張背面卡牌中選一張',
  );

  /// 게임 결과 제목: P10·T13-D-N “무승부”.
  static String get gameDraw =>
      GameLocale.select(ko: '무승부', en: 'Draw', zhHans: '平局', zhHant: '平局');

  /// 짧은 안내: P04·P06 “결과는 태블릿에서”.
  static String get resultOnTabletShort => GameLocale.select(
    ko: '결과는 태블릿에서',
    en: 'Results on the tablet',
    zhHans: '结果请看平板',
    zhHant: '結果請看平板',
  );

  /// 상태 칩: P03-D “상대 차례예요 · 기다려 주세요”.
  static String get otherTurnWait => GameLocale.select(
    ko: '상대 차례예요 · 기다려 주세요',
    en: 'Opponent\'s turn · Please wait',
    zhHans: '对手回合 · 请稍候',
    zhHant: '對手回合 · 請稍候',
  );

  /// 접근성: P10 “무승부 · 최종 점수 x 대 y”.
  static String drawSemantics(int mine, int theirs) => GameLocale.select(
    ko: '무승부 · 최종 점수 $mine 대 $theirs',
    en: 'Draw · Final score $mine to $theirs',
    zhHans: '平局 · 最终比分 $mine 比 $theirs',
    zhHant: '平局 · 最終比分 $mine 比 $theirs',
  );

  /// 접근성: 뽑기 카드 “3번째 카드”.
  static String drawCard(int order) => GameLocale.select(
    ko: '$order번째 카드',
    en: 'Card $order',
    zhHans: '第 $order 张牌',
    zhHant: '第 $order 張牌',
  );

  /// 접근성: 지난 라운드 “3라운드 흑 WIN”.
  static String historySemantics(int round, String color, String result) =>
      GameLocale.select(
        ko: '$round라운드 $color $result',
        en: 'Round $round $color $result',
        zhHans: '第 $round 回合 $color $result',
        zhHant: '第 $round 回合 $color $result',
      );

  /// 접근성: 종료 “승리 · 최종 점수 6 대 4”.
  static String finalSemantics(String result, int mine, int theirs) =>
      GameLocale.select(
        ko: '$result · 최종 점수 $mine 대 $theirs',
        en: '$result · Final score $mine to $theirs',
        zhHans: '$result · 最终比分 $mine 比 $theirs',
        zhHant: '$result · 最終比分 $mine 比 $theirs',
      );

  // --- 휴대폰 방 화면(v3) -------------------------------------------------------
  /// 제출 손잡이: “밀어서 백 7 제출”.
  static String slideToSubmit(String tile) => GameLocale.select(
    ko: '밀어서 $tile 제출',
    en: 'Slide: $tile',
    zhHans: '滑动提交$tile',
    zhHant: '滑動提交$tile',
  );

  /// 제출 손잡이 접근성.
  static String slideSemantics(String tile) => GameLocale.select(
    ko: '오른쪽으로 밀어서 $tile 제출',
    en: 'Slide right to submit $tile',
    zhHans: '向右滑动提交$tile',
    zhHant: '向右滑動提交$tile',
  );

  /// 서버 응답을 기다리는 동안의 상태: “제출하고 있어요”.
  static String get submittingNow => GameLocale.select(
    ko: '제출하고 있어요',
    en: 'Submitting',
    zhHans: '正在提交',
    zhHant: '正在提交',
  );

  /// 남은 시간 10초 상태: “시간이 얼마 남지 않았어요”.
  static String get timeAlmostUp => GameLocale.select(
    ko: '시간이 얼마 남지 않았어요',
    en: 'Time is almost up',
    zhHans: '时间快到了',
    zhHant: '時間快到了',
  );

  /// 코르크판 종이: 선공이 낸 뒤 “제출 완료”.
  static String get noteSubmitted => GameLocale.select(
    ko: '제출 완료',
    en: 'Submitted',
    zhHans: '已提交',
    zhHant: '已提交',
  );

  /// 코르크판 종이: 시간 초과 “자동으로 제출했어요”.
  static String get noteAutoSubmitted => GameLocale.select(
    ko: '자동으로 제출했어요',
    en: 'Submitted automatically',
    zhHans: '已自动提交',
    zhHant: '已自動提交',
  );

  /// 코르크판 종이: 후공이 기다릴 때 “상대가 먼저 고르고 있어요”.
  static String get noteOtherChoosing => GameLocale.select(
    ko: '상대가 먼저 고르고 있어요',
    en: 'Opponent is choosing first',
    zhHans: '对手正在先选',
    zhHant: '對手正在先選',
  );

  /// 코르크판 종이: 내가 먼저 뽑은 뒤 “상대가 뽑고 있어요”.
  static String get noteOtherDrawing => GameLocale.select(
    ko: '상대가 뽑고 있어요',
    en: 'Opponent is drawing',
    zhHans: '对手正在抽牌',
    zhHant: '對手正在抽牌',
  );

  /// 코르크판 종이: 둘 다 뽑은 뒤 “두 카드를 공개해요”.
  static String get noteRevealing => GameLocale.select(
    ko: '두 카드를 공개해요',
    en: 'Revealing both cards',
    zhHans: '正在公开两张牌',
    zhHant: '正在公開兩張牌',
  );

  /// 손패 정렬 버튼 이름.
  static String get sortNumber =>
      GameLocale.select(ko: '숫자순', en: 'Number', zhHans: '按数字', zhHant: '按數字');
  static String get sortColor =>
      GameLocale.select(ko: '색깔순', en: 'Color', zhHans: '按颜色', zhHant: '按顏色');
  static String get sortMine =>
      GameLocale.select(ko: '내 순서', en: 'Mine', zhHans: '自定义', zhHant: '自訂');
  static String sortSemantics(String now) => GameLocale.select(
    ko: '타일 정렬 바꾸기. 지금 $now',
    en: 'Change tile order. Now $now',
    zhHans: '更改牌的排序。当前$now',
    zhHant: '變更牌的排序。目前$now',
  );

  /// 이미 낸 타일 접근성: “흑 2, 4라운드에 냄”.
  static String playedTile(String tile, int round) => GameLocale.select(
    ko: '$tile, $round라운드에 냄',
    en: '$tile, played in round $round',
    zhHans: '$tile，第 $round 回合已出',
    zhHant: '$tile，第 $round 回合已出',
  );

  /// 종료 화면 사진 이름: “라이벌”.
  static String get rival =>
      GameLocale.select(ko: '라이벌', en: 'Rival', zhHans: '对手', zhHant: '對手');

  /// 종료 화면 종이의 도장 아래 한마디.
  static String get caseWon => GameLocale.select(
    ko: '사건 해결',
    en: 'Case closed',
    zhHans: '成功破案',
    zhHant: '成功破案',
  );
  static String get caseLost => GameLocale.select(
    ko: '한발 늦었다',
    en: 'One step late',
    zhHans: '慢了一步',
    zhHant: '慢了一步',
  );
  static String get caseShared => GameLocale.select(
    ko: '공동 해결',
    en: 'Solved together',
    zhHans: '共同破案',
    zhHant: '共同破案',
  );

  /// 종료 화면 아래 띠: “태블릿에서 선택을 기다리는 중”.
  static String get waitingForTablet => GameLocale.select(
    ko: '태블릿에서 선택을 기다리는 중',
    en: 'Waiting for a choice on the tablet',
    zhHans: '等待在平板上选择',
    zhHant: '等待在平板上選擇',
  );

  /// 태블릿 남은 타일 라벨: “상대 남은 타일”.
  static String get remainingTiles => GameLocale.select(
    ko: '상대 남은 타일',
    en: 'Opponent\'s tiles left',
    zhHans: '对手剩余牌',
    zhHant: '對手剩餘牌',
  );

  /// 라운드 결과 큰 문구·전적 칸 표기. 디자인 문구라 모든 언어에서 같다.
  static String get resultWin => 'WIN';
  static String get resultLose => 'LOSE';
  static String get resultDraw => 'DRAW';

  /// 라운드 결과 딤 위 큰 문구(T07-N-D·T08-N-D `.bt`: 승리·패배·동점).
  /// 전적 칸 아래 작은 표기는 [resultWin]·[resultLose]·[resultDraw](영문 고정)를 쓴다.
  static String get resultBannerWin =>
      GameLocale.select(ko: '승리', en: 'WIN', zhHans: '胜利', zhHant: '勝利');
  static String get resultBannerLose =>
      GameLocale.select(ko: '패배', en: 'LOSE', zhHans: '失败', zhHant: '失敗');
  static String get resultBannerDraw =>
      GameLocale.select(ko: '동점', en: 'DRAW', zhHans: '平局', zhHant: '平局');

  /// 링 타이머 접근성: “남은 시간 n초”.
  static String remainingSeconds(int seconds) => GameLocale.select(
    ko: '남은 시간 $seconds초',
    en: '$seconds seconds left',
    zhHans: '剩余 $seconds 秒',
    zhHant: '剩餘 $seconds 秒',
  );

  // --- 규칙(룰북) -----------------------------------------------------------
  /// 규칙 창 제목. 게임 이름을 쓴다.
  static String get rulebookTitle => ElevenCopy.title;

  /// 규칙 본문(game_kit 룰북 형식: `# 항목` + 본문). 계약 2절 규칙 요약을 옮겼고 2026-11-25 하준이
  /// 이대로 확정했다(뽑는 순서·조기 종료 경계·차례별 시간은 추가하지 않기로 함). 숫자 판정 예시는 넣지 않는다.
  static String get rulebookMarkdown => GameLocale.select(
    ko: '''
# 게임 방법
두 사람이 각자 숫자 타일 11개(0–9, 11)로 11라운드를 겨뤄요. 10은 없어요.
라운드마다 선공이 먼저 타일 하나를 내고, 후공이 이어서 하나를 내요. 낸 타일은 다시 쓸 수 없어요.
제한 시간은 각각 60초예요. 시간이 지나면 남은 타일 중 하나가 무작위로 제출돼요.
점수는 태블릿에 나오지 않아요. 나와 상대 점수는 각자 휴대폰에서 확인해요.

# 카드 구성
흑 타일은 0, 2, 4, 6, 8, 11이고 백 타일은 1, 3, 5, 7, 9예요.
상대가 낸 타일의 색만 공개되고 숫자는 끝까지 공개되지 않아요.

# 승패 판정
두 숫자가 같으면 동점이에요. 둘 다 점수를 얻지 못해요.
두 숫자의 합이 20이면 11을 낸 사람이 이겨요.
합이 10보다 작으면 큰 숫자가 이기고, 10 이상이면 작은 숫자가 이겨요.
이긴 사람은 1점을 얻고 다음 라운드 선공이 돼요. 동점이면 선공이 그대로예요.

# 선공 뽑기
첫 라운드 선공은 태블릿의 뒤집힌 카드 11장(0–9, 11) 중 하나씩 골라 정해요.
더 큰 숫자를 뽑은 사람이 1라운드 선공이에요. 카드 숫자가 모두 달라서 같은 숫자는 나오지 않아요.

# 게임 종료
점수 차가 남은 라운드 수보다 커지면 바로 끝나요.
11라운드가 끝났을 때 점수가 같으면 무승부예요.
다시하기를 누르면 같은 두 사람이 바로 새 게임을 시작해요.
''',
    en: '''
# How to play
Each player has 11 number tiles (0–9 and 11) and plays 11 rounds. There is no 10.
Each round the first player plays one tile, then the second player plays one. Played tiles can't be used again.
Each player has 60 seconds. When time runs out, one remaining tile is submitted at random.
Scores aren't shown on the tablet. Each player checks both scores on their own phone.

# Card set
Black tiles are 0, 2, 4, 6, 8, 11 and white tiles are 1, 3, 5, 7, 9.
Only the color of your opponent's tile is shown. The number stays hidden to the end.

# Who wins a round
Equal numbers are a tie. Nobody scores.
If the two numbers add up to 20, whoever played 11 wins.
If the sum is under 10 the higher number wins; if it is 10 or more the lower number wins.
The winner scores 1 point and goes first next round. After a tie, the first player stays the same.

# First-player draw
For round 1, each player picks one of 11 face-down cards (0–9 and 11) on the tablet.
The higher number goes first in round 1. Every card has a different number, so there is never a tie.

# End of game
The game ends as soon as the score gap is larger than the number of rounds left.
If the score is tied after round 11, the game is a draw.
Tap Play again to start a new game right away with the same two players.
''',
    zhHans: '''
# 玩法
两人各有 11 张数字牌（0–9 和 11），进行 11 个回合。没有 10。
每回合先手先出一张牌，后手接着出一张。出过的牌不能再用。
每人各有 60 秒。时间到时，会从剩余牌中随机提交一张。
平板上不显示分数。双方比分请在各自手机上查看。

# 卡牌构成
黑牌是 0、2、4、6、8、11，白牌是 1、3、5、7、9。
只公开对手出牌的颜色，数字到最后都不公开。

# 胜负判定
两个数字相同为平局，双方都不得分。
两个数字之和为 20 时，出 11 的人获胜。
和小于 10 时大数字获胜；和为 10 以上时小数字获胜。
胜者得 1 分，并在下一回合先手。平局时先手不变。

# 先手抽签
第 1 回合的先手由两人各在平板上从 11 张背面卡牌（0–9 和 11）中选一张决定。
抽到较大数字的人在第 1 回合先手。卡牌数字各不相同，不会抽到相同数字。

# 游戏结束
分差大于剩余回合数时立即结束。
第 11 回合结束后若比分相同，则为平局。
点击「再来一局」，同样的两人会立即开始新游戏。
''',
    zhHant: '''
# 玩法
兩人各有 11 張數字牌（0–9 和 11），進行 11 個回合。沒有 10。
每回合先手先出一張牌，後手接著出一張。出過的牌不能再用。
每人各有 60 秒。時間到時，會從剩餘牌中隨機提交一張。
平板上不顯示分數。雙方比分請在各自手機上查看。

# 卡牌構成
黑牌是 0、2、4、6、8、11，白牌是 1、3、5、7、9。
只公開對手出牌的顏色，數字到最後都不公開。

# 勝負判定
兩個數字相同為平局，雙方都不得分。
兩個數字之和為 20 時，出 11 的人獲勝。
和小於 10 時大數字獲勝；和為 10 以上時小數字獲勝。
勝者得 1 分，並在下一回合先手。平局時先手不變。

# 先手抽籤
第 1 回合的先手由兩人各在平板上從 11 張背面卡牌（0–9 和 11）中選一張決定。
抽到較大數字的人在第 1 回合先手。卡牌數字各不相同，不會抽到相同數字。

# 遊戲結束
分差大於剩餘回合數時立即結束。
第 11 回合結束後若比分相同，則為平局。
點擊「再來一局」，同樣的兩人會立即開始新遊戲。
''',
  );

  /// 색 이름: “흑”, “백”(기존 [ElevenCopy.black]/[ElevenCopy.white]와 같은 값).
  static String get black =>
      GameLocale.select(ko: '흑', en: 'Black', zhHans: '黑', zhHant: '黑');
  static String get white =>
      GameLocale.select(ko: '백', en: 'White', zhHans: '白', zhHant: '白');
}
