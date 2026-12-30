// 시안(클로드 디자인 캔버스)의 문구를 그대로 옮긴 모음입니다.
// 화면 위젯은 문장을 직접 적지 않고 이 파일의 값을 씁니다.
import 'package:game_kit/localization/game_locale.dart';

/// 태블릿 시안의 문구입니다.
abstract final class TabletLobbyText {
  static String joined(String name) => GameLocale.select(
    ko: '$name 님이 들어왔어요',
    en: '$name joined',
    zhHans: '$name 加入了',
    zhHant: '$name 加入了',
  );
  static String left(String name) => GameLocale.select(
    ko: '$name 님이 나갔어요',
    en: '$name left',
    zhHans: '$name 离开了',
    zhHant: '$name 離開了',
  );

  static String get store =>
      GameLocale.select(ko: "상점", en: "Store", zhHans: "商店", zhHant: "商店");

  static String get lang =>
      GameLocale.select(ko: "언어", en: "Language", zhHans: "语言", zhHant: "語言");

  static String get how => GameLocale.select(
    ko: "이용 설명",
    en: "How to play",
    zhHans: "使用说明",
    zhHant: "使用說明",
  );

  static String get langSub => GameLocale.select(
    ko: "태블릿과 이 방의 안내 문구가 바뀌어요",
    en: "Changes the text on the tablet and in this room",
    zhHans: "平板和本房间的提示文字会随之更改",
    zhHant: "平板和本房間的提示文字會隨之變更",
  );

  static String get picked => GameLocale.select(
    ko: "고른 게임",
    en: "Selected game",
    zhHans: "已选游戏",
    zhHant: "已選遊戲",
  );

  static String get start =>
      GameLocale.select(ko: "시작", en: "Start", zhHans: "开始", zhHant: "開始");

  /// 시작 버튼의 인원 상태 문구입니다(시안 '시작 버튼 · 인원 상태').
  static String get startWaiting => GameLocale.select(
    ko: '참가자를 기다려요',
    en: 'Waiting for players',
    zhHans: '正在等待玩家',
    zhHant: '正在等待玩家',
  );

  static String get startWaitingSub => GameLocale.select(
    ko: '휴대폰으로 QR을 찍어 들어와요',
    en: 'Scan the QR with your phone',
    zhHans: '用手机扫描二维码加入',
    zhHant: '用手機掃描 QR 碼加入',
  );

  static String get startStarting => GameLocale.select(
    ko: '시작하는 중',
    en: 'Starting',
    zhHans: '正在开始',
    zhHant: '正在開始',
  );

  static String startNeed(int count) => GameLocale.select(
    ko: '$count명 더 필요해요',
    en: '$count more needed',
    zhHans: '还需要$count人',
    zhHant: '還需要$count人',
  );

  static String startOver(int count) => GameLocale.select(
    ko: '$count명이 빠져야 해요',
    en: '$count too many',
    zhHans: '需要退出$count人',
    zhHant: '需要退出$count人',
  );

  static String startOverSub(int max) => GameLocale.select(
    ko: '이 게임은 최대 $max명',
    en: 'Up to $max players',
    zhHans: '本游戏最多$max人',
    zhHant: '本遊戲最多$max人',
  );

  static String get startHintWaiting => GameLocale.select(
    ko: '휴대폰으로 태블릿의 QR을 찍어 들어와요',
    en: "Scan the tablet's QR with your phone to join",
    zhHans: '用手机扫描平板上的二维码加入',
    zhHant: '用手機掃描平板上的 QR 碼加入',
  );

  static String startHintNeed(int count) => GameLocale.select(
    ko: '$count명이 더 들어와야 시작할 수 있어요',
    en: count == 1
        ? '1 more player needed to start'
        : '$count more players needed to start',
    zhHans: '还需要$count人加入才能开始',
    zhHant: '還需要$count人加入才能開始',
  );

  static String startHintOver(int max, int count) => GameLocale.select(
    ko: '이 게임은 최대 $max명이에요. $count명이 빠져야 시작할 수 있어요',
    en: 'This game is for up to $max. $count must leave to start',
    zhHans: '本游戏最多$max人，需要退出$count人才能开始',
    zhHant: '本遊戲最多$max人，需要退出$count人才能開始',
  );

  static String get seeInfo => GameLocale.select(
    ko: "설명 보기",
    en: "Details",
    zhHans: "查看说明",
    zhHant: "查看說明",
  );

  static String get howSub => GameLocale.select(
    ko: "태블릿 한 대와 각자의 휴대폰이면 준비 끝",
    en: "One tablet plus everyone's phone is all you need",
    zhHans: "一台平板加上每人一部手机，就准备好了",
    zhHant: "一台平板加上每人一支手機，就準備好了",
  );

  static String get storeTitle => GameLocale.select(
    ko: "게임 스토어",
    en: "Game Store",
    zhHans: "游戏商店",
    zhHant: "遊戲商店",
  );

  static String get onSale => GameLocale.select(
    ko: "판매 중인 게임",
    en: "Games for sale",
    zhHans: "在售游戏",
    zhHant: "販售中的遊戲",
  );

  static String get buy =>
      GameLocale.select(ko: "구매하기", en: "Buy", zhHans: "购买", zhHant: "購買");

  static String get back =>
      GameLocale.select(ko: "돌아가기", en: "Back", zhHans: "返回", zhHant: "返回");

  static String get fullGuide => GameLocale.select(
    ko: "게임 설명 전체 보기",
    en: "Full game guide",
    zhHans: "查看完整玩法",
    zhHant: "查看完整玩法",
  );

  static String get guideNeedsPlayers => GameLocale.select(
    ko: "휴대폰이 한 대 이상 들어오면 함께 볼 수 있어요",
    en: "Join with at least one phone to view the guide together",
    zhHans: "至少有一部手机加入后即可一起查看",
    zhHant: "至少有一支手機加入後即可一起查看",
  );

  static String get guideFailed => GameLocale.select(
    ko: "게임 설명을 열지 못했어요. 잠시 후 다시 시도해 주세요",
    en: "Could not open the guide. Please try again shortly",
    zhHans: "无法打开玩法说明，请稍后重试",
    zhHant: "無法開啟玩法說明，請稍後重試",
  );

  static String get done =>
      GameLocale.select(ko: "완료", en: "Done", zhHans: "完成", zhHant: "完成");

