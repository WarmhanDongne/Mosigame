import 'package:game_kit/localization/game_locale.dart';

/// 한 화면 안에서 요소가 옮겨 가는 휴대폰 로비의 문구입니다.
abstract final class PhoneHomeText {
  /// 큰 입장 칸과, 그 칸이 카메라로 커졌을 때의 제목입니다.
  static String get join =>
      GameLocale.select(ko: '입장', en: 'Join', zhHans: '加入', zhHant: '加入');

  static String get games =>
      GameLocale.select(ko: '게임', en: 'Games', zhHans: '游戏', zhHant: '遊戲');

  static String get settings =>
      GameLocale.select(ko: '설정', en: 'Settings', zhHans: '设置', zhHant: '設定');

  static String get back => GameLocale.select(
    ko: '처음으로',
    en: 'Back to home',
    zhHans: '返回首页',
    zhHant: '返回首頁',
  );

  static String get character => GameLocale.select(
    ko: '내 캐릭터. 눌러서 바꾸기',
    en: 'My character. Tap to change',
    zhHans: '我的角色，点击更换',
    zhHant: '我的角色，點擊更換',
  );

  static String get scanHere => GameLocale.select(
    ko: '태블릿 QR을 비춰 주세요',
    en: 'Point at the tablet\'s QR',
    zhHans: '请对准平板上的二维码',
    zhHant: '請對準平板上的 QR 碼',
  );

  static String get scanHelp => GameLocale.select(
    ko: '태블릿에서 모시겜을 켜면\nQR이 바로 보여요',
    en: 'Open MosiGame on the tablet\nand the QR shows up',
    zhHans: '在平板上打开 MosiGame\n就会显示二维码',
    zhHant: '在平板上開啟 MosiGame\n就會顯示 QR 碼',
  );

  static String get byCode => GameLocale.select(
    ko: '방 코드로 입장',
    en: 'Join with a room code',
    zhHans: '用房间码加入',
    zhHant: '用房間碼加入',
  );

  static String get roomCode => GameLocale.select(
    ko: '방 코드',
    en: 'Room code',
    zhHans: '房间码',
    zhHant: '房間碼',
  );

  static String get codeAsk => GameLocale.select(
    ko: '태블릿에 뜬\n방 코드를 넣어 주세요',
    en: 'Enter the room code\nshown on the tablet',
    zhHans: '请输入平板上显示的\n房间码',
    zhHant: '請輸入平板上顯示的\n房間碼',
  );

  static String get myName => GameLocale.select(
    ko: '내 이름',
    en: 'My name',
    zhHans: '我的名字',
    zhHant: '我的名字',
  );

  static String get useThis => GameLocale.select(
    ko: '이걸로 할게요',
    en: 'Use this',
    zhHans: '就用这个',
    zhHant: '就用這個',
  );

  static String get pickCharacter => GameLocale.select(
    ko: '캐릭터 고르기',
    en: 'Choose a character',
    zhHans: '选择角色',
    zhHant: '選擇角色',
  );

  static String get claim =>
      GameLocale.select(ko: '받기', en: 'Get', zhHans: '领取', zhHant: '領取');

  static String get claimed =>
      GameLocale.select(ko: '완료', en: 'Done', zhHans: '已完成', zhHant: '已完成');

  static String get ownedGame =>
      GameLocale.select(ko: '보유', en: 'Owned', zhHans: '已拥有', zhHant: '已擁有');

  static String get toList => GameLocale.select(
    ko: '목록으로',
    en: 'Back to list',
    zhHans: '返回列表',
    zhHant: '返回列表',
  );

  static String get ruleStart =>
      GameLocale.select(ko: '시작', en: 'To start', zhHans: '开始', zhHant: '開始');

  static String get ruleTurn => GameLocale.select(
    ko: '내 차례',
    en: 'Your turn',
    zhHans: '轮到你时',
    zhHant: '輪到你時',
  );

  static String get ruleWin => GameLocale.select(
    ko: '이기려면',
    en: 'To win',
    zhHans: '如何获胜',
    zhHant: '如何獲勝',
  );

  static String seeGame(String name) => GameLocale.select(
    ko: '$name 설명 보기',
    en: 'See how to play $name',
    zhHans: '查看《$name》说明',
    zhHant: '查看《$name》說明',
  );

  static String buyFor(String price) => GameLocale.select(
    ko: '$price 구매하기',
    en: 'Buy for $price',
    zhHans: '$price 购买',
    zhHant: '$price 購買',
  );

  /// 기본 캐릭터를 한 줄로 소개합니다(캐릭터 저장 ID별).
  static String? trait(String characterId) => switch (characterId) {
    'cat' => GameLocale.select(
      ko: '먼저 한 칸 나서는 대장',
      en: 'Always takes the first step',
      zhHans: '总是抢先一步的队长',
      zhHant: '總是搶先一步的隊長',
    ),
    'bear' => GameLocale.select(
      ko: '재촉하지 않는 시간 지킴이',
      en: 'Keeps time without rushing you',
      zhHans: '从不催人的守时者',
      zhHant: '從不催人的守時者',
    ),
    'bee' => GameLocale.select(
      ko: '표정에 다 드러나는 허세왕',
      en: 'A bluffer with a tell-all face',
      zhHans: '心思全写在脸上的虚张声势王',
      zhHant: '心思全寫在臉上的虛張聲勢王',
    ),
    'kindbear' => GameLocale.select(
      ko: '가만히 못 있는 올인파',
      en: 'Can\'t sit still, always all in',
      zhHans: '坐不住的梭哈派',
      zhHant: '坐不住的梭哈派',
    ),
    'hedgehog' => GameLocale.select(
      ko: '누구와도 딱 맞는 친구',
      en: 'Fits in with everyone',
      zhHans: '和谁都合拍的朋友',
      zhHant: '和誰都合拍的朋友',
    ),
    'owl' => GameLocale.select(
      ko: '차례가 오면 누구보다 크게',
      en: 'Loudest when the turn comes',
      zhHans: '轮到时比谁都响亮',
      zhHant: '輪到時比誰都響亮',
    ),
    'elephant' => GameLocale.select(
      ko: '모 아니면 도, 한 방 승부사',
      en: 'All or nothing, one big throw',
      zhHans: '不成功便成仁的一击高手',
      zhHant: '不成功便成仁的一擊高手',
    ),
    'shark' => GameLocale.select(
      ko: '어지러워도 멈추지 않는 흥부자',
      en: 'Dizzy but never stops',
      zhHans: '转晕了也停不下来的开心果',
      zhHant: '轉暈了也停不下來的開心果',
    ),
    _ => null,
  };
}

/// 방에 들어온 휴대폰의 문구입니다.
abstract final class PhoneRoomText {
  static String get askGame => GameLocale.select(
    ko: '어떤 게임을\n하게 될까요?',
    en: 'Which game\nwill it be?',
    zhHans: '会玩\n哪款游戏呢？',
    zhHant: '會玩\n哪款遊戲呢？',
  );

  static String get seeGuide => GameLocale.select(
    ko: '게임 설명 보기',
    en: 'How to play',
    zhHans: '查看游戏说明',
    zhHant: '查看遊戲說明',
  );

  static String code(String code) => GameLocale.select(
    ko: '방 코드 $code',
    en: 'Room code $code',
    zhHans: '房间码 $code',
    zhHant: '房間碼 $code',
  );
}
