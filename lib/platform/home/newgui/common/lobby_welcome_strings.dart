// 시안(클로드 디자인 캔버스)의 휴대폰 첫 시작·생일·내 게임·게임 설명 문구를 옮긴 모음입니다.
// 화면 위젯은 문장을 직접 적지 않고 이 파일의 값을 씁니다.
import 'package:game_kit/localization/game_locale.dart';

/// 가입 동의 창의 문구입니다.
abstract final class PhoneConsentText {
  static String get title => GameLocale.select(
    ko: '시작하기 전에 한 번만',
    en: 'Just once before you start',
    zhHans: '开始前只需确认一次',
    zhHant: '開始前只需確認一次',
  );
  static String get subtitle => GameLocale.select(
    ko: '게스트로 시작하고, 계정은 나중에 연결해요',
    en: 'You start as a guest. Link an account later from your profile',
    zhHans: '先以访客身份开始，之后可在个人资料中关联账号',
    zhHant: '先以訪客身分開始，之後可在個人資料中連結帳號',
  );
  static String get required =>
      GameLocale.select(ko: '필수', en: 'Required', zhHans: '必选', zhHant: '必填');
  static String get optional =>
      GameLocale.select(ko: '선택', en: 'Optional', zhHans: '可选', zhHant: '選填');
  static String get agreeAll => GameLocale.select(
    ko: '모두 동의하고 시작',
    en: 'Agree to all and start',
    zhHans: '全部同意并开始',
    zhHant: '全部同意並開始',
  );
  static String get withoutStatistics => GameLocale.select(
    ko: '이용 통계는 빼고 시작',
    en: 'Start without usage statistics',
    zhHans: '不发送统计，直接开始',
    zhHant: '不傳送統計，直接開始',
  );

  /// 나이·이용약관·개인정보·이용 통계 순서의 (제목, 설명)입니다.
  static List<(String, String)> get items => <(String, String)>[
    (
      GameLocale.select(
        ko: '만 14세 이상이에요',
        en: 'I am at least 14',
        zhHans: '我已年满 14 岁',
        zhHant: '我已年滿 14 歲',
      ),
      GameLocale.select(
        ko: '만 14세 미만은 가입할 수 없어요',
        en: 'Children under 14 cannot sign up',
        zhHans: '未满 14 岁不能注册',
        zhHant: '未滿 14 歲不能註冊',
      ),
    ),
    (
      GameLocale.select(
        ko: '이용약관',
        en: 'Terms of Service',
        zhHans: '使用条款',
        zhHant: '使用條款',
      ),
      GameLocale.select(
        ko: '앱 이용 규칙과 금지 행위',
        en: 'App rules and prohibited conduct',
        zhHans: '应用使用规则与禁止行为',
        zhHant: 'App 使用規則與禁止行為',
      ),
    ),
    (
      GameLocale.select(
        ko: '개인정보 수집·이용',
        en: 'Privacy: collection and use',
        zhHans: '收集和使用个人信息',
        zhHant: '蒐集及使用個人資料',
      ),
      GameLocale.select(
        ko: '닉네임, 계정 식별자, 이메일, 프로필 사진, 생일(선택)',
        en: 'Nickname, account ID, birthday (optional), and email or photo when linked',
        zhHans: '昵称、账号标识、生日（可选），关联时的邮箱和头像',
        zhHant: '暱稱、帳號識別碼、生日（選填），連結時的電子郵件和大頭貼',
      ),
    ),
    (
      GameLocale.select(
        ko: '이용 통계 보내기',
        en: 'Send usage statistics',
        zhHans: '发送使用统计',
        zhHant: '傳送使用統計',
      ),
      GameLocale.select(
        ko: '앱 개선에만 쓰고, 언제든 끌 수 있어요',
        en: 'Only used to improve the app. Turn off anytime in My info',
        zhHans: '仅用于改进应用，可随时在我的信息中关闭',
        zhHant: '僅用於改善 App，可隨時在我的資訊中關閉',
      ),
    ),
  ];
}

/// 휴대폰 첫 사용 안내의 문구입니다.
abstract final class PhoneGuideText {
  static String get name => GameLocale.select(
    ko: '첫 사용 안내',
    en: 'First-time guide',
    zhHans: '首次使用说明',
    zhHant: '首次使用說明',
  );

