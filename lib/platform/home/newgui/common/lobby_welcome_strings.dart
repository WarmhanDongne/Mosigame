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

/// 게임 한 판을 한눈에 설명하는 문구입니다.
class LobbyGameGuide {
  const LobbyGameGuide({
    required this.start,
    required this.turn,
    required this.win,
  });

  /// 시작할 때, 내 차례에, 이기려면 무엇을 하는지입니다.
  final String start;
  final String turn;
  final String win;

  /// [gameId]의 설명입니다. 아직 써 두지 않은 게임은 null입니다.
  static LobbyGameGuide? of(String gameId) => switch (gameId) {
    'final_call' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '맞은편 짝꿍과 한 팀이 돼요.',
        en: 'You team up with the player across from you.',
        zhHans: '和对面的人组成一队。',
        zhHant: '和對面的人組成一隊。',
      ),
      turn: GameLocale.select(
        ko: '한 장 가져오기, 또는 자신 있으면 CALL!',
        en: 'Draw a card, or CALL if you feel sure!',
        zhHans: '拿一张牌，有信心就喊 CALL！',
        zhHant: '拿一張牌，有信心就喊 CALL！',
      ),
      win: GameLocale.select(
        ko: '팀과 함께 마지막까지 하트를 지키세요.',
        en: 'Protect your hearts to the end with your team.',
        zhHans: '和队友一起守护爱心到最后。',
        zhHant: '和隊友一起守護愛心到最後。',
      ),
    ),
    'liars_poker' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '진실 ○ 카드와 거짓 ✕ 카드를 섞어 5장씩 받아요.',
        en: 'Truth ○ and Lie ✕ cards are mixed. You get 5 each.',
        zhHans: '混合真话 ○ 和谎言 ✕，每人拿 5 张牌。',
        zhHant: '混合真話 ○ 和謊言 ✕，每人拿 5 張牌。',
      ),
      turn: GameLocale.select(
        ko: '카드를 뒷면으로 내기, 또는 의심되면 LIAR!',
        en: 'Play cards face down, or call LIAR if you doubt it!',
        zhHans: '背面出牌，怀疑时就喊 LIAR！',
        zhHant: '背面出牌，懷疑時就喊 LIAR！',
      ),
      win: GameLocale.select(
        ko: '상대를 속여 마지막까지 살아남으세요.',
        en: 'Fool everyone and be the last one standing.',
        zhHans: '骗过对手，活到最后。',
        zhHant: '騙過對手，活到最後。',
      ),
    ),
    'russian_roulette' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '총을 가운데 두고 둘러앉아요.',
        en: 'Sit around the gun in the middle.',
        zhHans: '围着中间的枪坐下。',
        zhHant: '圍著中間的槍坐下。',
      ),
      turn: GameLocale.select(
        ko: '총 돌리기, 방패, 아무것도 안 하기 중 하나를 몰래 골라요.',
        en: 'Secretly choose Spin, Shield, or Do nothing.',
        zhHans: '秘密选择转动、护盾或不行动。',
        zhHant: '秘密選擇轉動、護盾或不行動。',
      ),
      win: GameLocale.select(
        ko: '총구를 피해 마지막 1명으로 살아남으세요.',
        en: 'Dodge the gun and be the last one alive.',
        zhHans: '躲开枪口，成为最后活下来的人。',
        zhHant: '躲開槍口，成為最後活下來的人。',
      ),
    ),
    'mafia' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '마피아, 경찰, 의사, 시민 중 하나를 몰래 받아요.',
        en: 'Secretly become mafia, police, doctor, or citizen.',
        zhHans: '秘密拿到黑手党、警察、医生或市民身份。',
        zhHant: '秘密拿到黑手黨、警察、醫生或市民身分。',
      ),
      turn: GameLocale.select(
        ko: '밤에는 역할대로 움직이고, 낮에는 이야기한 뒤 투표해요.',
        en: 'Act on your role at night, then talk and vote by day.',
        zhHans: '夜里按身份行动，白天讨论后投票。',
        zhHant: '夜裡按身分行動，白天討論後投票。',
      ),
      win: GameLocale.select(
        ko: '시민은 마피아를 모두 찾고, 마피아는 시민과 수가 같아지면 이겨요.',
        en: 'Citizens win by finding every mafia. Mafia win by matching the citizens in number.',
        zhHans: '市民找出所有黑手党即获胜，黑手党与市民人数相同即获胜。',
        zhHant: '市民找出所有黑手黨即獲勝，黑手黨與市民人數相同即獲勝。',
      ),
    ),
    'yut' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '말을 2개씩 받고 출발점 밖에서 시작해요.',
        en: 'Get 2 pieces each and start off the board.',
        zhHans: '每人拿 2 枚棋子，从起点外出发。',
        zhHant: '每人拿 2 枚棋子，從起點外出發。',
      ),
      turn: GameLocale.select(
        ko: '휴대폰을 흔들거나 꾹 눌러 윷을 던지고, 나온 만큼 말을 옮겨요.',
        en: 'Shake or hold your phone to throw, then move that many steps.',
        zhHans: '摇动或长按手机掷柶，按结果移动棋子。',
        zhHant: '搖動或長按手機擲柶，按結果移動棋子。',
      ),
      win: GameLocale.select(
        ko: '말 2개를 먼저 내보내세요.',
        en: 'Get both of your pieces home first.',
        zhHans: '最先让 2 枚棋子都回家。',
        zhHant: '最先讓 2 枚棋子都回家。',
      ),
    ),
    'eleven' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '숫자 타일 11개를 똑같이 받아요.',
        en: 'Both players get the same 11 number tiles.',
        zhHans: '双方拿到相同的 11 张数字牌。',
        zhHant: '雙方拿到相同的 11 張數字牌。',
      ),
      turn: GameLocale.select(
        ko: '한 장씩 몰래 내요. 상대에게는 흑인지 백인지만 보여요.',
        en: 'Play one in secret. Your rival sees only black or white.',
        zhHans: '每次秘密出一张，对手只能看到黑或白。',
        zhHant: '每次秘密出一張，對手只能看到黑或白。',
      ),
      win: GameLocale.select(
        ko: '합이 10보다 작으면 큰 수가, 10 이상이면 작은 수가 이겨요.',
        en: 'Under 10 in total, the higher wins. At 10 or more, the lower wins.',
        zhHans: '总和小于 10 时大的赢，10 以上时小的赢。',
        zhHant: '總和小於 10 時大的贏，10 以上時小的贏。',
      ),
    ),
    'strategy_yut' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '마주 앉은 둘이 한 팀이 돼요.',
        en: 'Players facing each other are a team.',
        zhHans: '相对而坐的两人为一队。',
        zhHant: '相對而坐的兩人為一隊。',
      ),
      turn: GameLocale.select(
        ko: '네 명 모두 윷의 앞뒤를 몰래 골라요. 뒷면 수만큼 움직여요.',
        en: 'All four secretly pick a side. Move by the number of backs.',
        zhHans: '四人秘密选择柶的正反面，按背面数移动。',
        zhHant: '四人秘密選擇柶的正反面，按背面數移動。',
      ),
      win: GameLocale.select(
        ko: '말 2개를 먼저 내보내세요.',
        en: 'Get both of your pieces home first.',
        zhHans: '最先让 2 枚棋子都回家。',
        zhHant: '最先讓 2 枚棋子都回家。',
      ),
    ),
    'heavy_thirteen' => LobbyGameGuide(
      start: GameLocale.select(
        ko: '0부터 6까지 적힌 돌과 칩을 일곱 개씩 받아요.',
        en: 'Get seven stones and seven chips, numbered 0 to 6.',
        zhHans: '每人拿到 0 到 6 的石头和筹码各七个。',
        zhHant: '每人拿到 0 到 6 的石頭和籌碼各七個。',
      ),
      turn: GameLocale.select(
        ko: '돌과 칩을 몰래 내고, 내 차례에 짐꾼에게 놓거나 패스해요.',
        en: 'Play a stone and a chip in secret, then load a porter or pass.',
        zhHans: '秘密出石头和筹码，轮到时放给挑夫或跳过。',
        zhHant: '秘密出石頭和籌碼，輪到時放給挑夫或跳過。',
      ),
      win: GameLocale.select(
        ko: '합이 13이 되면 벌점! 14라운드 뒤 벌점이 가장 적으면 이겨요.',
        en: 'Hit 13 and you take penalties. Fewest after 14 rounds wins.',
        zhHans: '合计到 13 就扣分！14 回合后扣分最少者获胜。',
        zhHant: '合計到 13 就扣分！14 回合後扣分最少者獲勝。',
      ),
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
