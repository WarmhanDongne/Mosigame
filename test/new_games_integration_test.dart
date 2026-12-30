import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/services/game_callable_router.dart';
import 'package:project00/games/game_registry.dart';
import 'package:project00/platform/home/newgui/common/lobby_cover_art.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';

void main() {
  const games = {
    'heavy_thirteen': [4, 5, 6, 7],
    'mafia': [5, 6, 7, 8],
  };

  test('새 게임 둘이 로비와 서버 묶음에 모두 이어져 있다', () {
    for (final MapEntry(key: id, value: counts) in games.entries) {
      final game = const GameRegistry().find(id);
      expect(game?.supportedPlayerCounts, counts, reason: id);
      expect(GameCallableRouter.groups, contains('game_$id'));
      expect(game?.leaveFunctionName, 'game_${id}_leave_game');
      expect(MosiGameArt.isKnown(id), isTrue, reason: id);
      expect(LobbyCoverArt.of(id), isNotNull, reason: id);
      expect(LobbyGameGuide.of(id), isNotNull, reason: id);
    }
  });

  testWidgets('표지에 게임 이름을 얹는다', (tester) async {
    for (final (id, name) in const [
      ('heavy_thirteen', '무거운 13'),
      ('mafia', '마피아'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: MosiGameCover(gameId: id, width: 240)),
        ),
      );
      expect(find.text(name), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