  /// '내 정보'에서 안내를 다시 여는 버튼입니다.
  static String get open => GameLocale.select(
    ko: '이용 설명',
    en: 'How to play',
    zhHans: '使用说明',
    zhHant: '使用說明',
  );
  static String get close => GameLocale.select(
    ko: '안내 닫기',
    en: 'Close guide',
    zhHans: '关闭说明',
    zhHant: '關閉說明',
  );
  static String get next =>
      GameLocale.select(ko: '다음', en: 'Next', zhHans: '下一步', zhHant: '下一步');
  static String get back =>
      GameLocale.select(ko: '이전', en: 'Back', zhHans: '上一步', zhHant: '上一步');
  static String get start => GameLocale.select(
    ko: '시작하기',
    en: 'Get started',
    zhHans: '开始',
    zhHant: '開始',
  );
  static String get done =>
      GameLocale.select(ko: '알겠어요', en: 'Got it', zhHans: '知道了', zhHant: '知道了');
  static String get sharedScreen => GameLocale.select(
    ko: '함께 보는 화면',
    en: 'Shared screen',
    zhHans: '大家一起看',
    zhHant: '大家一起看',
  );
  static String get privateScreen => GameLocale.select(
    ko: '나만 보는 화면',
    en: 'Only for you',
    zhHans: '只有自己看',
    zhHant: '只有自己看',
  );

  /// 단계마다의 (제목, 설명)입니다.
  static List<(String, String)> get steps => <(String, String)>[
    (
      GameLocale.select(
        ko: '태블릿에서\n방을 열어요',
        en: 'Open a room\non the tablet',
        zhHans: '在平板上\n打开房间',
        zhHant: '在平板上\n打開房間',
      ),
      GameLocale.select(
        ko: '태블릿에 모시겜을 켜면 방이 생기고\nQR과 방 코드가 떠요.',
        en: 'Start MosiGame on the tablet and a room\nopens with a QR and room code.',
        zhHans: '在平板上打开 MosiGame 就会创建房间，\n并显示二维码和房间码。',
        zhHant: '在平板上打開 MosiGame 就會建立房間，\n並顯示 QR 碼和房間碼。',
      ),
    ),
    (
      GameLocale.select(
        ko: 'QR 찍고\n들어오기',
        en: 'Scan the QR\nto join',
        zhHans: '扫描二维码\n加入房间',
        zhHant: '掃描 QR 碼\n加入房間',
      ),
      GameLocale.select(
        ko: '휴대폰으로 태블릿의 QR을 비추면\n바로 같은 방에 들어와요.\n방 코드 5자리를 입력해도 됩니다.',
        en: 'Point your phone at the tablet\'s QR\nand you\'re in the same room.\nThe 5-letter room code works too.',
        zhHans: '用手机对准平板上的二维码，\n马上进入同一个房间。\n也可以输入 5 位房间码。',
        zhHant: '用手機對準平板上的 QR 碼，\n馬上進入同一個房間。\n也可以輸入 5 位房間碼。',
      ),
    ),
    (
      GameLocale.select(
        ko: '둘러앉아\n게임 시작',
        en: 'Sit around\nand play',
        zhHans: '围坐一起\n开始游戏',
        zhHant: '圍坐一起\n開始遊戲',
      ),
      GameLocale.select(
        ko: '태블릿은 모두가 함께 보는 게임판,\n휴대폰은 나만 보는 카드예요.',
        en: 'The tablet is the board everyone shares,\nyour phone is the hand only you see.',
        zhHans: '平板是大家一起看的游戏桌，\n手机是只有自己能看的手牌。',
        zhHant: '平板是大家一起看的遊戲桌，\n手機是只有自己能看的手牌。',
      ),
    ),
  ];
}

