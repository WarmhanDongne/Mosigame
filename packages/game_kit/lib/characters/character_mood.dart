// [character_mood.dart] 는 캐릭터의 표정과, 언제 어떤 표정을 짓는지를 정하는 파일이다.
//
// - [Package] : 게임·로비 공용
// - [Enum] : 표정 종류([CharacterMood])
// - [Class] : 자리마다 표정을 기억하는 [CharacterMoods]
//
// 그림은 `character_mood/<이름>.webp`(앞모습)와 `character_top/<이름>.webp`(위에서 본 모습)에
// 있고, 칸 순서는 [CharacterMood]의 순서와 같다.
import 'dart:math' as math;

import 'package:game_kit/core/constants/room_character.dart';

/// 캐릭터가 짓는 표정입니다. **순서를 바꾸면 그림 칸과 어긋납니다.**
enum CharacterMood {
  happy,
  laugh,
  star,
  wow,
  scared,
  sad,
  cry,
  angry,
  think,
  smug,
  focus,
  sleepy,
  dizzy,
  tease;

  /// 몸까지 떨리는 표정의 떨림 크기입니다.
  double get shake => switch (this) {
    scared => .014,
    cry => .007,
    _ => 0,
  };
}

/// 앞모습 표정 그림(`character_mood`) 한 장의 칸 배치입니다.
///
/// 표정 14칸 뒤 마지막 칸은 생일 고깔입니다. 고깔은 캐릭터 그림보다 위로 솟으므로
/// 칸 높이의 [hatLift]만큼 올려 그려야 머리에 맞습니다.
abstract final class CharacterMoodSheet {
  static const columns = 5;
  static const rows = 3;
  static const hatCell = columns * rows - 1;
  static const hatLift = .3;
}

/// 자리마다 지금 표정을 기억합니다. 시간은 화면이 쓰는 시계(초)를 그대로 넘깁니다.
///
/// - [react] : 잠깐 짓는 표정
/// - [hold] : 다시 부를 때까지 유지하는 표정
/// - 아무 일이 없으면 5~12초마다 스스로 표정을 한 번 짓습니다.
class CharacterMoods {
  CharacterMoods({int? seed}) : _random = math.Random(seed);

  static const _idle = [
    CharacterMood.happy,
    CharacterMood.think,
    CharacterMood.smug,
    CharacterMood.tease,
    CharacterMood.wow,
    CharacterMood.focus,
  ];

  final math.Random _random;
  final _faces = <String, _Face>{};

  _Face _face(String key) => _faces.putIfAbsent(key, _Face.new);

  void react(
    String key,
    CharacterMood mood,
    double now, {
    double seconds = 1.6,
  }) {
    _face(key)
      ..mood = mood
      ..until = now + seconds;
  }

  /// 여러 자리에 한꺼번에 같은 표정을 줍니다. [except] 자리는 건너뜁니다.
  void reactAll(
    Iterable<String> keys,
    CharacterMood mood,
    double now, {
    double seconds = 1.6,
    String? except,
  }) {
    for (final key in keys) {
      if (key != except) react(key, mood, now, seconds: seconds);
    }
  }

  void hold(String key, CharacterMood? mood) => _face(key).held = mood;

  /// 지금 표정입니다. null이면 평소 얼굴입니다.
  CharacterMood? moodOf(String key, double now, {bool idle = true}) {
    final face = _face(key);
    if (now < face.until) return face.mood;
    face.mood = null;
    if (face.held != null) return face.held;
    if (!idle) return null;
    final next = face.nextIdle ??= now + 2 + _random.nextDouble() * 5;
    if (now > next) {
      face
        ..nextIdle = now + 5 + _random.nextDouble() * 7
        ..mood = _idle[_random.nextInt(_idle.length)]
        ..until = now + 1.3 + _random.nextDouble();
      return face.mood;
    }
    return null;
  }

  void clear() => _faces.clear();
}

class _Face {
  CharacterMood? mood;
  CharacterMood? held;
  double until = -1;
  double? nextIdle;
}

/// 앞모습 표정 그림의 경로입니다. 그림이 없는 예전 캐릭터는 null입니다.
String? characterMoodAsset(String characterId) =>
    roomCharacterById(characterId).moodAssetPath;
