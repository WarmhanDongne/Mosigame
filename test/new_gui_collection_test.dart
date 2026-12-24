import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_collection_gateway.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_collection_strings.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_store_layers.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';

Widget _store(LobbyGameView game) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: PlatformTheme.light(),
  home: Scaffold(
    body: LobbyCanvas(
      design: LobbyProtoStyle.tabletCanvas,
      builder: (context, metrics) => TabletLobbyStoreLayer(
        game: game,
        onBuy: () {},
        onDetail: () {},
        onBack: () {},
      ),
    ),
  ),
);

void main() {
  group('도전과제', () {
    test('도전과제마다 간식 캐릭터가 하나씩 겹치지 않게 붙어 있다', () {
      expect(
        {for (final value in LobbyChallenge.values) value.characterId},
        {for (final character in challengeCharacters) character.id},
      );
      expect(
        LobbyChallengeText.titles,
        hasLength(LobbyChallenge.values.length),
      );
      expect(LobbyChallengeText.goals, hasLength(LobbyChallenge.values.length));
      expect(LobbyChallengeText.units, hasLength(LobbyChallenge.values.length));
      expect(PhoneStoreText.traits, hasLength(storeCharacters.length));
    });

    test('승률 도전과제는 스무 판을 채운 뒤부터 센다', () {
      const few = LobbyPlayRecord(plays: 10, wins: 10);
      const enough = LobbyPlayRecord(plays: 20, wins: 13);
      expect(LobbyChallenge.quietMaster.progress(few), 0);
      expect(LobbyChallenge.quietMaster.progress(enough), 60);
    });

    test('목표를 이루면 풀 수 있고, 푼 캐릭터만 프로필에 더해진다', () {
      const before = LobbyCollection(
        record: LobbyPlayRecord(plays: 3, wins: 1),
      );
      expect(before.isReady(LobbyChallenge.firstWin), isTrue);
      expect(before.next, LobbyChallenge.firstWin);
      expect(before.selectable, roomCharacters);

      final after = before.copyWith(unlocked: const {'icepop'});
      expect(after.isReady(LobbyChallenge.firstWin), isFalse);
      expect(after.unlockedCount, 1);
      expect(after.selectable.last.id, 'icepop');
      // 다음은 목표에 가장 가까운 도전과제입니다(10판 중 3판).
      expect(after.next, isNot(LobbyChallenge.firstWin));
    });
  });

  test('서버 문서에 기록이 없거나 잘못돼도 기본값으로 읽는다', () {
    final empty = LobbyCollectionController.parse(null);
    expect(empty.record.plays, 0);
    expect(empty.unlocked, isEmpty);

    final parsed = LobbyCollectionController.parse({
      'playStats': {'plays': 12, 'wins': '3', 'friends': -4},
      'unlockedCharacters': ['icepop', 7],
      'ownedCharacters': 'moai',
    });
    expect(parsed.record.plays, 12);
    expect(parsed.record.wins, 0);
    expect(parsed.record.friends, 0);
    expect(parsed.unlocked, {'icepop'});
    expect(parsed.owned, isEmpty);
  });

  test('해금·상점 캐릭터는 저장할 수 있고 그림과 바탕색을 가진다', () {
    for (final character in [...challengeCharacters, ...storeCharacters]) {
      expect(isProfileCharacterId(character.id), isTrue);
      expect(roomCharacterById(character.id).id, character.id);
      expect(character.assetPath, endsWith('/${character.id}.webp'));
      expect(character.floatAssetPath, endsWith('/${character.id}.webp'));
      expect(PlatformPaints.lobbyCharacterTints, contains(character.id));
    }
    expect(isProfileCharacterId('unknown'), isFalse);
  });

  test('서버가 연결되기 전에는 해금·구매·결제 요청이 완료되지 않는다', () async {
    const gateway = DisabledLobbyCollectionGateway();
    expect(
      await gateway.claim(LobbyChallenge.firstWin),
      LobbyCollectionResult.unavailable,
    );
    expect(
      await gateway.buyCharacter('moai'),
      LobbyCollectionResult.unavailable,
    );
    expect(
      await gateway.requestPayment(gameId: 'mafia', payerUid: 'me').first,
      LobbyPayRequestStatus.unavailable,
    );
  });

  testWidgets('태블릿 상점은 가진 게임에 구매 버튼 대신 보유 중을 보여 준다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const game = LobbyGameView(
      id: 'mafia',
      name: '마피아',
      players: '5–11',
      playTime: 20,
      price: '₩4,900',
    );
    await tester.pumpWidget(_store(game));
    expect(find.byKey(const ValueKey('lobby-store-buy')), findsOneWidget);
    expect(find.text('₩4,900'), findsOneWidget);

    await tester.pumpWidget(
      _store(
        const LobbyGameView(
          id: 'mafia',
          name: '마피아',
          players: '5–11',
          playTime: 20,
          price: '₩4,900',
          owned: true,
        ),
      ),
    );
    expect(find.byKey(const ValueKey('lobby-store-buy')), findsNothing);
    expect(find.text('보유 중'), findsOneWidget);
  });
}