/// 생일 입력과 생일 선물의 문구입니다.
abstract final class LobbyBirthdayText {
  static String get label =>
      GameLocale.select(ko: '생일', en: 'Birthday', zhHans: '生日', zhHant: '生日');
  static String get optional =>
      GameLocale.select(ko: '선택', en: 'Optional', zhHans: '可选', zhHant: '選填');
  static String get month =>
      GameLocale.select(ko: '월', en: 'Month', zhHans: '月', zhHant: '月');
  static String get day =>
      GameLocale.select(ko: '일', en: 'Day', zhHans: '日', zhHant: '日');
  static String get clear =>
      GameLocale.select(ko: '지우기', en: 'Clear', zhHans: '清除', zhHant: '清除');
  static String get hint => GameLocale.select(
    ko: '생일에 들어오면 게임을 하나 선물해요',
    en: 'Open the app on your birthday to get a free game',
    zhHans: '生日当天进入，会送你一款游戏',
    zhHant: '生日當天進入，會送你一款遊戲',
  );
  static String get open => GameLocale.select(
    ko: '선물 열기',
    en: 'Open the gift',
    zhHans: '打开礼物',
    zhHant: '打開禮物',
  );
  static String greeting(String name) => GameLocale.select(
    ko: '$name 님,\n생일 축하해요!',
    en: 'Happy birthday,\n$name!',
    zhHans: '$name，\n生日快乐！',
    zhHant: '$name，\n生日快樂！',
  );
  static String get ready => GameLocale.select(
    ko: '모시겜이 준비한 게임 선물이에요',
    en: 'Here is a game gift from MosiGame',
    zhHans: '这是 MosiGame 准备的游戏礼物',
    zhHant: '這是 MosiGame 準備的遊戲禮物',
  );
  static String received(String game) => GameLocale.select(
    ko: '\'$game\' 게임을 선물로 받았어요',
    en: 'You got $game as a gift',
    zhHans: '你收到了《$game》',
    zhHant: '你收到了《$game》',
  );
  static String get noGift => GameLocale.select(
    ko: '오늘도 즐겁게 놀아요',
    en: 'Have a great day',
    zhHans: '祝你玩得开心',
    zhHant: '祝你玩得開心',
  );
  static String get take => GameLocale.select(
    ko: '내 게임에 넣기',
    en: 'Add to my games',
    zhHans: '放入我的游戏',
    zhHant: '放入我的遊戲',
  );
  static String get thanks =>
      GameLocale.select(ko: '고마워요', en: 'Thanks', zhHans: '谢谢', zhHant: '謝謝');
  static String get locked => GameLocale.select(
    ko: '생일은 1년에 한 번만 바꿀 수 있어요',
    en: 'You can change your birthday once a year',
    zhHans: '生日每年只能修改一次',
    zhHant: '生日每年只能修改一次',
  );
  static String get failed => GameLocale.select(
    ko: '생일을 저장하지 못했어요. 다시 시도해 주세요',
    en: 'Could not save your birthday. Try again',
    zhHans: '无法保存生日，请重试',
    zhHant: '無法儲存生日，請重試',
  );
  static String get saved => GameLocale.select(
    ko: '생일을 저장했어요',
    en: 'Birthday saved',
    zhHans: '生日已保存',
    zhHant: '生日已儲存',
  );
  static String get save => GameLocale.select(
    ko: '생일 저장',
    en: 'Save birthday',
    zhHans: '保存生日',
    zhHant: '儲存生日',
  );
  static String get guest => GameLocale.select(
    ko: '계정을 연결하면 게임 선물을 받을 수 있어요',
    en: 'Link an account to get your free game',
    zhHans: '关联账号即可领取游戏礼物',
    zhHant: '連結帳號即可領取遊戲禮物',
  );
  static String party(String name) => GameLocale.select(
    ko: '$name 님, 생일 축하해요!',
    en: 'Happy birthday, $name!',
    zhHans: '$name，生日快乐！',
    zhHant: '$name，生日快樂！',
  );
}

/// 처음 닉네임을 정할 때 서버에 확인하는 동안과 그 결과의 문구입니다.
abstract final class PhoneNicknameText {
  static String get checking => GameLocale.select(
    ko: '확인하는 중',
    en: 'Checking',
    zhHans: '正在确认',
    zhHant: '正在確認',
  );
  static String get taken => GameLocale.select(
    ko: '이미 쓰고 있는 닉네임이에요. 다른 이름을 적어 주세요',
    en: 'This nickname is taken. Please try another one',
    zhHans: '该昵称已被使用，请换一个',
    zhHant: '此暱稱已被使用，請換一個',
  );
  static String get unreachable => GameLocale.select(
    ko: '닉네임을 확인하지 못했어요. 인터넷 연결을 보고 다시 눌러 주세요',
    en: 'We could not check the nickname. Check your connection and try again',
    zhHans: '无法确认昵称，请检查网络后重试',
    zhHant: '無法確認暱稱，請檢查網路後重試',
  );
}