  static String get waitRoom => GameLocale.select(
    ko: "대기실",
    en: "Waiting room",
    zhHans: "等候室",
    zhHant: "等候室",
  );

  static String get musicOn => GameLocale.select(
    ko: '배경음악 켜기',
    en: 'Turn music on',
    zhHans: '打开背景音乐',
    zhHant: '開啟背景音樂',
  );
  static String get musicOff => GameLocale.select(
    ko: '배경음악 끄기',
    en: 'Turn music off',
    zhHans: '关闭背景音乐',
    zhHant: '關閉背景音樂',
  );
  static String get seatHint => GameLocale.select(
    ko: "실제로 앉은 자리에 맞게 캐릭터를 옮겨 주세요.",
    en: "Move the characters to match where everyone is sitting.",
    zhHans: "请按照实际座位移动角色。",
    zhHant: "請依照實際座位移動角色。",
  );

  static String get sides => GameLocale.select(
    ko: "변으로 놓기",
    en: "Place on sides",
    zhHans: "沿边摆放",
    zhHant: "沿邊擺放",
  );

  static String get modeSide =>
      GameLocale.select(ko: "면으로", en: "Sides", zhHans: "沿边", zhHant: "沿邊");

  static String get modeCorner =>
      GameLocale.select(ko: "모서리로", en: "Corners", zhHans: "四角", zhHant: "四角");

  static String get aSeatMode => GameLocale.select(
    ko: "자리 놓는 방식",
    en: "Seat layout",
    zhHans: "座位摆放方式",
    zhHant: "座位擺放方式",
  );

  static String get seat1 => GameLocale.select(
    ko: "1번 자리",
    en: "Seat 1",
    zhHans: "1号座位",
    zhHant: "1號座位",
  );

  static String get seat2 => GameLocale.select(
    ko: "2번 자리",
    en: "Seat 2",
    zhHans: "2号座位",
    zhHant: "2號座位",
  );

  static String get seat3 => GameLocale.select(
    ko: "3번 자리",
    en: "Seat 3",
    zhHans: "3号座位",
    zhHant: "3號座位",
  );

  static String get setDone => GameLocale.select(
    ko: "설정 완료",
    en: "Done",
    zhHans: "设置完成",
    zhHant: "設定完成",
  );

  static String get joinTitle => GameLocale.select(
    ko: "휴대폰으로 QR을 찍어 들어오세요",
    en: "Scan the QR code with your phone to join",
    zhHans: "用手机扫描二维码加入",
    zhHant: "用手機掃描 QR 碼加入",
  );

  static String get roomCode => GameLocale.select(
    ko: "방 코드",
    en: "Room code",
    zhHans: "房间码",
    zhHant: "房間碼",
  );

  static String get pickGame => GameLocale.select(
    ko: "게임 고르기 →",
    en: "Choose a game →",
    zhHans: "选择游戏 →",
    zhHant: "選擇遊戲 →",
  );

  static String get cancel =>
      GameLocale.select(ko: "취소", en: "Cancel", zhHans: "取消", zhHant: "取消");

  static String get kick =>
      GameLocale.select(ko: "내보내기", en: "Remove", zhHans: "移出", zhHant: "移出");

  static String get logoAlt => GameLocale.select(
    ko: "모시겜",
    en: "MosiGame",
    zhHans: "MosiGame",
    zhHant: "MosiGame",
  );

  static String get aMenu => GameLocale.select(
    ko: "로비 메뉴",
    en: "Lobby menu",
    zhHans: "大厅菜单",
    zhHant: "大廳選單",
  );

  static String get aAdd => GameLocale.select(
    ko: "플레이어 추가, 방 코드 K7M2Q",
    en: "Add players, room code K7M2Q",
    zhHans: "添加玩家，房间码 K7M2Q",
    zhHant: "新增玩家，房間碼 K7M2Q",
  );

  static String get aSphere => GameLocale.select(
    ko: "게임 구체 갤러리, 끌어서 돌리기",
    en: "Game sphere gallery, drag to rotate",
    zhHans: "游戏球形画廊，拖动旋转",
    zhHant: "遊戲球形畫廊，拖曳旋轉",
  );

  static String get aMusic => GameLocale.select(
    ko: "배경 음악 멈추기",
    en: "Pause background music",
    zhHans: "暂停背景音乐",
    zhHant: "暫停背景音樂",
  );

  static String get aPrevG => GameLocale.select(
    ko: "이전 게임",
    en: "Previous game",
    zhHans: "上一个游戏",
    zhHant: "上一個遊戲",
  );

  static String get aNextG => GameLocale.select(
    ko: "다음 게임",
    en: "Next game",
    zhHans: "下一个游戏",
    zhHant: "下一個遊戲",
  );

  static String get aQR => GameLocale.select(
    ko: "입장 QR 코드",
    en: "Join QR code",
    zhHans: "加入二维码",
    zhHant: "加入 QR 碼",
  );

  static String get aCode => GameLocale.select(
    ko: "방 코드 K7M2Q",
    en: "Room code K7M2Q",
    zhHans: "房间码 K7M2Q",
    zhHant: "房間碼 K7M2Q",
  );

  static String get payTitle =>
      GameLocale.select(ko: "결제하기", en: "Checkout", zhHans: "结账", zhHant: "結帳");

  static String get payTotal => GameLocale.select(
    ko: "총 결제 금액",
    en: "Total",
    zhHans: "应付总额",
    zhHant: "應付總額",
  );

  static String get payOwn => GameLocale.select(
    ko: "구매하면 이 태블릿 그룹의 모든 사람이 함께 즐길 수 있어요",
    en: "Once bought, everyone in this tablet group can play it.",
    zhHans: "购买后，这台平板群组里的所有人都可以一起玩。",
    zhHant: "購買後，這台平板群組裡的所有人都可以一起玩。",
  );

  static String get payDone => GameLocale.select(
    ko: "구매 완료",
    en: "Purchase complete",
    zhHans: "购买完成",
    zhHant: "購買完成",
  );

  static String get payDoneSub => GameLocale.select(
    ko: "보유 게임에 추가됐어요. 지금 바로 플레이할 수 있어요.",
    en: "Added to your games. You can play it right now.",
    zhHans: "已加入你的游戏，现在就可以玩。",
    zhHant: "已加入你的遊戲，現在就可以玩。",
  );

