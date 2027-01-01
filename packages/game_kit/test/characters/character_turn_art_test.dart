import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('고를 수 있는 캐릭터는 모두 앞모습과 칸 크기가 같은 뒤로 도는 그림이 있다', () async {
    // 앞모습은 6×4칸, 뒤로 도는 그림은 2×2칸입니다.
    Future<Size> cellOf(String asset, int columns, int rows) async {
      final data = await rootBundle.load(asset);
      final image = await decodeImageFromList(data.buffer.asUint8List());
      addTearDown(image.dispose);
      return Size(image.width / columns, image.height / rows);
    }

    for (final character in [
      ...roomCharacters,
      ...challengeCharacters,
      ...storeCharacters,
    ]) {
      expect(
        await cellOf(character.turnAssetPath!, 2, 2),
        await cellOf(character.topAssetPath!, 6, 4),
        reason: character.id,
      );
    }
  });
}