/// '내 게임'의 문구입니다.
abstract final class PhoneMyGamesText {
  static String get title => GameLocale.select(
    ko: '내 게임',
    en: 'My games',
    zhHans: '我的游戏',
    zhHant: '我的遊戲',
  );
  static String get close => GameLocale.select(
    ko: '내 게임 닫기',
    en: 'Close my games',
    zhHans: '关闭我的游戏',
    zhHant: '關閉我的遊戲',
  );
  static String count(int count) => GameLocale.select(
    ko: '$count개',
    en: '$count',
    zhHans: '$count款',
    zhHant: '$count款',
  );
  static String get included => GameLocale.select(
    ko: '기본 게임',
    en: 'Included',
    zhHans: '基础游戏',
    zhHant: '基本遊戲',
  );
  static String get purchased => GameLocale.select(
    ko: '구매한 게임',
    en: 'Purchased',
    zhHans: '已购买',
    zhHant: '已購買',
  );
  static String get gift => GameLocale.select(
    ko: '생일 선물',
    en: 'Birthday gift',
    zhHans: '生日礼物',
    zhHant: '生日禮物',
  );
  static String get more => GameLocale.select(
    ko: '더 만나 볼 게임',
    en: 'More games',
    zhHans: '更多游戏',
    zhHant: '更多遊戲',
  );
}

/// 게임 한 판을 한눈에 설명하는 문구입니다.
class LobbyGameGuide {
  const LobbyGameGuide({required this.goal, required this.steps});

  final String goal;

  /// (할 일, 설명) 세 단계입니다.
  final List<(String, String)> steps;

  static String get title => GameLocale.select(
    ko: '게임 설명',
    en: 'Game guide',
    zhHans: '游戏说明',
    zhHant: '遊戲說明',
  );
  static String get live => GameLocale.select(
    ko: '태블릿에서 고른 게임이에요',
    en: 'Picked on the tablet',
    zhHans: '平板上选中的游戏',
    zhHant: '平板上選中的遊戲',
  );
  static String get done =>
      GameLocale.select(ko: '알겠어요', en: 'Got it', zhHans: '知道了', zhHant: '知道了');

