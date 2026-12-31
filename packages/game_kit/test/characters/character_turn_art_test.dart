import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('고를 수 있는 캐릭터는 모두 앞모습과 같은 크기의 뒤로 도는 그림이 있다', () async {
    Future<Size> sizeOf(String asset) async {
      final data = await rootBundle.load(asset);
      final image = await decodeImageFromList(data.buffer.asUint8List());
      addTearDown(image.dispose);
      return Size(image.width.toDouble(), image.height.toDouble());
    }

    for (final character in [
      ...roomCharacters,
      ...challengeCharacters,
      ...storeCharacters,
    ]) {
      expect(
        await sizeOf(character.turnAssetPath!),
        await sizeOf(character.topAssetPath!),
        reason: character.id,
      );
    }
  });
}