  static String get payOk =>
      GameLocale.select(ko: "확인", en: "OK", zhHans: "确定", zhHant: "確定");

  static String get payPlay => GameLocale.select(
    ko: "바로 플레이",
    en: "Play now",
    zhHans: "马上玩",
    zhHant: "馬上玩",
  );

  /// 간편결제 수단 이름입니다.
  /// 사람 수 표기입니다(예: 2–6명).
  static String players(String range) => GameLocale.select(
    ko: '$range명',
    en: '$range players',
    zhHans: '$range人',
    zhHant: '$range人',
  );

  /// 걸리는 시간 표기입니다.
  static String minutes(int value) => GameLocale.select(
    ko: '$value분',
    en: '$value min',
    zhHans: '$value分钟',
    zhHant: '$value分鐘',
  );

  /// 구체에서 표지를 고르는 버튼의 읽어 주는 이름입니다.
  static String pickLabel(String name) => GameLocale.select(
    ko: '$name 고르기',
    en: 'Choose $name',
    zhHans: '选择$name',
    zhHant: '選擇$name',
  );

  /// 설명 화면의 몇 번째 쪽인지입니다.
  /// 설명 보기 버튼의 읽어 주는 이름입니다.
  static String infoLabel(String name) => GameLocale.select(
    ko: '$name 설명 보기',
    en: '$name details',
    zhHans: '查看$name说明',
    zhHant: '查看$name說明',
  );

  /// 내보내기 버튼의 읽어 주는 이름입니다.
  static String kickLabel(String name) => GameLocale.select(
    ko: '$name 내보내기',
    en: 'Remove $name',
    zhHans: '移出$name',
    zhHant: '移出$name',
  );

  static String kickQuestion(String name) => GameLocale.select(
    ko: '$name 님을 내보낼까요?',
    en: 'Remove $name?',
    zhHans: '要把$name移出房间吗？',
    zhHant: '要把$name移出房間嗎？',
  );

  static String kickDescription(String name) => GameLocale.select(
    ko: "내보내면 $name 님 휴대폰에 '게임에서 나왔어요' 화면이 떠요",
    en: "$name's phone will show \"You've left the game\"",
    zhHans: '移出后，$name 的手机会显示"已离开游戏"',
    zhHant: '移出後，$name 的手機會顯示「已離開遊戲」',
  );

  /// 연결이 끊긴 사람에게 붙는 말입니다.
  static String get offline => GameLocale.select(
    ko: '연결 끊김',
    en: 'Offline',
    zhHans: '已断开连接',
    zhHant: '已斷線',
  );

  /// 자리 번호입니다.
  static String seatNumber(int index) => GameLocale.select(
    ko: '$index번 자리',
    en: 'Seat $index',
    zhHans: '$index号座位',
    zhHant: '$index號座位',
  );
}

/// 휴대폰 시안의 문구입니다.
abstract final class PhoneLobbyText {
  static String get close =>
      GameLocale.select(ko: "닫기", en: "Close", zhHans: "关闭", zhHant: "關閉");

  static String get logoAlt => GameLocale.select(
    ko: "모시겜",
    en: "MosiGame",
    zhHans: "MosiGame",
    zhHant: "MosiGame",
  );

  static String get lang =>
      GameLocale.select(ko: "언어", en: "Language", zhHans: "语言", zhHant: "語言");

  static String get langSub => GameLocale.select(
    ko: "휴대폰 화면의 안내 문구가 바뀌어요",
    en: "Changes the text on your phone",
    zhHans: "手机上的提示文字会随之更改",
    zhHant: "手機上的提示文字會隨之變更",
  );

  static String get leave =>
      GameLocale.select(ko: "나가기", en: "Leave", zhHans: "离开", zhHant: "離開");

  static String get me => GameLocale.select(
    ko: "내 프로필",
    en: "My profile",
    zhHans: "我的资料",
    zhHant: "我的資料",
  );

  static String get homeA => GameLocale.select(
    ko: "태블릿의 ",
    en: "Point at the tablet's ",
    zhHans: "对准平板上的",
    zhHant: "對準平板上的",
  );

  static String get homeB => GameLocale.select(
    ko: "을\n비추면 바로 입장",
    en: "\nto join instantly",
    zhHans: "\n马上加入",
    zhHant: "\n馬上加入",
  );

  static String get aScan => GameLocale.select(
    ko: "QR 비추기",
    en: "Scan QR",
    zhHans: "扫描二维码",
    zhHant: "掃描 QR 碼",
  );

  static String get homeHint => GameLocale.select(
    ko: "태블릿 화면의 QR을 네모 안에 맞춰 주세요",
    en: "Fit the QR on the tablet inside the frame",
    zhHans: "请把平板上的二维码对准方框",
    zhHant: "請把平板上的 QR 碼對準方框",
  );

  static String get scanFinding => GameLocale.select(
    ko: "방을 찾고 있어요",
    en: "Finding the room",
    zhHans: "正在查找房间",
    zhHant: "正在尋找房間",
  );

  static String get scanAgain => GameLocale.select(
    ko: "다시 입장하기",
    en: "Join again",
    zhHans: "重新加入",
    zhHant: "重新加入",
  );

  static String get cameraOff => GameLocale.select(
    ko: "카메라를 켤 수 없어요",
    en: "The camera is off",
    zhHans: "无法打开相机",
    zhHant: "無法開啟相機",
  );

  static String get cameraOffSub => GameLocale.select(
    ko: "아래에서 방 코드로도 들어갈 수 있어요",
    en: "You can also join with the room code below",
    zhHans: "也可以在下方用房间码加入",
    zhHant: "也可以在下方用房間碼加入",
  );

  static String get cameraAllow => GameLocale.select(
    ko: "카메라 허용",
    en: "Allow camera",
    zhHans: "允许相机",
    zhHant: "允許相機",
  );

  static String get cameraRetry => GameLocale.select(
    ko: "다시 켜기",
    en: "Try again",
    zhHans: "重试",
    zhHant: "重試",
  );

  static String get cameraAskTitle => GameLocale.select(
    ko: "카메라 권한이 필요해요",
    en: "Camera access needed",
    zhHans: "需要相机权限",
    zhHant: "需要相機權限",
  );

