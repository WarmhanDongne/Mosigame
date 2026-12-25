// 시안(클로드 디자인 캔버스)의 도전과제·상점·결제 요청 문구를 옮긴 모음입니다.
// 화면 위젯은 문장을 직접 적지 않고 이 파일의 값을 씁니다.
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

/// 도전과제 화면의 문구입니다.
abstract final class LobbyChallengeText {
  static String get title => GameLocale.select(
    ko: '도전과제',
    en: 'Challenges',
    zhHans: '挑战任务',
    zhHant: '挑戰任務',
  );

  static String get close => GameLocale.select(
    ko: '도전과제 닫기',
    en: 'Close challenges',
    zhHans: '关闭挑战任务',
    zhHant: '關閉挑戰任務',
  );

  static String get subtitle => GameLocale.select(
    ko: '기록을 세우면 캐릭터가 풀려요',
    en: 'Set records to unlock characters',
    zhHans: '创造纪录，解锁角色',
    zhHant: '創造紀錄，解鎖角色',
  );

  static String get played =>
      GameLocale.select(ko: '플레이', en: 'Played', zhHans: '已玩', zhHant: '已玩');

  static String get winRate =>
      GameLocale.select(ko: '승률', en: 'Win rate', zhHans: '胜率', zhHant: '勝率');

  static String get bestStreak => GameLocale.select(
    ko: '최고 연승',
    en: 'Best streak',
    zhHans: '最高连胜',
    zhHant: '最高連勝',
  );

  static String get unlocked => GameLocale.select(
    ko: '캐릭터 해금',
    en: 'Characters unlocked',
    zhHans: '已解锁角色',
    zhHant: '已解鎖角色',
  );

  static String get claim =>
      GameLocale.select(ko: '해금하기', en: 'Unlock', zhHans: '解锁', zhHant: '解鎖');

  static String get use => GameLocale.select(
    ko: '프로필로 쓰기',
    en: 'Use as profile',
    zhHans: '用作头像',
    zhHant: '用作頭像',
  );

  static String get using =>
      GameLocale.select(ko: '쓰는 중', en: 'In use', zhHans: '使用中', zhHant: '使用中');

  static String get locked =>
      GameLocale.select(ko: '잠김', en: 'Locked', zhHans: '未解锁', zhHant: '未解鎖');

  static String get ready => GameLocale.select(
    ko: '새 캐릭터를 해금할 수 있어요',
    en: 'A new character is ready to unlock',
    zhHans: '可以解锁新角色了',
    zhHant: '可以解鎖新角色了',
  );

  static String get nextGoal => GameLocale.select(
    ko: '다음 목표',
    en: 'Next up',
    zhHans: '下一个目标',
    zhHant: '下一個目標',
  );

  static String get profileChanged => GameLocale.select(
    ko: '프로필 캐릭터를 바꿨어요',
    en: 'Profile character changed',
    zhHans: '已更换头像角色',
    zhHant: '已更換頭像角色',
  );

  static String playCount(int count) => GameLocale.select(
    ko: '$count판',
    en: '$count',
    zhHans: '$count局',
    zhHant: '$count局',
  );

  static String streakCount(int count) => GameLocale.select(
    ko: '$count연승',
    en: '$count wins',
    zhHans: '$count连胜',
    zhHant: '$count連勝',
  );

  static String opened(String name) => GameLocale.select(
    ko: '$name 해금했어요!',
    en: '$name unlocked!',
    zhHans: '$name 已解锁！',
    zhHant: '$name 已解鎖！',
  );

  /// 서버 연결 전이라 해금을 처리할 수 없을 때입니다.
  static String get claimFailed => GameLocale.select(
    ko: '해금하지 못했어요. 잠시 후 다시 눌러 주세요',
    en: "Couldn't unlock it. Please try again shortly",
    zhHans: '解锁失败，请稍后再试',
    zhHant: '解鎖失敗，請稍後再試',
  );

