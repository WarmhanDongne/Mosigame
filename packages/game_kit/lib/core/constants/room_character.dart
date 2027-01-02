/// 방 캐릭터의 저장 ID와 화면 그림을 분리합니다.
/// 기존 서버·구버전 앱이 사용하는 동물 ID는 바꾸지 않고 새 그림만 연결합니다.
library;

import 'package:game_kit/localization/game_locale.dart';

class RoomCharacter {
  const RoomCharacter({required this.id, required this.label});

  /// 서버에 보내고 저장하는 ID입니다. 이미지 파일명으로 대체하지 않습니다.
  final String id;
  final String label;

  String get localizedLabel {
    return _localizedLabel(_localizedCharacterLabels[id], label);
  }

  /// 행사 스킨이 활성화된 화면에서만 사용하는 시즌 이름입니다.
  /// 저장 ID와 기본 이름은 유지하고, 선택 시트의 표시 문구만 바꿉니다.
  String localizedLabelFor(String? skin) {
    final values = _seasonalLocalizedCharacterLabels[skin]?[id];
    if (values == null) return localizedLabel;
    if (GameLocale.isKorean) return values.$1;
    return GameLocale.isEnglish
        ? values.$2
        : GameLocale.isTraditionalChinese
        ? values.$4
        : values.$3;
  }

  String _localizedLabel((String, String, String)? values, String fallback) {
    if (values == null || GameLocale.isKorean) return fallback;
    return GameLocale.isEnglish
        ? values.$1
        : GameLocale.isTraditionalChinese
        ? values.$3
        : values.$2;
  }

  String get assetPath =>
      'packages/game_kit/assets/images/character/${_artById[id] ?? id}.webp';

