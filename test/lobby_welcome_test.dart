import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:project00/platform/home/collection/lobby_birthday.dart';
import 'package:project00/platform/home/collection/lobby_collection_controller.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_welcome_strings.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_guide_sheet.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_my_games_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_birthday_screen.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';

LobbyGameView _game(String id, {bool owned = false}) =>
    LobbyGameView(id: id, name: id, players: '2–4', playTime: 10, owned: owned);

void main() {
  group('생일', () {
    test('서버와 같이 한국 날짜로 보고, 2월 29일생은 평년 28일에 축하한다', () {
      const birthday = LobbyBirthday(3, 5);
      expect(birthday.isToday(DateTime.utc(2026, 3, 4, 15)), isTrue);
      expect(birthday.isToday(DateTime.utc(2026, 3, 4, 14, 59)), isFalse);
      const leap = LobbyBirthday(2, 29);
      expect(leap.isToday(DateTime.utc(2026, 2, 28)), isTrue);
      expect(leap.isToday(DateTime.utc(2028, 2, 28)), isFalse);
      expect(leap.isToday(DateTime.utc(2028, 2, 29)), isTrue);
    });

    test('없는 날짜는 읽지 않는다', () {
      expect(LobbyBirthday.fromMap({'month': 4, 'day': 31}), isNull);
      expect(LobbyBirthday.fromMap({'month': 13, 'day': 1}), isNull);
      expect(
        LobbyBirthday.fromMap({'month': 2, 'day': 29}),
        const LobbyBirthday(2, 29),
      );
    });

    test('방에는 오늘이 생일인지만 온다', () {
      expect(RoomPlayer.fromJson({'birthday': true}, key: 'a').birthday, true);
      expect(RoomPlayer.fromJson({}, key: 'a').birthday, isFalse);
    });

    testWidgets('선물 상자를 열면 받은 게임이 보이고 한 번 더 누르면 닫힌다', (tester) async {
      tester.view
        ..physicalSize = const Size(360, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            disableAnimations: true,
          ),
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPhoneBirthday(
                  context,
                  nickname: '현서',
                  characterId: defaultRoomCharacterId,
                  gift: const LobbyBirthdayGift(gameId: 'yut'),
                  game: _game('yut'),
                ),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final go = find.byKey(const ValueKey('phone-birthday-go'));
      expect(find.text(LobbyBirthdayText.open), findsOneWidget);
      await tester.tap(go);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(LobbyBirthdayText.take), findsOneWidget);
      await tester.tap(go);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PhoneBirthdayScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  test('내 게임은 선물 → 산 것 → 기본 순서이고 없는 게임은 따로 모은다', () {
    final collection = LobbyCollectionController.parse({
      'ownedGames': ['bought', 'gifted'],
      'giftedGames': {'gifted': 1},
      'birthday': {'month': 5, 'day': 1},
    });
    expect(collection.birthday, const LobbyBirthday(5, 1));
    final games = PhoneMyGames(collection, [
      _game('free', owned: true),
      _game('bought', owned: true),
      _game('gifted', owned: true),
      _game('other'),
    ]);
    expect(games.mine.map((game) => game.id), ['gifted', 'bought', 'free']);
    expect(games.more.map((game) => game.id), ['other']);
  });

  testWidgets('내 게임에서 게임을 누르면 1~3단계 설명이 뜨고 닫으면 목록으로 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final collection = ValueNotifier(const LobbyCollection());
    final games = ValueNotifier([
      _game('final_call', owned: true),
      _game('heavy_thirteen', owned: true),
    ]);
    addTearDown(collection.dispose);
    addTearDown(games.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPhoneMyGamesSheet(
              context: context,
              collection: collection,
              games: games,
              onMore: (_) {},
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('my-game-final_call')));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneGameGuideSheet), findsOneWidget);
    for (final (title, _) in LobbyGameGuide.of('final_call')!.steps) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text(LobbyGameGuide.live), findsNothing);
    await tester.tap(find.byKey(const ValueKey('phone-game-guide-done')));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneGameGuideSheet), findsNothing);
    expect(find.byType(PhoneMyGamesSheet), findsOneWidget);
  });

  test('태블릿이 보는 게임은 모양이 맞을 때만 읽는다', () {
    expect(RoomGameView.fromJson({'store': true}), isNull);
    expect(
      RoomGameView.fromJson({'gameId': 'yut', 'store': true, 'detail': true}),
      const RoomGameView(gameId: 'yut', store: true, detail: true),
    );
  });

  group('자유롭게 밀기', () {
    TabletLobbyController make() => TabletLobbyController(
      vsync: const TestVSync(),
      reduceMotion: true,
      startFromBoot: false,
    );

    testWidgets('위아래로도 밀리고, 5초 뒤 가장 가까운 게임이 온다', (tester) async {
      final controller = make();
      addTearDown(controller.dispose);
      controller
        ..dragStart(Offset.zero)
        ..dragUpdate(const Offset(130, -120));
      expect(controller.motion.rotationY, closeTo(15.6, .01));
      expect(controller.motion.latitude, closeTo(14.4, .01));
      controller.dragEnd();
      expect(controller.selected, 0);
      await tester.pump(const Duration(seconds: 4));
      expect(controller.motion.rotationY, closeTo(15.6, .01));
      await tester.pump(const Duration(seconds: 2));
      // 왼쪽 윗줄 게임(3번 자리)이 가운데로 옵니다.
      expect(controller.selected, 3);
      expect(controller.motion.rotationY, closeTo(18, .01));
      expect(controller.motion.latitude, closeTo(18, .01));
    });

    test('게임이 있는 줄 언저리까지만 밀린다', () {
      final controller = make();
      addTearDown(controller.dispose);
      controller
        ..dragStart(Offset.zero)
        ..dragUpdate(const Offset(0, 9000));
      expect(controller.motion.latitude, -20);
      controller.dragUpdate(const Offset(0, -9000));
      expect(controller.motion.latitude, 38);
    });
  });

  test('톡 치면 표정이 바뀌고, 자꾸 치면 화를 낸다', () {
    final field = LobbyFloatField()
      ..sync([
        LobbyPlayerView(
          id: 'a',
          name: 'a',
          characterAsset: roomCharacters.first.assetPath,
        ),
      ], room: 'R')
      ..configure(size: const Size(1194, 834), obstacles: const []);
    addTearDown(field.dispose);
    final floater = field.floaters.single;
    for (var i = 0; i < 6; i++) {
      field
        ..poke(floater, floater.position + const Offset(20, 0))
        ..advance(.05);
    }
    expect(field.poseOf(floater).mood, CharacterMood.angry);
    field.grab(floater, floater.position);
    expect(field.poseOf(floater).mood, CharacterMood.scared);
    field.release();
  });
}
