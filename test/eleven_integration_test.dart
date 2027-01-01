import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/ui.dart' as eleven;
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/mosi_ui/mosi_game_modal.dart';
import 'package:project00/games/game_registry.dart';

void main() {
  // 구성품 판은 정해진 칸에 글자를 맞추므로 테스트 기본 글꼴(Ahem) 대신 앱 글꼴로
  // 넘침을 확인합니다.
  setUpAll(() async {
    for (final (family, files) in const [
      (
        'packages/game_kit/IBMPlexSansKR',
        [
          'packages/game_kit/assets/fonts/IBMPlexSansKR-Regular.ttf',
          'packages/game_kit/assets/fonts/IBMPlexSansKR-Bold.ttf',
        ],
      ),
      (
        'packages/game_kit/SpaceGrotesk',
        ['packages/game_kit/assets/fonts/SpaceGrotesk-Bold.ttf'],
      ),
      ('StardosStencil', ['assets/fonts/StardosStencil-Bold.ttf']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load(file));
      }
      await loader.load();
    }
  });

  test('registry exposes ELEVEN as a fixed 2-player game', () {
    final game = const GameRegistry().find('eleven');
    expect(game, isNotNull);
    expect(game!.supportedPlayerCounts, [2]);
    expect(game.leaveFunctionName, 'game_eleven_leave_game');
    expect(game.requiredAssetVersion, 0);
  });

  test('ELEVEN has its own lobby art, detail theme and seat theme', () {
    expect(MosiGameArt.isKnown('eleven'), isTrue);
    final art = MosiGameArt.of('eleven');
    expect(art, same(MosiGameArt.eleven));
    expect(art.detailTheme.ground, eleven.ElevenNoirColors.table);
    expect(art.accent, isNot(art.detailTheme.ground));
    expect(MosiSeatTheme.of('eleven'), same(MosiSeatTheme.eleven));
  });

  test('settings and rulebook dialogs pick the ELEVEN noir theme', () {
    for (final name in ['일레븐', 'ELEVEN']) {
      expect(
        MosiGameModalTheme.fromName(name),
        same(MosiGameModalTheme.eleven),
      );
    }
    expect(
      MosiGameModalTheme.fromName('라이어스 포커'),
      same(MosiGameModalTheme.liarsPoker),
    );
  });

  testWidgets('ELEVEN shelf cover and spine render at shelf sizes', (
    tester,
  ) async {
    for (final (width, height) in const [(46.0, 288.0), (55.0, 282.0)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: MosiGameSpine(
              gameId: 'eleven',
              onTap: () {},
              width: width,
              height: height,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: 'spine ${width}x$height');
    }
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: MosiGameCover(gameId: 'eleven', width: 240)),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