  static String get claimLater => GameLocale.select(
    ko: '해금은 곧 열려요',
    en: 'Unlocking opens soon',
    zhHans: '解锁功能即将开放',
    zhHant: '解鎖功能即將開放',
  );

  /// 도전과제 이름입니다. 순서는 `LobbyChallenge.values`와 같습니다.
  static List<String> get titles => <String>[
    GameLocale.select(
      ko: '떨리는 첫 1등',
      en: 'First Victory',
      zhHans: '紧张的首胜',
      zhHant: '緊張的首勝',
    ),
    GameLocale.select(
      ko: '보드게임 단골',
      en: 'Regular',
      zhHans: '桌游常客',
      zhHant: '桌遊常客',
    ),
    GameLocale.select(
      ko: '불붙은 3연승',
      en: 'On Fire',
      zhHans: '火热三连胜',
      zhHant: '火熱三連勝',
    ),
    GameLocale.select(
      ko: '모두의 친구',
      en: 'Everyone’s Friend',
      zhHans: '人气之友',
      zhHant: '人氣之友',
    ),
    GameLocale.select(
      ko: '만능 플레이어',
      en: 'All-Rounder',
      zhHans: '全能玩家',
      zhHant: '全能玩家',
    ),
    GameLocale.select(
      ko: '조용한 고수',
      en: 'Quiet Master',
      zhHans: '低调高手',
      zhHant: '低調高手',
    ),
    GameLocale.select(
      ko: '백 판의 여유',
      en: 'Century Club',
      zhHans: '百局从容',
      zhHant: '百局從容',
    ),
    GameLocale.select(
      ko: '전설의 50승',
      en: 'Legend of 50',
      zhHans: '传奇 50 胜',
      zhHant: '傳奇 50 勝',
    ),
  ];

  /// 목표 설명입니다.
  static List<String> get goals => <String>[
    GameLocale.select(
      ko: '처음으로 1등 하기',
      en: 'Win your first game',
      zhHans: '第一次获得第一名',
      zhHant: '第一次獲得第一名',
    ),
    GameLocale.select(
      ko: '10판 플레이하기',
      en: 'Play 10 games',
      zhHans: '玩满 10 局',
      zhHant: '玩滿 10 局',
    ),
    GameLocale.select(
      ko: '3판 연속 1등 하기',
      en: 'Win 3 games in a row',
      zhHans: '连续 3 局获得第一名',
      zhHant: '連續 3 局獲得第一名',
    ),
    GameLocale.select(
      ko: '30명과 함께 플레이하기',
      en: 'Play with 30 people',
      zhHans: '和 30 个人一起玩',
      zhHant: '和 30 個人一起玩',
    ),
    GameLocale.select(
      ko: '게임 6가지에서 1등 하기',
      en: 'Win at 6 different games',
      zhHans: '在 6 款游戏中获得第一名',
      zhHant: '在 6 款遊戲中獲得第一名',
    ),
    GameLocale.select(
      ko: '20판 넘게 하고 승률 60% 찍기',
      en: 'Reach a 60% win rate over 20+ games',
      zhHans: '玩满 20 局且胜率达到 60%',
      zhHant: '玩滿 20 局且勝率達到 60%',
    ),
    GameLocale.select(
      ko: '100판 플레이하기',
      en: 'Play 100 games',
      zhHans: '玩满 100 局',
      zhHant: '玩滿 100 局',
    ),
    GameLocale.select(
      ko: '1등 50번 하기',
      en: 'Win 50 games',
      zhHans: '获得 50 次第一名',
      zhHant: '獲得 50 次第一名',
    ),
  ];