  /// 로비에서 떠다닐 때 쓰는 움직임 그림입니다. 없는 캐릭터는 null이라
  /// 떠다니는 화면이 [assetPath] 한 장으로 대신 그립니다.
  String? get floatAssetPath {
    final art = _artById[id] ?? id;
    if (!_floatArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_float/$art.webp';
  }

  /// 이겼을 때와 졌을 때의 움직임 그림입니다(한 장에 10×6칸, 60장면).
  /// 아직 그리지 않은 캐릭터는 null이며, 화면이 [floatAssetPath]로 대신합니다.
  String? moveAssetPath({required bool win}) {
    final art = _artById[id] ?? id;
    if (!_moveArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_move/'
        '${art}_${win ? 'win' : 'lose'}.webp';
  }

  /// 앞모습 표정 그림입니다(한 장에 5×3칸, 마지막 칸은 생일 고깔). 칸 순서는
  /// `CharacterMood`와 같습니다. 없는 캐릭터는 null이라 표정 없이 그립니다.
  String? get moodAssetPath {
    final art = _artById[id] ?? id;
    if (!_floatArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_mood/$art.webp';
  }

  /// 게임판을 위에서 내려다볼 때 쓰는 그림입니다. 한 장에 6×4칸(서 있는 모습과
  /// 묶인 모습의 표정)이 있습니다. 없는 캐릭터는 null이라 [assetPath]로 그립니다.
  String? get topAssetPath {
    final art = _artById[id] ?? id;
    if (!_floatArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_top/$art.webp';
  }

  /// 화면 가득 크게 보여 줄 때 쓰는 온몸 그림입니다. [laugh]는 눈을 질끈 감고 웃는
  /// 얼굴입니다. 기본 여덟 캐릭터에만 있고, 나머지는 null이라 [moodAssetPath]로
  /// 그립니다.
  String? heroAssetPath({bool laugh = false}) {
    final art = _artById[id] ?? id;
    if (!_heroArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_hero/'
        '$art${laugh ? '_laugh' : ''}.webp';
  }

  /// [topAssetPath]와 같은 크기·자리에서 뒤로 돌아서는 그림입니다. 한 장에 네 칸
  /// (45°, 옆, 135°, 뒷모습)이 있습니다. 없는 캐릭터는 null이라 앞모습 그대로 둡니다.
  String? get turnAssetPath {
    final art = _artById[id] ?? id;
    if (!_floatArts.contains(art)) return null;
    return 'packages/game_kit/assets/images/character_turn/$art.webp';
  }

  /// [skin](예: 행사 ID)에 이 캐릭터의 그림이 있으면 그 그림, 없으면 기본 그림입니다.
  /// 저장 ID는 그대로이므로 서버·구버전 앱·방 데이터는 영향을 받지 않습니다.
  String assetPathFor(String? skin) {
    final art = _skinArtById[skin]?[id];
    if (art == null) return assetPath;
    return 'packages/game_kit/assets/images/character/$skin/$art.webp';
  }
}

// 방 최대 인원과 같은 8개만 새로 고를 수 있게 둡니다.
// 선택지에서 빠진 캐릭터도 이미 저장된 값은 아래 매핑으로 계속 그립니다.
const roomCharacters = <RoomCharacter>[
  RoomCharacter(id: 'cat', label: '포니'),
  RoomCharacter(id: 'bear', label: '사르르'),
  RoomCharacter(id: 'bee', label: '팔랑'),
  RoomCharacter(id: 'kindbear', label: '또르'),
  RoomCharacter(id: 'hedgehog', label: '꼭이'),
  RoomCharacter(id: 'elephant', label: '모야'),
  RoomCharacter(id: 'shark', label: '빙그르'),
  RoomCharacter(id: 'owl', label: '땡땡'),
];

// 도전과제를 이루면 풀리는 간식 캐릭터입니다. 저장 ID와 그림 이름이 같습니다.
const challengeCharacters = <RoomCharacter>[
  RoomCharacter(id: 'dubaicookie', label: '쫀쿠'),
  RoomCharacter(id: 'bubbletea', label: '쭈욱'),
  RoomCharacter(id: 'tteokbokki', label: '매콤'),
  RoomCharacter(id: 'pudding', label: '탱글'),
  RoomCharacter(id: 'donut', label: '링고'),
  RoomCharacter(id: 'onigiri', label: '김쏙'),
  RoomCharacter(id: 'icepop', label: '주르륵'),
  RoomCharacter(id: 'macaron', label: '꼬끄'),
];

// 휴대폰 상점에서 파는 명소 캐릭터입니다. 저장 ID와 그림 이름이 같습니다.
const storeCharacters = <RoomCharacter>[
  RoomCharacter(id: 'eiffel', label: '삐죽'),
  RoomCharacter(id: 'pyramid', label: '세모'),
  RoomCharacter(id: 'pisa', label: '기우뚱'),
  RoomCharacter(id: 'moai', label: '묵묵'),
  RoomCharacter(id: 'bigben', label: '째깍'),
  RoomCharacter(id: 'liberty', label: '번쩍'),
  RoomCharacter(id: 'windmill', label: '휘잉'),
  RoomCharacter(id: 'cheomseongdae', label: '총총'),
];

/// 프로필로 저장할 수 있는 ID인지입니다. 기본·해금·구매 캐릭터를 모두 봅니다.
/// 실제로 풀었거나 샀는지는 서버가 확인합니다.
bool isProfileCharacterId(String id) =>
    roomCharacters.any((character) => character.id == id) ||
    challengeCharacters.any((character) => character.id == id) ||
    storeCharacters.any((character) => character.id == id);

// 새 프로필의 기본 이미지는 현재 선택 가능한 8개 중 하나여야 합니다.
// 이전에 저장된 레거시 ID는 아래 매핑으로 읽기만 지원합니다.
const defaultRoomCharacterId = 'cat';

const _artById = <String, String>{
  'bear': 'sandglass',
  'bee': 'card',
  'cat': 'pawn',
  'crab': 'capmask',
  'deer': 'scarf',
  'elephant': 'yut',
  'frog': 'burger',
  'giraffe': 'lampshade',
  'hedgehog': 'puzzle',
  'kindbear': 'chip',
  'octopus': 'cupnoodle',
  'owl': 'bell',
  'penguin': 'milk',
  'rabbit': 'tissue',
  'shark': 'top',
  'snake': 'disguise',
  'whale': 'watermelon',
};

// 떠다니는 모습(시선·깜박임·팔 든 자세를 담은 한 장)이 있는 그림입니다.
// `character_float/<그림 이름>.webp`이며, 칸 배치는 앱의 `LobbyFloatSpec`이 압니다.
const _floatArts = <String>{
  'pawn',
  'sandglass',
  'card',
  'chip',
  'puzzle',
  'yut',
  'top',
  'bell',
  'dubaicookie',
  'bubbletea',
  'tteokbokki',
  'pudding',
  'donut',
  'onigiri',
  'icepop',
  'macaron',
  'eiffel',
  'pyramid',
  'pisa',
  'moai',
  'bigben',
  'liberty',
  'windmill',
  'cheomseongdae',
};

// 크게 보여 주는 온몸 그림(`character_hero/`)이 있는 그림입니다.
const _heroArts = <String>{
  'pawn',
  'sandglass',
  'card',
  'chip',
  'puzzle',
  'yut',
  'top',
  'bell',
};

// 정산 화면의 승리·패배 움직임(`character_move/`)이 있는 그림입니다.
const _moveArts = <String>{
  'pawn',
  'chip',
  'dubaicookie',
  'bubbletea',
  'tteokbokki',
  'pudding',
  'donut',
  'onigiri',
  'icepop',
  'macaron',
};

// 스킨 ID(`character/<스킨 ID>/` 폴더)별로 캐릭터 ID가 쓰는 그림 이름입니다.
// 스킨 ID는 플랫폼 행사 테마 ID와 같게 두고, 목록에 없는 캐릭터·스킨은 기본 그림을 씁니다.
// 새 행사 그림은 폴더와 이 표에 추가하고 pubspec의 asset 폴더만 등록합니다.
// 지금 고를 수 있는 캐릭터에는 행사 그림이 아직 없습니다. 예전 크리스마스 그림
// (`character/christmas/`)은 다른 캐릭터라서, 고른 캐릭터가 바뀌어 보이지 않게 뺐습니다.
const _skinArtById = <String, Map<String, String>>{};

// 새 캐릭터로 바뀌기 전, 같은 저장 ID가 쓰던 그림 이름입니다.
const _retiredArtIds = <String, String>{
  'popcorn': 'cat',
  'bucket': 'bear',
  'pot': 'bee',
  'parcel': 'kindbear',
  'hood': 'hedgehog',
  'astronaut': 'elephant',
  'welder': 'shark',
  'goggles': 'owl',
};

final Map<String, RoomCharacter> _roomCharactersById = Map.unmodifiable({
  for (final character in roomCharacters) character.id: character,
  for (final character in challengeCharacters) character.id: character,
  for (final character in storeCharacters) character.id: character,
  // 리디자인 개발 빌드가 이미 저장한 이미지 ID도 읽고, 같은 얼굴의 중복을 막습니다.
  for (final character in roomCharacters) _artById[character.id]!: character,
  // 같은 저장 ID가 쓰던 예전 그림 이름도 지금 캐릭터로 읽습니다.
  for (final entry in _retiredArtIds.entries)
    entry.key: roomCharacters.firstWhere((c) => c.id == entry.value),
  // 선택지에서 뺀 캐릭터도 예전 방·기기에 남은 값은 같은 그림으로 읽습니다.
  'frog': const RoomCharacter(id: 'frog', label: '버거 포장지'),
  'burger': const RoomCharacter(id: 'frog', label: '버거 포장지'),
  'whale': const RoomCharacter(id: 'whale', label: '수박 헬멧'),
  'watermelon': const RoomCharacter(id: 'whale', label: '수박 헬멧'),
  'crab': const RoomCharacter(id: 'crab', label: '모자와 마스크'),
  'capmask': const RoomCharacter(id: 'crab', label: '모자와 마스크'),
  'deer': const RoomCharacter(id: 'deer', label: '목도리'),
  'scarf': const RoomCharacter(id: 'deer', label: '목도리'),
  'snake': const RoomCharacter(id: 'snake', label: '변장 안경'),
  'disguise': const RoomCharacter(id: 'snake', label: '변장 안경'),
  'penguin': const RoomCharacter(id: 'penguin', label: '우유팩'),
  'milk': const RoomCharacter(id: 'penguin', label: '우유팩'),
  'octopus': const RoomCharacter(id: 'octopus', label: '컵라면'),
  'cupnoodle': const RoomCharacter(id: 'octopus', label: '컵라면'),
  'giraffe': const RoomCharacter(id: 'giraffe', label: '전등갓'),
  'lampshade': const RoomCharacter(id: 'giraffe', label: '전등갓'),
  'rabbit': const RoomCharacter(id: 'rabbit', label: '티슈 상자'),
  'tissue': const RoomCharacter(id: 'rabbit', label: '티슈 상자'),
  // 대응하는 기존 서버 ID가 없는 세 그림은 읽기/장식 전용입니다.
  // 선택지로 추가하려면 서버의 ID 확장을 별도로 배포해야 합니다.
  'cone': const RoomCharacter(id: 'cone', label: '삼각콘'),
  'catcher': const RoomCharacter(id: 'catcher', label: '포수 마스크'),
  'bandage': const RoomCharacter(id: 'bandage', label: '붕대'),
});

RoomCharacter roomCharacterById(String? id) =>
    _roomCharactersById[id] ?? _roomCharactersById[defaultRoomCharacterId]!;

String roomCharacterAssetPath(String? id, {String? skin}) =>
    roomCharacterById(id).assetPathFor(skin);

const _localizedCharacterLabels = <String, (String, String, String)>{
  'frog': ('Burger wrapper', '汉堡包装纸', '漢堡包裝紙'),
  'cat': ('Pawn', '棋子', '棋子'),
  'bear': ('Sandglass', '沙漏', '沙漏'),
  'bee': ('Card', '纸牌', '紙牌'),
  'kindbear': ('Chip', '筹码', '籌碼'),
  'whale': ('Watermelon helmet', '西瓜头盔', '西瓜頭盔'),
  'crab': ('Cap and mask', '帽子和口罩', '帽子和口罩'),
  'hedgehog': ('Puzzle', '拼图', '拼圖'),
  'deer': ('Scarf', '围巾', '圍巾'),
  'elephant': ('Yut', '掷柶', '擲柶'),
  'shark': ('Top', '陀螺', '陀螺'),
  'owl': ('Bell', '铃铛', '鈴鐺'),
  'snake': ('Disguise glasses', '伪装眼镜', '偽裝眼鏡'),
  'penguin': ('Milk carton', '牛奶盒', '牛奶盒'),
  'octopus': ('Cup noodles', '杯面', '杯麵'),
  'giraffe': ('Lampshade', '灯罩', '燈罩'),
  'rabbit': ('Tissue box', '纸巾盒', '衛生紙盒'),
  'cone': ('Traffic cone', '路锥', '三角錐'),
  'catcher': ('Catcher mask', '捕手面罩', '捕手面罩'),
  'bandage': ('Bandage', '绷带', '繃帶'),
  'dubaicookie': ('Dubai cookie', '迪拜软曲奇', '杜拜軟曲奇'),
  'bubbletea': ('Bubble tea', '珍珠奶茶', '珍珠奶茶'),
  'tteokbokki': ('Tteokbokki', '辣炒年糕', '辣炒年糕'),
  'pudding': ('Pudding', '布丁', '布丁'),
  'donut': ('Donut', '甜甜圈', '甜甜圈'),
  'onigiri': ('Onigiri', '饭团', '飯糰'),
  'icepop': ('Ice pop', '冰棒', '冰棒'),
  'macaron': ('Macaron', '马卡龙', '馬卡龍'),
  'eiffel': ('Eiffel Tower', '埃菲尔铁塔', '艾菲爾鐵塔'),
  'pyramid': ('Pyramid', '金字塔', '金字塔'),
  'pisa': ('Leaning Tower', '比萨斜塔', '比薩斜塔'),
  'moai': ('Moai', '摩艾石像', '摩艾石像'),
  'bigben': ('Big Ben', '大本钟', '大笨鐘'),
  'liberty': ('Lady Liberty', '自由女神像', '自由女神像'),
  'windmill': ('Windmill', '风车', '風車'),
  'cheomseongdae': ('Cheomseongdae', '瞻星台', '瞻星臺'),
};

const _seasonalLocalizedCharacterLabels =
    <String, Map<String, (String, String, String, String)>>{};