  static String get cameraAskSub => GameLocale.select(
    ko: "설정에서 카메라 접근을 허용하면 QR로 입장할 수 있어요. 방 코드로도 들어올 수 있어요.",
    en: "Allow camera access in Settings to join with the QR. You can also join with the room code.",
    zhHans: "在设置中允许使用相机后即可扫码加入。也可以用房间码加入。",
    zhHant: "在設定中允許使用相機後即可掃碼加入。也可以用房間碼加入。",
  );

  static String get openSettings => GameLocale.select(
    ko: "설정 열기",
    en: "Open Settings",
    zhHans: "打开设置",
    zhHant: "開啟設定",
  );

  static String get cameraSettingsHint => GameLocale.select(
    ko: "기기 설정에서 카메라 권한을 켜 주세요.",
    en: "Turn on camera access in your device settings.",
    zhHans: "请在设备设置中开启相机权限。",
    zhHant: "請在裝置設定中開啟相機權限。",
  );

  static String get orCode => GameLocale.select(
    ko: "또는 방 코드 입력",
    en: "Or enter a room code",
    zhHans: "或输入房间码",
    zhHant: "或輸入房間碼",
  );

  static String get byQR => GameLocale.select(
    ko: "QR로 찍기",
    en: "Scan QR",
    zhHans: "扫码加入",
    zhHant: "掃碼加入",
  );

  static String get codeTitle => GameLocale.select(
    ko: "방 코드 입력",
    en: "Enter room code",
    zhHans: "输入房间码",
    zhHant: "輸入房間碼",
  );

  static String get codeSub => GameLocale.select(
    ko: "태블릿 화면에 보이는 다섯 자리를 넣어 주세요",
    en: "Type the five characters shown on the tablet",
    zhHans: "请输入平板上显示的五位码",
    zhHant: "請輸入平板上顯示的五位碼",
  );

  static String get aCodeBoxes => GameLocale.select(
    ko: "방 코드 칸",
    en: "Room code boxes",
    zhHans: "房间码输入框",
    zhHant: "房間碼輸入框",
  );

  static String get codeMore => GameLocale.select(
    ko: "2글자 더 입력해 주세요",
    en: "2 more characters",
    zhHans: "还差 2 位",
    zhHant: "還差 2 位",
  );

  static String get codeOk => GameLocale.select(
    ko: "방을 찾았어요",
    en: "Room found",
    zhHans: "已找到房间",
    zhHant: "已找到房間",
  );

  static String get enter =>
      GameLocale.select(ko: "입장하기", en: "Join", zhHans: "加入", zhHant: "加入");

  /// 입장하기 버튼에 쓰는 남은 글자 수입니다.
  static String enterMore(int count) => GameLocale.select(
    ko: "$count글자 더 입력해요",
    en: "$count more to go",
    zhHans: "还差$count个字符",
    zhHant: "還差$count個字元",
  );

  /// 다섯 자리를 다 넣었을 때 칸 아래 안내입니다.
  static String get enterHint => GameLocale.select(
    ko: "입장하기를 누르면 방을 찾아요",
    en: "Tap Join to find the room",
    zhHans: "点击加入即可查找房间",
    zhHant: "點擊加入即可尋找房間",
  );

  /// 방을 찾는 중입니다.
  static String get enterFinding => GameLocale.select(
    ko: "방을 찾는 중이에요",
    en: "Looking for the room",
    zhHans: "正在查找房间",
    zhHant: "正在尋找房間",
  );

  /// 입장하는 동안의 버튼 글자입니다.
  static String get entering => GameLocale.select(
    ko: "입장하는 중",
    en: "Joining",
    zhHans: "正在加入",
    zhHant: "正在加入",
  );

  /// 입장한 뒤의 버튼 글자입니다.
  static String get entered => GameLocale.select(
    ko: "입장했어요",
    en: "Joined",
    zhHans: "已加入",
    zhHant: "已加入",
  );

  /// 코드가 틀렸을 때의 버튼 글자입니다.
  static String get enterRetry => GameLocale.select(
    ko: "코드를 다시 확인해 주세요",
    en: "Check the code again",
    zhHans: "请再次确认代码",
    zhHant: "請再次確認代碼",
  );

  /// 코드가 아닌 이유로 못 들어갔을 때의 버튼 글자입니다.
  static String get enterFailed => GameLocale.select(
    ko: "입장하지 못했어요",
    en: "Couldn't join",
    zhHans: "未能加入",
    zhHant: "未能加入",
  );

  /// 이전 방을 확인하는 동안의 버튼 글자입니다.
  static String get enterPreparing => GameLocale.select(
    ko: "잠시만 기다려 주세요",
    en: "One moment",
    zhHans: "请稍候",
    zhHant: "請稍候",
  );

  /// 이전 방을 확인하는 동안 칸 아래 안내입니다.
  static String get enterRestoring => GameLocale.select(
    ko: "참여하던 방이 있는지 확인하고 있어요",
    en: "Checking for a room you were in",
    zhHans: "正在确认你之前的房间",
    zhHant: "正在確認你之前的房間",
  );

  static String get aWaitCard => GameLocale.select(
    ko: "태블릿에서 게임을 고르고 있어요. 눌러서 다음 화면 보기",
    en: "The tablet is choosing a game. Tap for the next screen",
    zhHans: "平板正在选择游戏。点击查看下一画面",
    zhHant: "平板正在選擇遊戲。點擊查看下一畫面",
  );

  static String get waitTitle => GameLocale.select(
    ko: "태블릿에서 게임을 고르고 있어요",
    en: "The tablet is choosing a game",
    zhHans: "平板正在选择游戏",
    zhHant: "平板正在選擇遊戲",
  );

  static String get waitSub => GameLocale.select(
    ko: "고르면 이 화면에 바로 떠요",
    en: "It will show here as soon as it's picked",
    zhHans: "选好后会马上显示在这里",
    zhHant: "選好後會馬上顯示在這裡",
  );

  static String get joined => GameLocale.select(
    ko: "3명 참여 중",
    en: "3 players here",
    zhHans: "已有 3 人",
    zhHant: "已有 3 人",
  );

  static String get owned => GameLocale.select(
    ko: "그룹이 가진 게임",
    en: "Group's games",
    zhHans: "群组拥有的游戏",
    zhHant: "群組擁有的遊戲",
  );

  static String get groupPicked => GameLocale.select(
    ko: "그룹이 고른 게임",
    en: "The group picked",
    zhHans: "大家选的游戏",
    zhHant: "大家選的遊戲",
  );