  /// 목표 숫자 뒤에 붙는 단위입니다.
  static List<String> get units => <String>[
    GameLocale.select(ko: '번', en: '', zhHans: '次', zhHant: '次'),
    GameLocale.select(ko: '판', en: '', zhHans: '局', zhHant: '局'),
    GameLocale.select(ko: '연승', en: '', zhHans: '连胜', zhHant: '連勝'),
    GameLocale.select(ko: '명', en: '', zhHans: '人', zhHant: '人'),
    GameLocale.select(ko: '가지', en: '', zhHans: '款', zhHant: '款'),
    GameLocale.select(ko: '%', en: '%', zhHans: '%', zhHant: '%'),
    GameLocale.select(ko: '판', en: '', zhHans: '局', zhHant: '局'),
    GameLocale.select(ko: '승', en: '', zhHans: '胜', zhHant: '勝'),
  ];
}

/// 도전과제마다 화면에 보이는 문구입니다.
extension LobbyChallengeLabels on LobbyChallenge {
  String get title => LobbyChallengeText.titles[index];
  String get goalText => LobbyChallengeText.goals[index];
  String get unit => LobbyChallengeText.units[index];
}

/// 휴대폰 상점의 문구입니다.
abstract final class PhoneStoreText {
  static String get title =>
      GameLocale.select(ko: '상점', en: 'Store', zhHans: '商店', zhHant: '商店');

  static String get tabs => GameLocale.select(
    ko: '상점 종류',
    en: 'Store sections',
    zhHans: '商店分类',
    zhHant: '商店分類',
  );

  static String get characters => GameLocale.select(
    ko: '캐릭터',
    en: 'Characters',
    zhHans: '角色',
    zhHant: '角色',
  );

  static String get games =>
      GameLocale.select(ko: '게임', en: 'Games', zhHans: '游戏', zhHant: '遊戲');

  static String get close => GameLocale.select(
    ko: '상점 닫기',
    en: 'Close store',
    zhHans: '关闭商店',
    zhHant: '關閉商店',
  );

  static String get buy =>
      GameLocale.select(ko: '구매하기', en: 'Buy', zhHans: '购买', zhHant: '購買');

  static String get owned =>
      GameLocale.select(ko: '보유 중', en: 'Owned', zhHans: '已拥有', zhHant: '已擁有');

  static String get use => GameLocale.select(
    ko: '프로필로 쓰기',
    en: 'Use as profile',
    zhHans: '用作头像',
    zhHant: '用作頭像',
  );

  static String get using => GameLocale.select(
    ko: '프로필로 쓰는 중',
    en: 'Your profile now',
    zhHans: '正在使用',
    zhHant: '正在使用',
  );

  static String get profileChanged => GameLocale.select(
    ko: '프로필 캐릭터를 바꿨어요',
    en: 'Profile character changed',
    zhHans: '已更换头像角色',
    zhHant: '已更換頭像角色',
  );

  static String get gameReady => GameLocale.select(
    ko: '태블릿 게임 목록에서 바로 플레이할 수 있어요',
    en: 'Ready to play from the games on the tablet.',
    zhHans: '现在就可以在平板的游戏列表中开始玩。',
    zhHant: '現在就可以在平板的遊戲列表中開始玩。',
  );

  static String get bought => GameLocale.select(
    ko: '구매 완료',
    en: 'Purchase complete',
    zhHans: '购买完成',
    zhHant: '購買完成',
  );

  /// 아직 가격이 정해지지 않은 상품입니다.
  static String get comingSoon => GameLocale.select(
    ko: '준비 중',
    en: 'Coming soon',
    zhHans: '即将推出',
    zhHant: '即將推出',
  );

  /// 결제가 연결되지 않았을 때입니다.
  static String get buyLater => GameLocale.select(
    ko: '구매는 곧 열려요',
    en: 'Purchases open soon',
    zhHans: '购买功能即将开放',
    zhHant: '購買功能即將開放',
  );

  static String get buyFailed => GameLocale.select(
    ko: '구매하지 못했어요. 다시 시도해 주세요',
    en: 'Purchase failed. Please try again',
    zhHans: '购买失败，请重试',
    zhHant: '購買失敗，請重試',
  );