  /// [gameId]의 설명입니다. 아직 써 두지 않은 게임은 null입니다.
  static LobbyGameGuide? of(String gameId) => switch (gameId) {
    'final_call' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '팀과 함께 마지막까지 하트를 지키세요!',
        en: 'Protect your hearts to the end with your team!',
        zhHans: '和队友一起守护爱心到最后！',
        zhHant: '和隊友一起守護愛心到最後！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '4장씩 받아요',
            en: 'Get 4 cards each',
            zhHans: '各拿 4 张牌',
            zhHant: '各拿 4 張牌',
          ),
          GameLocale.select(
            ko: '하트 3개로 시작하고, 마주 앉은 사람이 내 팀이에요.',
            en: 'Start with 3 hearts. The player across from you is your teammate.',
            zhHans: '以 3 颗爱心开始，对面的人是你的队友。',
            zhHant: '以 3 顆愛心開始，對面的人是你的隊友。',
          ),
        ),
        (
          GameLocale.select(
            ko: '한 장 가져오기 또는 CALL!',
            en: 'Draw a card or CALL!',
            zhHans: '拿一张牌，或者 CALL！',
            zhHant: '拿一張牌，或者 CALL！',
          ),
          GameLocale.select(
            ko: '카드를 바꿔 점수를 높이고, 자신 있으면 CALL을 외쳐요.',
            en: 'Swap cards to raise your score, then call when you feel sure.',
            zhHans: '换牌提高分数，有信心就喊 CALL。',
            zhHant: '換牌提高分數，有信心就喊 CALL。',
          ),
        ),
        (
          GameLocale.select(
            ko: '점수가 가장 낮으면 하트를 잃어요',
            en: 'Lowest score loses hearts',
            zhHans: '分数最低者失去爱心',
            zhHant: '分數最低者失去愛心',
          ),
          GameLocale.select(
            ko: '팀원 한 명이라도 하트를 다 잃으면 둘 다 탈락이에요.',
            en: 'If either teammate runs out, you are both out.',
            zhHans: '只要一名队员失去全部爱心，两人一起淘汰。',
            zhHant: '只要一名隊員失去全部愛心，兩人一起淘汰。',
          ),
        ),
      ],
    ),
    'liars_poker' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '상대를 속여 마지막까지 살아남으세요!',
        en: 'Fool everyone and be the last one standing!',
        zhHans: '骗过对手，活到最后！',
        zhHant: '騙過對手，活到最後！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '5장씩 받아요',
            en: 'Get 5 cards each',
            zhHans: '各拿 5 张牌',
            zhHant: '各拿 5 張牌',
          ),
          GameLocale.select(
            ko: '진실과 거짓이 섞인 카드예요.',
            en: 'The deck mixes Truth and Lie.',
            zhHans: '牌里混着真话与谎言。',
            zhHant: '牌裡混著真話與謊言。',
          ),
        ),
        (
          GameLocale.select(
            ko: '카드 내기 또는 LIAR!',
            en: 'Play cards or call LIAR!',
            zhHans: '出牌，或者喊 LIAR！',
            zhHant: '出牌，或者喊 LIAR！',
          ),
          GameLocale.select(
            ko: '1~3장을 뒷면으로 내거나, 앞 사람 카드를 의심해요.',
            en: 'Play 1–3 cards face down, or doubt the last play.',
            zhHans: '背面打出 1–3 张，或怀疑上一家的牌。',
            zhHant: '背面打出 1–3 張，或懷疑上一家的牌。',
          ),
        ),
        (
          GameLocale.select(
            ko: '틀린 쪽이 벌칙을 받아요',
            en: 'Whoever is wrong is penalized',
            zhHans: '猜错的一方受罚',
            zhHant: '猜錯的一方受罰',
          ),
          GameLocale.select(
            ko: '끝까지 남은 한 명이 이겨요.',
            en: 'The last one standing wins.',
            zhHans: '最后留下的一人获胜。',
            zhHant: '最後留下的一人獲勝。',
          ),
        ),
      ],
    ),
    'russian_roulette' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '총구를 피해 마지막 1명으로 살아남으세요!',
        en: 'Dodge the gun and be the last one alive!',
        zhHans: '躲开枪口，活到最后！',
        zhHant: '躲開槍口，活到最後！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '총구가 한 명을 겨눠요',
            en: 'The gun picks a target',
            zhHans: '枪口对准一人',
            zhHant: '槍口對準一人',
          ),
          GameLocale.select(
            ko: '첫 대상은 무작위로 정해져요.',
            en: 'The first target is random.',
            zhHans: '首个目标随机决定。',
            zhHant: '首個目標隨機決定。',
          ),
        ),
        (
          GameLocale.select(
            ko: '돌리기, 방패, 안 하기 중 하나',
            en: 'Spin, Shield, or Do nothing',
            zhHans: '转动、护盾、不行动',
            zhHant: '轉動、護盾、不行動',
          ),
          GameLocale.select(
            ko: '30초 안에 휴대폰으로 몰래 골라요.',
            en: 'Choose in secret on your phone within 30 seconds.',
            zhHans: '30 秒内用手机秘密选择。',
            zhHant: '30 秒內用手機秘密選擇。',
          ),
        ),
        (
          GameLocale.select(
            ko: '멈춘 자리가 맞아요',
            en: 'Where it stops is shot',
            zhHans: '停下的人中弹',
            zhHant: '停下的人中彈',
          ),
          GameLocale.select(
            ko: '돌리기를 고른 수만큼 총구가 움직여요. 방패를 들면 살아요.',
            en: 'The gun moves once per Spin. A shield saves you.',
            zhHans: '按选择转动的人数移动，举起护盾就能活。',
            zhHant: '按選擇轉動的人數移動，舉起護盾就能活。',
          ),
        ),
      ],
    ),
    'mafia' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '숨은 마피아를 찾아내세요!',
        en: 'Find the hidden mafia!',
        zhHans: '找出隐藏的黑手党！',
        zhHant: '找出隱藏的黑手黨！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '역할을 몰래 받아요',
            en: 'Get a secret role',
            zhHans: '秘密拿到身份',
            zhHant: '秘密拿到身分',
          ),
          GameLocale.select(
            ko: '내 역할은 휴대폰에서 나만 확인해요.',
            en: 'Only you can see it, on your phone.',
            zhHans: '只有自己能在手机上查看。',
            zhHant: '只有自己能在手機上查看。',
          ),
        ),
        (
          GameLocale.select(
            ko: '밤에는 몰래 움직여요',
            en: 'Act in secret at night',
            zhHans: '夜里悄悄行动',
            zhHant: '夜裡悄悄行動',
          ),
          GameLocale.select(
            ko: '마피아와 특별한 역할이 휴대폰으로 대상을 골라요.',
            en: 'The mafia and special roles pick targets on their phones.',
            zhHans: '黑手党和特殊身份用手机选择目标。',
            zhHant: '黑手黨和特殊身分用手機選擇目標。',
          ),
        ),
        (
          GameLocale.select(
            ko: '낮에는 이야기하고 투표해요',
            en: 'Talk and vote by day',
            zhHans: '白天讨论并投票',
            zhHant: '白天討論並投票',
          ),
          GameLocale.select(
            ko: '마피아를 모두 찾으면 시민이 이겨요.',
            en: 'Citizens win once every mafia is found.',
            zhHans: '找出所有黑手党，市民获胜。',
            zhHant: '找出所有黑手黨，市民獲勝。',
          ),
        ),
      ],
    ),
    'yut' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '윷을 던져 내 말을 먼저 내보내세요!',
        en: 'Throw the sticks and get your pieces home first!',
        zhHans: '掷柶让自己的棋子最先回家！',
        zhHant: '擲柶讓自己的棋子最先回家！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '휴대폰을 흔들어 윷을 던져요',
            en: 'Shake your phone to throw',
            zhHans: '摇动手机掷柶',
            zhHant: '搖動手機擲柶',
          ),
          GameLocale.select(
            ko: '도, 개, 걸, 윷, 모만큼 움직여요.',
            en: 'Move as many steps as the throw shows.',
            zhHans: '按掷出的结果前进。',
            zhHant: '按擲出的結果前進。',
          ),
        ),
        (
          GameLocale.select(
            ko: '움직일 말을 골라요',
            en: 'Pick a piece to move',
            zhHans: '选择要走的棋子',
            zhHant: '選擇要走的棋子',
          ),
          GameLocale.select(
            ko: '도착할 칸이 태블릿에 미리 보여요.',
            en: 'The tablet shows where it will land.',
            zhHans: '平板会提前显示落点。',
            zhHant: '平板會提前顯示落點。',
          ),
        ),
        (
          GameLocale.select(
            ko: '상대 말을 잡으면 한 번 더',
            en: 'Catch a piece, throw again',
            zhHans: '吃掉对方棋子再掷一次',
            zhHant: '吃掉對方棋子再擲一次',
          ),
          GameLocale.select(
            ko: '말을 먼저 모두 내보내면 이겨요.',
            en: 'Get all your pieces home first to win.',
            zhHans: '最先让棋子全部回家的人获胜。',
            zhHant: '最先讓棋子全部回家的人獲勝。',
          ),
        ),
      ],
    ),
    'eleven' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '숫자를 읽어 11라운드를 앞서세요!',
        en: 'Read the numbers and lead after 11 rounds!',
        zhHans: '读懂数字，在 11 回合中领先！',
        zhHant: '讀懂數字，在 11 回合中領先！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '숫자 타일 11개로 겨뤄요',
            en: 'Play with 11 number tiles',
            zhHans: '用 11 张数字牌对决',
            zhHant: '用 11 張數字牌對決',
          ),
          GameLocale.select(
            ko: '타일마다 한 번씩만 쓸 수 있어요.',
            en: 'Each tile can be used only once.',
            zhHans: '每张牌只能用一次。',
            zhHant: '每張牌只能用一次。',
          ),
        ),
        (
          GameLocale.select(
            ko: '한 장씩 몰래 내요',
            en: 'Play one in secret',
            zhHans: '每次秘密出一张',
            zhHant: '每次秘密出一張',
          ),
          GameLocale.select(
            ko: '상대에게는 흑인지 백인지만 보여요.',
            en: 'Your rival sees only black or white.',
            zhHans: '对手只能看到黑或白。',
            zhHant: '對手只能看到黑或白。',
          ),
        ),
        (
          GameLocale.select(
            ko: '합이 10보다 작으면 큰 수가 이겨요',
            en: 'Under 10 in total, the higher wins',
            zhHans: '总和小于 10，大的赢',
            zhHant: '總和小於 10，大的贏',
          ),
          GameLocale.select(
            ko: '10 이상이면 작은 수가 이겨요.',
            en: 'At 10 or more, the lower wins.',
            zhHans: '10 以上则小的赢。',
            zhHant: '10 以上則小的贏。',
          ),
        ),
      ],
    ),
    'strategy_yut' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '팀과 힘을 합쳐 말 2개를 먼저 내보내세요!',
        en: 'Work as a team and bring two pieces home first!',
        zhHans: '与队友合作，先让2枚棋子到家！',
        zhHant: '與隊友合作，先讓2枚棋子到家！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '마주 앉은 둘이 한 팀',
            en: 'Teams sit face to face',
            zhHans: '对坐两人为一队',
            zhHant: '對坐兩人為一隊',
          ),
          GameLocale.select(
            ko: '팀마다 말 4개를 함께 써요.',
            en: 'Each team shares four pieces.',
            zhHans: '每队共用4枚棋子。',
            zhHant: '每隊共用4枚棋子。',
          ),
        ),
        (
          GameLocale.select(
            ko: '네 명이 몰래 앞·뒤를 골라요',
            en: 'All four secretly pick a side',
            zhHans: '四人秘密选择正反面',
            zhHant: '四人秘密選擇正反面',
          ),
          GameLocale.select(
            ko: '뒷면이 나온 수만큼 말이 움직여요.',
            en: 'Pieces move by the number of backs.',
            zhHans: '按反面数量移动。',
            zhHant: '按反面數量移動。',
          ),
        ),
        (
          GameLocale.select(
            ko: '천국은 바로 도착, 지옥은 처음부터',
            en: 'Heaven goes home, Hell starts over',
            zhHans: '天堂直接到家，地狱重新出发',
            zhHant: '天堂直接到家，地獄重新出發',
          ),
          GameLocale.select(
            ko: '상대 말을 잡으면 한 번 더 해요.',
            en: 'Catch a piece to go again.',
            zhHans: '吃掉对方棋子可再来一次。',
            zhHant: '吃掉對方棋子可再來一次。',
          ),
        ),
      ],
    ),
    'heavy_thirteen' => LobbyGameGuide(
      goal: GameLocale.select(
        ko: '돌을 싣고, 벌점을 가장 적게 받으세요!',
        en: 'Load your stones and take the fewest penalties!',
        zhHans: '装上石头，尽量少受罚！',
        zhHant: '裝上石頭，盡量少受罰！',
      ),
      steps: <(String, String)>[
        (
          GameLocale.select(
            ko: '돌 하나와 칩 하나를 골라요',
            en: 'Pick a stone and a chip',
            zhHans: '选一块石头和一枚筹码',
            zhHant: '選一塊石頭和一枚籌碼',
          ),
          GameLocale.select(
            ko: '숫자가 적힌 돌을 어느 짐꾼에 실을지 몰래 정해요.',
            en: 'Secretly choose which porter carries your stone.',
            zhHans: '秘密决定把石头交给哪位搬运工。',
            zhHant: '秘密決定把石頭交給哪位搬運工。',
          ),
        ),
        (
          GameLocale.select(
            ko: '한꺼번에 공개하고 차례로 실어요',
            en: 'Reveal together, then load',
            zhHans: '同时公开并依次装载',
            zhHant: '同時公開並依次裝載',
          ),
          GameLocale.select(
            ko: '짐이 무거워질수록 가라앉기 쉬워요.',
            en: 'The heavier the load, the closer it is to sinking.',
            zhHans: '越重越容易沉下去。',
            zhHant: '越重越容易沉下去。',
          ),
        ),
        (
          GameLocale.select(
            ko: '합이 13이 되면 가라앉아요',
            en: 'At 13 the porter sinks',
            zhHans: '总和到13就会沉没',
            zhHant: '總和到13就會沉沒',
          ),
          GameLocale.select(
            ko: '실려 있던 돌 수만큼 벌점이에요. 14라운드 뒤 가장 적으면 이겨요.',
            en: 'Each stone on board is a penalty. Fewest after 14 rounds wins.',
            zhHans: '船上每块石头算1分罚分，14轮后最少者获胜。',
            zhHant: '船上每塊石頭算1分罰分，14輪後最少者獲勝。',
          ),
        ),
      ],
    ),
    _ => null,
  };
}

/// 목록을 받아 오는 동안의 문구입니다.
abstract final class LobbyLoadingText {
  static String get slow => GameLocale.select(
    ko: '연결이 늦어지고 있어요. 되는 대로 보여 드릴게요',
    en: 'The connection is slow. We will show it as soon as it is ready',
    zhHans: '连接较慢，加载好后会立即显示',
    zhHant: '連線較慢，載入好後會立即顯示',
  );
}