  static String get aSelCard => GameLocale.select(
    ko: "고른 게임. 눌러서 다음 화면 보기",
    en: "Picked game. Tap for the next screen",
    zhHans: "已选游戏。点击查看下一画面",
    zhHant: "已選遊戲。點擊查看下一畫面",
  );

  static String get selHint => GameLocale.select(
    ko: "태블릿에서 시작을 누르면 자리 배치로 넘어가요",
    en: "When Start is pressed on the tablet, seating begins",
    zhHans: "在平板上按下开始后，就会进入座位安排",
    zhHant: "在平板上按下開始後，就會進入座位安排",
  );

  static String get soon => GameLocale.select(
    ko: "곧 게임이 시작해요",
    en: "The game starts soon",
    zhHans: "游戏马上开始",
    zhHant: "遊戲馬上開始",
  );

  static String get seatTitle => GameLocale.select(
    ko: "태블릿에서\n자리를 맞추고 있어요",
    en: "The tablet is\nsetting up seats",
    zhHans: "平板正在\n安排座位",
    zhHant: "平板正在\n安排座位",
  );

  static String get seatSub => GameLocale.select(
    ko: "휴대폰을 들고 태블릿 앞에서 기다려 주세요",
    en: "Hold your phone and wait by the tablet",
    zhHans: "请拿着手机在平板前等待",
    zhHant: "請拿著手機在平板前等待",
  );

  static String get seatTip => GameLocale.select(
    ko: "내 캐릭터가 내가 앉은 쪽에 오면 돼요",
    en: "Your name card should end up on your side",
    zhHans: "让你的名牌出现在你坐的那一侧",
    zhHant: "讓你的名牌出現在你坐的那一側",
  );

  static String get startTitle => GameLocale.select(
    ko: "자리를 다 맞췄어요\n이제 게임을 시작해요",
    en: "Seats are set\nLet's start the game",
    zhHans: "座位安排好了\n游戏马上开始",
    zhHant: "座位安排好了\n遊戲馬上開始",
  );

  static String get opening => GameLocale.select(
    ko: "게임 화면을 여는 중이에요",
    en: "Opening the game",
    zhHans: "正在打开游戏",
    zhHant: "正在開啟遊戲",
  );

  static String get findMe => GameLocale.select(
    ko: "내 자리 보기",
    en: "Find my seat",
    zhHans: "查看我的座位",
    zhHant: "查看我的座位",
  );

  static String get found => GameLocale.select(
    ko: "여기가 내 자리예요",
    en: "This is your seat",
    zhHans: "这是你的座位",
    zhHant: "這是你的座位",
  );

  static String get profTitle => GameLocale.select(
    ko: "프로필 설정",
    en: "Set up profile",
    zhHans: "设置资料",
    zhHant: "設定資料",
  );

  static String get profSub => GameLocale.select(
    ko: "방에 들어가기 전에 쓸 이름과 이미지를 정해 주세요. 언제든 다시 바꿀 수 있어요.",
    en: "Choose the name and picture you'll use before joining a room. You can change them anytime.",
    zhHans: "加入房间前，先设置要使用的名字和头像。之后随时可以更改。",
    zhHant: "加入房間前，先設定要使用的名字和頭像。之後隨時可以變更。",
  );

  static String get editProf => GameLocale.select(
    ko: "프로필 바꾸기",
    en: "Change profile",
    zhHans: "更改资料",
    zhHant: "更改資料",
  );

  static String get nickLabel => GameLocale.select(
    ko: "닉네임 · 최대 10자",
    en: "Nickname · up to 10 characters",
    zhHans: "昵称 · 最多 10 个字",
    zhHant: "暱稱 · 最多 10 個字",
  );

  static String get random =>
      GameLocale.select(ko: "랜덤", en: "Random", zhHans: "随机", zhHant: "隨機");

  static String get done =>
      GameLocale.select(ko: "완료", en: "Done", zhHans: "完成", zhHant: "完成");

  static String get leaveQ => GameLocale.select(
    ko: "그룹에서 나갈까요?",
    en: "Leave the group?",
    zhHans: "要离开群组吗？",
    zhHant: "要離開群組嗎？",
  );

  static String get leaveSub => GameLocale.select(
    ko: "나가도 방 코드로 다시 들어올 수 있어요",
    en: "You can come back with the room code",
    zhHans: "之后可以用房间码再次加入",
    zhHant: "之後可以用房間碼再次加入",
  );

  static String get stay =>
      GameLocale.select(ko: "머무르기", en: "Stay", zhHans: "留下", zhHant: "留下");

  static String get meTag =>
      GameLocale.select(ko: "(나)", en: "(me)", zhHans: "（我）", zhHant: "（我）");

  static String get faceL => GameLocale.select(
    ko: "프로필 이미지",
    en: "Profile picture",
    zhHans: "头像",
    zhHant: "頭像",
  );

  static String get countSuffix =>
      GameLocale.select(ko: "개", en: "", zhHans: "个", zhHant: "個");

  static String get boot => GameLocale.select(
    ko: "게스트로 로그인하는 중",
    en: "Signing in as a guest",
    zhHans: "正在以访客身份登录",
    zhHant: "正在以訪客身分登入",
  );

  static String get guestTitle => GameLocale.select(
    ko: "게스트로 시작하기",
    en: "Continue as guest",
    zhHans: "以访客身份开始",
    zhHant: "以訪客身分開始",
  );

  static String get guestDesc => GameLocale.select(
    ko: "자동 닉네임으로 시작하고, 나중에 프로필에서 이메일·Google·Apple 계정을 연결할 수 있어요. 연결 전에는 로그아웃하거나 앱 데이터를 지우면 복구할 수 없어요.",
    en: "Start with an automatic nickname, then link email, Google, or Apple from your profile. Before linking, the guest account cannot be recovered after logout or clearing app data.",
    zhHans: "先用自动昵称开始，之后可以在个人资料中关联邮箱、Google 或 Apple 账号。关联前退出登录或清除应用数据将无法恢复。",
    zhHant: "先用自動暱稱開始，之後可以在個人資料中連結電子郵件、Google 或 Apple 帳號。連結前登出或清除應用程式資料將無法復原。",
  );