  static String get noGames => GameLocale.select(
    ko: '진열된 게임이 아직 없어요',
    en: 'No games on display yet',
    zhHans: '暂时没有上架的游戏',
    zhHant: '暫時沒有上架的遊戲',
  );

  /// 상점 캐릭터의 소개입니다. 순서는 `storeCharacters`와 같습니다.
  static List<String> get traits => <String>[
    GameLocale.select(
      ko: '밤이 되면 반짝이는 분위기 메이커',
      en: 'Lights up the mood after dark',
      zhHans: '入夜就闪闪发光的气氛担当',
      zhHant: '入夜就閃閃發光的氣氛擔當',
    ),
    GameLocale.select(
      ko: '무슨 일에도 꿈쩍 않는 버티기 왕',
      en: 'Never budges, whatever happens',
      zhHans: '无论发生什么都纹丝不动',
      zhHant: '無論發生什麼都紋絲不動',
    ),
    GameLocale.select(
      ko: '질 듯 말 듯 끝까지 버티는 역전파',
      en: 'Always leaning, never falling',
      zhHans: '看似要倒却总能坚持到底',
      zhHant: '看似要倒卻總能堅持到底',
    ),
    GameLocale.select(
      ko: '표정을 절대 안 들키는 포커페이스',
      en: 'A poker face no one can read',
      zhHans: '谁也看不穿的扑克脸',
      zhHant: '誰也看不穿的撲克臉',
    ),
    GameLocale.select(
      ko: '제한 시간에 유독 강한 스피드파',
      en: 'Fastest when the clock is ticking',
      zhHans: '越赶时间越强的速度派',
      zhHant: '越趕時間越強的速度派',
    ),
    GameLocale.select(
      ko: '1등을 향해 횃불을 치켜든 리더',
      en: 'Holds the torch and leads the way',
      zhHans: '高举火炬冲向第一的领袖',
      zhHant: '高舉火炬衝向第一的領袖',
    ),
    GameLocale.select(
      ko: '바람 따라 작전도 바뀌는 변덕쟁이',
      en: 'Changes plans with the wind',
      zhHans: '随风改变计划的善变派',
      zhHant: '隨風改變計畫的善變派',
    ),
    GameLocale.select(
      ko: '별을 보며 몇 수 앞을 읽는 전략가',
      en: 'Reads the stars, thinks moves ahead',
      zhHans: '看着星星就能预判几步的谋士',
      zhHant: '看著星星就能預判幾步的謀士',
    ),
  ];
}

/// 태블릿 결제할 사람 고르기와 휴대폰 결제 요청의 문구입니다.
abstract final class LobbyPayerText {
  static String get question => GameLocale.select(
    ko: '누가 결제할까요?',
    en: 'Who’s paying?',
    zhHans: '谁来付款？',
    zhHant: '誰來付款？',
  );

  static String get subtitle => GameLocale.select(
    ko: '고른 사람의 휴대폰으로 결제 요청을 보내요',
    en: 'We’ll send a payment request to their phone',
    zhHans: '付款请求会发送到所选玩家的手机',
    zhHant: '付款請求會傳送到所選玩家的手機',
  );

  static String get random => GameLocale.select(
    ko: '랜덤 뽑기',
    en: 'Pick at random',
    zhHans: '随机抽取',
    zhHant: '隨機抽取',
  );

  static String get again => GameLocale.select(
    ko: '다시 뽑기',
    en: 'Pick again',
    zhHans: '重新抽取',
    zhHant: '重新抽取',
  );

  static String get spinning => GameLocale.select(
    ko: '뽑는 중',
    en: 'Picking',
    zhHans: '抽取中',
    zhHant: '抽取中',
  );

  static String get send => GameLocale.select(
    ko: '요청 보내기',
    en: 'Send request',
    zhHans: '发送请求',
    zhHant: '傳送請求',
  );

  static String get offline => GameLocale.select(
    ko: '연결 끊김',
    en: 'Offline',
    zhHans: '已断开连接',
    zhHant: '已斷開連接',
  );

