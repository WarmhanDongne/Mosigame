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
  RoomCharacter(id: 'cat', label: '팝콘통'),
  RoomCharacter(id: 'bear', label: '양동이'),
  RoomCharacter(id: 'bee', label: '냄비'),
  RoomCharacter(id: 'kindbear', label: '택배 상자'),
  RoomCharacter(id: 'hedgehog', label: '꽉 조인 후드'),
  RoomCharacter(id: 'elephant', label: '우주 헬멧'),
  RoomCharacter(id: 'shark', label: '용접 마스크'),
  RoomCharacter(id: 'owl', label: '물안경'),
];

// 새 프로필의 기본 이미지는 현재 선택 가능한 8개 중 하나여야 합니다.
// 이전에 저장된 레거시 ID는 아래 매핑으로 읽기만 지원합니다.
const defaultRoomCharacterId = 'cat';

const _artById = <String, String>{
  'bear': 'bucket',
  'bee': 'pot',
  'cat': 'popcorn',
  'crab': 'capmask',
  'deer': 'scarf',
  'elephant': 'astronaut',
  'frog': 'burger',
  'giraffe': 'lampshade',
  'hedgehog': 'hood',
  'kindbear': 'parcel',
  'octopus': 'cupnoodle',
  'owl': 'goggles',
  'penguin': 'milk',
  'rabbit': 'tissue',
  'shark': 'welder',
  'snake': 'disguise',
  'whale': 'watermelon',
};

// 스킨 ID(`character/<스킨 ID>/` 폴더)별로 캐릭터 ID가 쓰는 그림 이름입니다.
// 스킨 ID는 플랫폼 행사 테마 ID와 같게 두고, 목록에 없는 캐릭터·스킨은 기본 그림을 씁니다.
// 새 행사 그림은 폴더와 이 표에 추가하고 pubspec의 asset 폴더만 등록합니다.
const _skinArtById = <String, Map<String, String>>{
  'christmas': {
    'cat': 'hood',
    'bear': 'helmet',
    'bee': 'ginger',
    'kindbear': 'bucket',
    'hedgehog': 'polarbear',
    'elephant': 'penguin',
    'shark': 'snowman',
    'owl': 'snowgoggles',
  },
};

final Map<String, RoomCharacter> _roomCharactersById = Map.unmodifiable({
  for (final character in roomCharacters) character.id: character,
  // 리디자인 개발 빌드가 이미 저장한 이미지 ID도 읽고, 같은 얼굴의 중복을 막습니다.
  for (final character in roomCharacters) _artById[character.id]!: character,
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
  'cat': ('Popcorn tub', '爆米花桶', '爆米花桶'),
  'bear': ('Bucket', '水桶', '水桶'),
  'bee': ('Pot', '锅', '鍋子'),
  'kindbear': ('Parcel box', '快递箱', '包裹箱'),
  'whale': ('Watermelon helmet', '西瓜头盔', '西瓜頭盔'),
  'crab': ('Cap and mask', '帽子和口罩', '帽子和口罩'),
  'hedgehog': ('Tight hood', '紧身兜帽', '緊身兜帽'),
  'deer': ('Scarf', '围巾', '圍巾'),
  'elephant': ('Space helmet', '太空头盔', '太空頭盔'),
  'shark': ('Welding mask', '焊接面罩', '焊接面罩'),
  'owl': ('Goggles', '护目镜', '護目鏡'),
  'snake': ('Disguise glasses', '伪装眼镜', '偽裝眼鏡'),
  'penguin': ('Milk carton', '牛奶盒', '牛奶盒'),
  'octopus': ('Cup noodles', '杯面', '杯麵'),
  'giraffe': ('Lampshade', '灯罩', '燈罩'),
  'rabbit': ('Tissue box', '纸巾盒', '衛生紙盒'),
  'cone': ('Traffic cone', '路锥', '三角錐'),
  'catcher': ('Catcher mask', '捕手面罩', '捕手面罩'),
  'bandage': ('Bandage', '绷带', '繃帶'),
};

const _seasonalLocalizedCharacterLabels =
    <String, Map<String, (String, String, String, String)>>{
      'christmas': {
        'cat': ('후드', 'Snowflake Popcorn', '雪花爆米花', '雪花爆米花'),
        'bear': ('로봇', 'Santa Robot', '圣诞机器人', '聖誕機器人'),
        'bee': ('쿠키', 'Gingerbread', '姜饼人', '薑餅人'),
        'kindbear': ('크리스마스 상자', 'Christmas Gift Box', '圣诞礼物盒', '聖誕禮物盒'),
        'hedgehog': ('북극곰', 'Arctic Hood', '北极兜帽', '北極兜帽'),
        'elephant': ('팽궨', 'Penguin Helmet', '企鹅头盔', '企鵝頭盔'),
        'shark': ('눈사람', 'Snowman Mask', '雪人面罩', '雪人面罩'),
        'owl': ('흑곰', 'Snowflake Goggles', '雪花护目镜', '雪花護目鏡'),
      },
    };