  static String get termsHead => GameLocale.select(
    ko: "모시겜을 시작하기 전에 약관을 확인해 주세요",
    en: "Review the terms before you start Mosigame",
    zhHans: "开始使用 Mosigame 前请确认条款",
    zhHant: "開始使用 Mosigame 前請確認條款",
  );

  static String get agreeAll => GameLocale.select(
    ko: "전체 동의",
    en: "Agree to all",
    zhHans: "全部同意",
    zhHant: "全部同意",
  );

  static String get req =>
      GameLocale.select(ko: "필수", en: "Required", zhHans: "必选", zhHant: "必填");

  static String get age14 => GameLocale.select(
    ko: "만 14세 이상이에요",
    en: "I am at least 14",
    zhHans: "我已年满 14 岁",
    zhHant: "我已年滿 14 歲",
  );

  static String get age14Sub => GameLocale.select(
    ko: "만 14세 미만은 가입할 수 없어요",
    en: "Children under 14 cannot sign up",
    zhHans: "未满 14 岁不能注册",
    zhHant: "未滿 14 歲不能註冊",
  );

  static String get tos => GameLocale.select(
    ko: "이용약관 동의",
    en: "Agree to Terms of Service",
    zhHans: "同意使用条款",
    zhHant: "同意使用條款",
  );

  static String get tosSub => GameLocale.select(
    ko: "앱 이용 규칙과 금지 행위",
    en: "App rules and prohibited conduct",
    zhHans: "应用使用规则与禁止行为",
    zhHant: "應用程式使用規則與禁止行為",
  );

  static String get priv => GameLocale.select(
    ko: "개인정보 수집·이용 동의",
    en: "Agree to privacy policy",
    zhHans: "同意收集和使用个人信息",
    zhHant: "同意蒐集及使用個人資料",
  );

  static String get privSub => GameLocale.select(
    ko: "이메일, 닉네임, 계정 식별자, 프로필 사진(선택)",
    en: "Email, nickname, account ID, optional profile photo",
    zhHans: "邮箱、昵称、账号标识、头像（可选）",
    zhHant: "電子郵件、暱稱、帳號識別碼、大頭貼（選填）",
  );

  static String get agreeGo => GameLocale.select(
    ko: "동의하고 계속하기",
    en: "Agree and continue",
    zhHans: "同意并继续",
    zhHant: "同意並繼續",
  );

  static String get pTitle => GameLocale.select(
    ko: "프로필 설정",
    en: "Profile setup",
    zhHans: "设置资料",
    zhHant: "設定資料",
  );

  static String get pHello => GameLocale.select(
    ko: "반가워요!\n뭐라고 불러 드릴까요?",
    en: "Welcome!\nWhat should we call you?",
    zhHans: "欢迎！\n我们该怎么称呼你？",
    zhHant: "歡迎！\n我們該怎麼稱呼你？",
  );

  static String get pNick =>
      GameLocale.select(ko: "닉네임", en: "Nickname", zhHans: "昵称", zhHant: "暱稱");

  static String get pHint => GameLocale.select(
    ko: "2~8자, 나중에 프로필에서 바꿀 수 있어요",
    en: "2–8 characters. You can change it later.",
    zhHans: "2~8 个字，之后可以在个人资料中修改",
    zhHant: "2~8 個字，之後可以在個人資料中修改",
  );

  static String get pShort => GameLocale.select(
    ko: "두 글자 이상 적어 주세요",
    en: "Use at least 2 characters",
    zhHans: "请至少输入两个字",
    zhHant: "請至少輸入兩個字",
  );

  static String get pRoll => GameLocale.select(
    ko: "재미있는 이름 랜덤으로 만들기",
    en: "Make a fun random name",
    zhHans: "随机生成有趣的名字",
    zhHant: "隨機產生有趣的名字",
  );

  static String get pNext =>
      GameLocale.select(ko: "다음", en: "Next", zhHans: "下一步", zhHant: "下一步");

  static String get pBack =>
      GameLocale.select(ko: "이름", en: "Name", zhHans: "名字", zhHant: "名字");

  static String get pStart => GameLocale.select(
    ko: "이 캐릭터로 시작",
    en: "Start with this character",
    zhHans: "用这个角色开始",
    zhHant: "用這個角色開始",
  );

  static String get pSave =>
      GameLocale.select(ko: "저장하기", en: "Save", zhHans: "保存", zhHant: "儲存");

  static String get nowView => GameLocale.select(
    ko: "태블릿에서 지금 보는 게임",
    en: "Now showing on the tablet",
    zhHans: "平板正在浏览的游戏",
    zhHant: "平板正在瀏覽的遊戲",
  );

  /// 랜덤 닉네임 후보입니다.
  static List<String> get randomNames => <String>[
    GameLocale.select(ko: "반짝이", en: "Sparkle", zhHans: "闪闪", zhHant: "閃閃"),
    GameLocale.select(ko: "고양이손", en: "Catpaw", zhHans: "猫爪", zhHant: "貓爪"),
    GameLocale.select(ko: "행운왕", en: "LuckyOne", zhHans: "幸运星", zhHant: "幸運星"),
    GameLocale.select(ko: "밤샘러", en: "NightOwl", zhHans: "夜猫子", zhHant: "夜貓子"),
  ];

  /// 사람 수 표기입니다.
  static String players(String range) => GameLocale.select(
    ko: '$range명',
    en: '$range players',
    zhHans: '$range人',
    zhHant: '$range人',
  );

  static String minutes(int value) => GameLocale.select(
    ko: '$value분',
    en: '$value min',
    zhHans: '$value分钟',
    zhHant: '$value分鐘',
  );

  /// 캐릭터 고르기 화면의 인사말입니다.
  static String pickTitle(String name) => GameLocale.select(
    ko: '$name님,\n어떤 캐릭터로 놀까요?',
    en: 'Hi $name!\nPick your character',
    zhHans: '$name，\n想用哪个角色玩？',
    zhHant: '$name，\n想用哪個角色玩？',
  );

  /// 남은 필수 동의 항목 안내입니다.
  static String get goBack =>
      GameLocale.select(ko: '뒤로', en: 'Back', zhHans: '返回', zhHant: '返回');

  static String viewTerms(String title) => GameLocale.select(
    ko: '$title 전문 보기',
    en: 'View full $title',
    zhHans: '查看$title全文',
    zhHant: '查看$title全文',
  );