  static String get choose => GameLocale.select(
    ko: '한 사람을 고르거나 랜덤으로 뽑아 주세요',
    en: 'Choose someone or pick at random',
    zhHans: '请选择一人或随机抽取',
    zhHant: '請選擇一人或隨機抽取',
  );

  static String get sentSub => GameLocale.select(
    ko: '휴대폰에서 결제하면 바로 추가돼요',
    en: 'The game is added once they pay',
    zhHans: '在手机上付款后会立即添加',
    zhHant: '在手機上付款後會立即加入',
  );

  static String get stepSent => GameLocale.select(
    ko: '요청 보냄',
    en: 'Request sent',
    zhHans: '已发送请求',
    zhHant: '已傳送請求',
  );

  static String get stepPaying => GameLocale.select(
    ko: '휴대폰에서 결제 중',
    en: 'Paying on phone',
    zhHans: '手机付款中',
    zhHant: '手機付款中',
  );

  static String get stepDone => GameLocale.select(
    ko: '구매 완료',
    en: 'Purchased',
    zhHans: '购买完成',
    zhHant: '購買完成',
  );

  static String get change => GameLocale.select(
    ko: '다른 사람 고르기',
    en: 'Choose someone else',
    zhHans: '选择其他人',
    zhHant: '選擇其他人',
  );

  static String get cancel =>
      GameLocale.select(ko: '취소', en: 'Cancel', zhHans: '取消', zhHant: '取消');

  static String get requestTitle => GameLocale.select(
    ko: '결제 요청이 왔어요',
    en: 'Payment request',
    zhHans: '收到付款请求',
    zhHant: '收到付款請求',
  );

  static String get requestSub => GameLocale.select(
    ko: '함께할 게임으로 골랐어요. 결제하면 모두 함께 즐길 수 있어요',
    en: 'Your group picked this game. Once you pay, everyone can play it',
    zhHans: '大家选了这款游戏。付款后，大家都可以一起玩',
    zhHant: '大家選了這款遊戲。付款後，大家都可以一起玩',
  );

  static String get later => GameLocale.select(
    ko: '다음에 할게요',
    en: 'Not this time',
    zhHans: '下次再说',
    zhHant: '下次再說',
  );

  static String picked(String name) => GameLocale.select(
    ko: '$name 님이 뽑혔어요!',
    en: '$name was picked!',
    zhHans: '抽中了 $name！',
    zhHant: '抽中了 $name！',
  );

  static String sendTo(String name) => GameLocale.select(
    ko: '$name 님에게 요청 보내기',
    en: 'Send request to $name',
    zhHans: '向 $name 发送请求',
    zhHant: '向 $name 傳送請求',
  );

  static String sentTo(String name) => GameLocale.select(
    ko: '$name 님 휴대폰으로 보냈어요',
    en: 'Sent to $name’s phone',
    zhHans: '已发送到 $name 的手机',
    zhHant: '已傳送到 $name 的手機',
  );

  static String declined(String name) => GameLocale.select(
    ko: '$name 님이 다음에 하겠대요',
    en: '$name will pass this time',
    zhHans: '$name 这次先不付',
    zhHant: '$name 這次先不付',
  );

  static String paidBy(String name) => GameLocale.select(
    ko: '$name 님이 결제했어요',
    en: 'Paid by $name',
    zhHans: '由 $name 付款',
    zhHant: '由 $name 付款',
  );

  static String get empty => GameLocale.select(
    ko: '방에 들어온 사람이 있어야 요청할 수 있어요',
    en: 'Someone needs to join the room first',
    zhHans: '需要有人先加入房间',
    zhHant: '需要有人先加入房間',
  );

  /// 결제 요청이 서버에 연결되지 않았을 때입니다.
  static String get requestLater => GameLocale.select(
    ko: '결제 요청은 곧 열려요',
    en: 'Payment requests open soon',
    zhHans: '付款请求功能即将开放',
    zhHant: '付款請求功能即將開放',
  );
}
