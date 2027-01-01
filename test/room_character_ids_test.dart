import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';

void main() {
  test('선택 가능한 8개 캐릭터는 서버 ID를 유지하고 빠진 캐릭터도 계속 그린다', () {
    // 새 그림 이름이 아니라 이미 배포된 room character ID를 계속 보냅니다.
    const serverIds = {
      'bear',
      'bee',
      'cat',
      'elephant',
      'hedgehog',
      'kindbear',
      'owl',
      'shark',
    };
    expect(roomCharacters.map((c) => c.id).toSet(), serverIds);
    expect(
      roomCharacters.map((c) => c.assetPath).toSet().length,
      serverIds.length,
    );
    for (final character in roomCharacters) {
      expect(
        File(character.assetPath).existsSync(),
        isTrue,
        reason: character.id,
      );
      final artId = character.assetPath
          .split('/')
          .last
          .replaceFirst('.webp', '');
      expect(roomCharacterById(artId).id, character.id);
      expect(roomCharacterAssetPath(artId), character.assetPath);
    }
    expect(defaultRoomCharacterId, 'cat');
    expect(roomCharacterById('burger').id, roomCharacterById('frog').id);
    expect(roomCharacters, hasLength(8));
    const removedCharacters = {
      'frog': 'burger',
      'whale': 'watermelon',
      'crab': 'capmask',
      'deer': 'scarf',
      'snake': 'disguise',
      'penguin': 'milk',
      'octopus': 'cupnoodle',
      'giraffe': 'lampshade',
    };
    for (final entry in removedCharacters.entries) {
      expect(
        roomCharacters.any((character) => character.id == entry.key),
        isFalse,
      );
      expect(roomCharacterById(entry.key).id, entry.key);
      expect(roomCharacterById(entry.value).id, entry.key);
      expect(
        roomCharacterAssetPath(entry.key),
        endsWith('/${entry.value}.webp'),
      );
    }
    // 티슈 상자도 선택지에서 빠졌지만 이미 저장된 값은 같은 그림으로 읽습니다.
    expect(
      roomCharacters.any((character) => character.id == 'rabbit'),
      isFalse,
    );
    expect(roomCharacterById('rabbit').id, 'rabbit');
    expect(roomCharacterById('tissue').id, 'rabbit');
    expect(roomCharacterAssetPath('rabbit'), endsWith('/tissue.webp'));
    for (final id in ['cone', 'catcher', 'bandage']) {
      expect(roomCharacterAssetPath(id), endsWith('/$id.webp'));
      expect(roomCharacters.any((character) => character.id == id), isFalse);
    }
  });
}