  static String effectiveFrom(String date) => GameLocale.select(
    ko: '시행일 $date',
    en: 'Effective $date',
    zhHans: '生效日期 $date',
    zhHant: '生效日期 $date',
  );

  static String get legalDraft => GameLocale.select(
    ko: '검토 전 초안',
    en: 'Draft pending review',
    zhHans: '待审核草案',
    zhHant: '待審核草案',
  );

  static String get legalAgree => GameLocale.select(
    ko: '확인하고 동의하기',
    en: 'Review and agree',
    zhHans: '确认并同意',
    zhHant: '確認並同意',
  );

  static String termsLeft(int count) => GameLocale.select(
    ko: '필수 항목 $count개에 동의해 주세요',
    en: 'Agree to $count more required item${count > 1 ? 's' : ''}',
    zhHans: '还有 $count 项必选条款未同意',
    zhHant: '還有 $count 項必填條款未同意',
  );

  /// 참여 인원 표기입니다.
  static String joinedCount(int count) => GameLocale.select(
    ko: '$count명 참여 중',
    en: '$count players here',
    zhHans: '已有 $count 人',
    zhHant: '已有 $count 人',
  );

  /// 닉네임 글자 수 표시입니다.
  static String nickCount(int length, int max) => '$length/$max';
}

/// 휴대폰 '내 정보' 시트 문구입니다(시안 '내 정보'). 프로필을 이미 정한 사람이
/// 오른쪽 위 얼굴을 누르면 열립니다.
abstract final class PhoneAccountText {
  static String get title => GameLocale.select(
    ko: '내 정보',
    en: 'My account',
    zhHans: '我的信息',
    zhHant: '我的資訊',
  );

  static String get profile => GameLocale.select(
    ko: '프로필',
    en: 'Profile',
    zhHans: '个人资料',
    zhHant: '個人資料',
  );

  static String get link => GameLocale.select(
    ko: '계정 연동',
    en: 'Link account',
    zhHans: '关联账号',
    zhHant: '連結帳號',
  );

  static String get privacy =>
      GameLocale.select(ko: '개인정보', en: 'Privacy', zhHans: '隐私', zhHant: '隱私');

  static String get stats => GameLocale.select(
    ko: '익명 사용 통계',
    en: 'Anonymous usage stats',
    zhHans: '匿名使用统计',
    zhHant: '匿名使用統計',
  );

  static String get statsOn => GameLocale.select(
    ko: '개선을 위해 익명 통계를 보내고 있어요',
    en: 'Sending anonymous stats to help us improve',
    zhHans: '正在发送匿名统计以帮助改进',
    zhHant: '正在傳送匿名統計以協助改進',
  );

  static String get statsOff => GameLocale.select(
    ko: '익명 통계를 보내지 않아요',
    en: 'Not sending anonymous stats',
    zhHans: '不发送匿名统计',
    zhHant: '不傳送匿名統計',
  );

  static String get policy => GameLocale.select(
    ko: '개인정보처리방침',
    en: 'Privacy policy',
    zhHans: '隐私政策',
    zhHant: '隱私權政策',
  );

  static String get withdraw => GameLocale.select(
    ko: '회원 탈퇴',
    en: 'Delete account',
    zhHans: '注销账号',
    zhHant: '刪除帳號',
  );

  static String get logout => GameLocale.select(
    ko: '로그아웃',
    en: 'Log out',
    zhHans: '退出登录',
    zhHant: '登出',
  );

  static String get save =>
      GameLocale.select(ko: '저장', en: 'Save', zhHans: '保存', zhHant: '儲存');

  static String get saved => GameLocale.select(
    ko: '프로필을 저장했어요',
    en: 'Profile saved',
    zhHans: '已保存个人资料',
    zhHant: '已儲存個人資料',
  );

  static String get saveFailed => GameLocale.select(
    ko: '프로필을 저장하지 못했어요',
    en: 'Could not save your profile',
    zhHans: '无法保存个人资料',
    zhHant: '無法儲存個人資料',
  );
  static String get saveLater => GameLocale.select(
    ko: '연결되면 저장할게요',
    en: 'Will save once connected',
    zhHans: '连接后会自动保存',
    zhHant: '連線後會自動儲存',
  );
  static String get linkFailed => GameLocale.select(
    ko: '계정을 연결하지 못했어요. 잠시 뒤 다시 눌러 주세요',
    en: 'Could not link the account. Try again shortly',
    zhHans: '无法关联账号，请稍后重试',
    zhHant: '無法連結帳號，請稍後重試',
  );

  static String get guest =>
      GameLocale.select(ko: '게스트', en: 'Guest', zhHans: '游客', zhHant: '訪客');

  static String linkedTo(String provider) => GameLocale.select(
    ko: '$provider 연결됨',
    en: '$provider linked',
    zhHans: '已关联$provider',
    zhHant: '已連結$provider',
  );

  static String get guestSub => GameLocale.select(
    ko: '연결하면 기기를 바꾸거나 앱을 지워도 프로필이 남아요',
    en: 'Link to keep your profile if you change devices or reinstall',
    zhHans: '关联后，更换设备或重装应用也会保留资料',
    zhHant: '連結後，更換裝置或重裝 App 也會保留資料',
  );

  static String get linkedSub => GameLocale.select(
    ko: '이 계정으로 다른 기기에서도 이어서 쓸 수 있어요',
    en: 'Use this account to continue on other devices',
    zhHans: '可用此账号在其他设备上继续使用',
    zhHant: '可用此帳號在其他裝置上繼續使用',
  );

  static String get connect =>
      GameLocale.select(ko: '연결', en: 'Link', zhHans: '关联', zhHant: '連結');

  static String get connected =>
      GameLocale.select(ko: '연결됨', en: 'Linked', zhHans: '已关联', zhHant: '已連結');

  static String get email =>
      GameLocale.select(ko: '이메일', en: 'Email', zhHans: '邮箱', zhHant: '電子郵件');

  static String get password => GameLocale.select(
    ko: '비밀번호 (8자 이상)',
    en: 'Password (8+ characters)',
    zhHans: '密码（至少 8 位）',
    zhHant: '密碼（至少 8 碼）',
  );

  static String get emailInvalid => GameLocale.select(
    ko: '이메일 주소를 확인해 주세요',
    en: 'Check your email address',
    zhHans: '请检查邮箱地址',
    zhHant: '請檢查電子郵件地址',
  );

