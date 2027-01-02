import 'package:flutter/foundation.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/localization/locale_settings.dart';

/// 새 로비 화면이 그리는 게임 한 개입니다.
///
/// Firestore 모델을 그대로 넘기지 않고 화면에 필요한 값만 담습니다. Preview와
/// 테스트가 Firebase 없이 같은 화면을 그릴 수 있습니다.
@immutable
class LobbyGameView {
  const LobbyGameView({
    required this.id,
    required this.name,
    required this.players,
    required this.playTime,
    this.description = '',
    this.imageUrl = '',
    this.coverTitle,
    this.price,
    this.owned = false,
    this.minPlayers,
    this.maxPlayers,
    this.supportedCounts,
    this.hasTutorial = false,
  });

  final String id;

  /// 화면에 보여 줄 이름입니다.
  final String name;

  /// 인원 범위입니다(예: `2–6`).
  final String players;

  /// 걸리는 시간(분)입니다.
  final int playTime;
  final String description;

  /// 표지 그림 주소입니다. 비어 있으면 게임별 기본 표지를 그립니다.
  final String imageUrl;

  /// 표지 위에 올리는 제목입니다. 줄바꿈을 넣어 두 줄로 쓸 수 있습니다.
  final String? coverTitle;

  /// 상점에서만 쓰는 가격 표기입니다.
  final String? price;

  /// 이미 가진 게임(무료 포함)인지입니다. 상점에서 '보유 중'으로 보입니다.
  final bool owned;

  /// 시작 버튼이 인원 상태를 판단할 때 쓰는 최소·최대 인원입니다.
  /// 비어 있으면 [players]의 `2–6` 표기를 읽습니다.
  final int? minPlayers;
  final int? maxPlayers;

  /// 정해진 인원 수만 되는 게임의 인원 목록입니다(예: 4인 전용).
  final List<int>? supportedCounts;

  /// 모두가 함께 넘겨 보는 전체 설명이 있는 게임인지입니다.
  final bool hasTutorial;

  String get title => coverTitle ?? name;

  /// 가진 게임으로 표시한 같은 게임입니다.
  LobbyGameView asOwned() => LobbyGameView(
    id: id,
    name: name,
    players: players,
    playTime: playTime,
    description: description,
    imageUrl: imageUrl,
    coverTitle: coverTitle,
    owned: true,
    minPlayers: minPlayers,
    maxPlayers: maxPlayers,
    supportedCounts: supportedCounts,
    hasTutorial: hasTutorial,
  );
}

/// 방에 들어와 있는 사람입니다.
@immutable
class LobbyPlayerView {
  const LobbyPlayerView({
    required this.id,
    required this.name,
    required this.characterAsset,
    this.isMe = false,
    this.offline = false,
    this.isNew = false,
    this.canRemove = true,
    this.floatAsset,
    this.left = false,
    this.birthday = false,
    this.moodAsset,
    this.characterId,
    this.seat = -1,
  });

  final String id;
  final String name;

  /// 캐릭터 그림의 asset 경로입니다.
  final String characterAsset;
  final bool isMe;

  /// 잠깐 연결이 끊긴 사람입니다.
  final bool offline;

  /// 방금 들어온 사람입니다.
  final bool isNew;
  final bool canRemove;

  /// 떠다닐 때 쓰는 움직임 그림의 asset 경로입니다. 없으면 [characterAsset]
  /// 한 장으로 띄웁니다.
  final String? floatAsset;

  /// 표정 그림(`character_mood`)의 asset 경로입니다. 없으면 표정을 짓지 않습니다.
  final String? moodAsset;

  /// 오늘이 생일이면 고깔모자를 씁니다.
  final bool birthday;

  /// 캐릭터의 저장 ID입니다. 휴대폰 방 화면이 온몸 그림을 고를 때 씁니다.
  final String? characterId;

  /// 태블릿에서 맞춘 자리 번호입니다. 아직 없으면 음수입니다.
  final int seat;

  /// 방에서 나간 사람입니다. 로비에 떠다니지 않습니다.
  final bool left;
}

/// 언어 목록 한 줄입니다. 시안의 네 가지 언어와 짧은 표기를 담습니다.
@immutable
class LobbyLanguageOption {
  const LobbyLanguageOption({required this.language, required this.short});

  final AppLanguage language;

  /// 동그라미 안에 넣는 짧은 표기입니다.
  final String short;

  String get label => language.label;
  String get code => language.name;

  static const List<LobbyLanguageOption> all = <LobbyLanguageOption>[
    LobbyLanguageOption(language: AppLanguage.korean, short: 'KO'),
    LobbyLanguageOption(language: AppLanguage.english, short: 'EN'),
    LobbyLanguageOption(language: AppLanguage.simplifiedChinese, short: '简'),
    LobbyLanguageOption(language: AppLanguage.traditionalChinese, short: '繁'),
  ];

  /// 지금 화면에 쓰는 언어입니다.
  static LobbyLanguageOption get current => all.firstWhere(
    (option) => option.language.locale == GameLocale.current,
    orElse: () => all.firstWhere(
      (option) =>
          option.language.locale.languageCode ==
          GameLocale.current.languageCode,
      orElse: () => all.first,
    ),
  );
}