  static String get passwordShort => GameLocale.select(
    ko: '비밀번호를 8자 이상 입력해 주세요',
    en: 'Enter at least 8 characters',
    zhHans: '密码至少需要 8 位',
    zhHant: '密碼至少需要 8 碼',
  );

  static String get withdrawQuestion => GameLocale.select(
    ko: '정말 탈퇴할까요?',
    en: 'Delete your account?',
    zhHans: '确定要注销吗？',
    zhHant: '確定要刪除帳號嗎？',
  );

  static String get withdrawMessage => GameLocale.select(
    ko: '프로필과 구매한 게임이 모두 지워지고 되돌릴 수 없어요.',
    en: "Your profile and purchased games will be erased. This can't be undone.",
    zhHans: '个人资料和已购买的游戏将全部删除，且无法恢复。',
    zhHant: '個人資料和已購買的遊戲將全部刪除，且無法復原。',
  );

  static String get withdrawConfirm =>
      GameLocale.select(ko: '탈퇴하기', en: 'Delete', zhHans: '注销', zhHant: '刪除');

  static String get withdrawing => GameLocale.select(
    ko: '탈퇴하는 중이에요',
    en: 'Deleting your account',
    zhHans: '正在注销',
    zhHant: '正在刪除帳號',
  );

  static String get cancel =>
      GameLocale.select(ko: '취소', en: 'Cancel', zhHans: '取消', zhHant: '取消');

  static String get logoutQuestion => GameLocale.select(
    ko: '로그아웃할까요?',
    en: 'Log out?',
    zhHans: '要退出登录吗？',
    zhHant: '要登出嗎？',
  );

  static String get logoutMessage => GameLocale.select(
    ko: '다음에 다시 로그인하면 그대로 이어져요.',
    en: 'Log in again later to pick up where you left off.',
    zhHans: '下次重新登录即可继续。',
    zhHant: '下次重新登入即可繼續。',
  );
}

/// 앱을 다시 켰을 때 있던 그룹으로 돌아갈지 묻는 화면의 문구입니다.
abstract final class RoomReturnText {
  static String get mySeat => GameLocale.select(
    ko: '내 자리',
    en: 'My seat',
    zhHans: '我的座位',
    zhHant: '我的座位',
  );
  static String get title => GameLocale.select(
    ko: '내 자리가\n비어 있어요',
    en: 'Your seat\nis still open',
    zhHans: '你的座位\n还空着',
    zhHant: '你的座位\n還空著',
  );
  static String get body => GameLocale.select(
    ko: '참여 중인 그룹으로 바로 돌아갈 수 있어요',
    en: 'You can go right back to your group',
    zhHans: '可以马上回到参加中的群组',
    zhHant: '可以馬上回到參加中的群組',
  );
  static String get back => GameLocale.select(
    ko: '그룹으로 돌아가기',
    en: 'Return to group',
    zhHans: '返回群组',
    zhHant: '返回群組',
  );
  static String get returning => GameLocale.select(
    ko: '돌아가는 중',
    en: 'Returning',
    zhHans: '正在返回',
    zhHant: '正在返回',
  );
  static String get leave => GameLocale.select(
    ko: '그룹에서 나가기',
    en: 'Leave group',
    zhHans: '离开群组',
    zhHant: '離開群組',
  );
  static String get leaving => GameLocale.select(
    ko: '나가는 중',
    en: 'Leaving',
    zhHans: '正在离开',
    zhHant: '正在離開',
  );
  static String get failed => GameLocale.select(
    ko: '돌아가지 못했어요. 잠시 뒤 다시 눌러 주세요',
    en: 'Could not return. Try again in a moment',
    zhHans: '无法返回，请稍后再试',
    zhHant: '無法返回，請稍後再試',
  );
}

/// 설정 완료 뒤 게임이 열릴 때까지의 화면 문구입니다.
abstract final class GameStartText {
  static String get preparing => GameLocale.select(
    ko: '게임판을 펴고 있어요',
    en: 'Setting up the board',
    zhHans: '正在铺开游戏桌',
    zhHant: '正在鋪開遊戲桌',
  );
  static String waitingFor(String name) => GameLocale.select(
    ko: '$name님 휴대폰을 기다리고 있어요',
    en: "Waiting for $name's phone",
    zhHans: '正在等待 $name 的手机',
    zhHant: '正在等待 $name 的手機',
  );
  static String get go => GameLocale.select(
    ko: '시작할게요!',
    en: "Let's go!",
    zhHans: '开始啦！',
    zhHant: '開始囉！',
  );
  static String get failedTitle => GameLocale.select(
    ko: '게임을 불러오지 못했어요',
    en: "Couldn't load the game",
    zhHans: '未能加载游戏',
    zhHant: '未能載入遊戲',
  );
  static String get failedBody => GameLocale.select(
    ko: '인터넷 연결을 확인해 주세요.\n연결되면 바로 시작해요.',
    en: 'Check your internet connection.\nThe game starts once connected.',
    zhHans: '请检查网络连接。\n连接后会马上开始。',
    zhHant: '請檢查網路連線。\n連線後會馬上開始。',
  );
  static String get lobby => GameLocale.select(
    ko: '로비로',
    en: 'To lobby',
    zhHans: '返回大厅',
    zhHant: '返回大廳',
  );
  static String get retry => GameLocale.select(
    ko: '다시 불러오기',
    en: 'Try again',
    zhHans: '重新加载',
    zhHant: '重新載入',
  );
  static String get phonePreparing => GameLocale.select(
    ko: '게임을 준비하고 있어요',
    en: 'Getting ready',
    zhHans: '正在准备游戏',
    zhHant: '正在準備遊戲',
  );
  static String get phoneReady => GameLocale.select(
    ko: '태블릿을 봐 주세요!',
    en: 'Look at the tablet!',
    zhHans: '请看平板！',
    zhHant: '請看平板！',
  );
  static String get soon => GameLocale.select(
    ko: '곧 시작해요',
    en: 'Starting soon',
    zhHans: '马上开始',
    zhHant: '馬上開始',
  );
  static String count(int ready, int all) => GameLocale.select(
    ko: '$ready명 연결됐어요 · 모두 $all명',
    en: '$ready of $all connected',
    zhHans: '已连接 $ready 人 · 共 $all 人',
    zhHant: '已連線 $ready 人 · 共 $all 人',
  );
}
