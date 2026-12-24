import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:game_kit/recovery/models/room_session_identity.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_connector.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_selection_bar.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tablet/widgets/game_setup_back_button.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:project00/games/game_registry.dart';
import 'package:project00/platform/home/tablet/tablet_game_launcher.dart';
import 'package:project00/platform/home/tablet/tablet_game_tutorial.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/tablet/book_open_route.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/phone/widgets/lobby_reconnect_guard.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/screens/tablet_game_detail.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_selection.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_shelf.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/firebase_test_bootstrap.dart';

final _game = GameInfo.fromJson({
  'id': 'liars_poker',
  'name': '라이어스 포커',
  'description': '함께 즐기는 카드 게임',
  'minPlayers': 2,
  'maxPlayers': 6,
  'playTime': 15,
});
final _other = GameInfo.fromJson({'id': 'mafia', 'name': '마피아'});
final _classicYut = GameInfo.fromJson({
  'id': 'yut',
  'name': '윷놀이',
  'description': '두 명부터 할 수 있는 윷놀이',
  'minPlayers': 4,
  'maxPlayers': 4,
  'playTime': 20,
});
final _strategyYut = GameInfo.fromJson({
  'id': 'strategy_yut',
  'name': '전략 윷놀이',
  'minPlayers': 2,
  'maxPlayers': 4,
});
final _russianRoulette = GameInfo.fromJson({
  'id': 'russian_roulette',
  'name': '러시안 룰렛',
  'minPlayers': 2,
  'maxPlayers': 6,
});
const _players = [
  RoomPlayer(
    uid: 'one',
    nickname: '친구1',
    characterId: 'burger',
    seatIndex: 0,
    isConnected: true,
    role: 'player',
    status: 'active',
    penaltyAttemptCount: 0,
  ),
  RoomPlayer(
    uid: 'two',
    nickname: '친구2',
    characterId: 'cone',
    seatIndex: 1,
    isConnected: true,
    role: 'player',
    status: 'active',
    penaltyAttemptCount: 0,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FirebaseAuthPlatform.instanceFor(
      app: FirebaseBackend.app,
      pluginConstants: {
        'APP_CURRENT_USER': [
          InternalUserInfo(
            uid: 'controller',
            isAnonymous: true,
            isEmailVerified: false,
          ).encode(),
          <Map<Object?, Object?>>[],
        ],
      },
    );
  });

  testWidgets('참가자가 나가면 게임 재조회 중에도 태블릿 표지와 선택 패널을 유지한다', (tester) async {
    final service = _PendingGroupGames();
    final room =
        RoomProvider(
            service: _RoomService(),
            gameService: service,
            currentUidReader: () => 'controller',
          )
          ..roomCode = 'ABCDE'
          ..players = _players
          ..groupGames = [_game, _other]
          ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    final games = GameProvider(service: service);
    addTearDown(room.dispose);
    addTearDown(games.dispose);
    final started = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: NewGuiTabletLobby(
            gameProvider: games,
            roomProvider: room,
            selectedGameId: _game.id,
            onSelect: (_) {},
            onStart: (game) => started.add(game.id),
          ),
        ),
      ),
    );
    TabletLobbyPrototype lobby() =>
        tester.widget<TabletLobbyPrototype>(find.byType(TabletLobbyPrototype));
    final panel = find.byType(TabletLobbySelectionBar);
    final previousPanel = tester.element(panel);
    expect(lobby().playerCount, 2);

    room.players = [_players.first];
    final refresh = room.retryGroupGames();
    await tester.pump();
    expect(lobby().playerCount, 1);
    expect(lobby().games.map((g) => g.id), [_game.id, _other.id]);
    expect(tester.element(panel), same(previousPanel));
    lobby().onStartGame!(lobby().games.last);
    expect(started, isEmpty);

    service.result.complete([_game]);
    await refresh;
    await tester.pump();
    expect(lobby().games.map((g) => g.id), [_game.id]);
    expect(tester.element(panel), same(previousPanel));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('태블릿 상점은 참가자 중 누군가 가진 게임을 보유 중으로 보인다', (tester) async {
    GameInfo paid(String id) => GameInfo.fromJson({
      'id': id,
      'name': id,
      'accessType': 'paid',
      'storeVisible': true,
      'isOwned': false,
    });
    final room = _RoomProvider(_RoomService())
      ..roomCode = 'ABCDE'
      ..players = _players
      ..groupGames = [_game, _other]
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    final games = GameProvider(service: _GameService());
    final store = GameProvider(
      service: _GameService(),
      scope: GameListScope.store,
    )..games = [paid(_other.id), paid('eleven')];
    addTearDown(room.dispose);
    addTearDown(games.dispose);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: NewGuiTabletLobby(
            gameProvider: games,
            storeProvider: store,
            roomProvider: room,
            selectedGameId: _game.id,
            onSelect: (_) {},
            onStart: (_) {},
          ),
        ),
      ),
    );
    Map<String, bool> owned() => {
      for (final game
          in tester
              .widget<TabletLobbyPrototype>(find.byType(TabletLobbyPrototype))
              .storeGames)
        game.id: game.owned,
    };
    // 아직 없는 게임을 먼저 진열합니다.
    expect(owned().keys, ['eleven', _other.id]);
    expect(owned(), {'eleven': false, _other.id: true});
    // 가진 사람이 나가면 보유 표시도 사라집니다.
    room.groupGames = [_game];
    room.notifyListeners();
    await tester.pump();
    expect(owned(), {'eleven': false, _other.id: false});
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('로비는 튜토리얼이 있는 게임만 전체 설명을 열고 그 게임을 넘긴다', (tester) async {
    final provider =
        _RoomProvider(_RoomService(), gameCatalog: const GameRegistry())
          ..roomCode = 'GUIDE'
          ..players = _players
          ..groupGames = [_game, _russianRoulette, _classicYut]
          ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    final games = GameProvider(service: _GameService());
    addTearDown(provider.dispose);
    addTearDown(games.dispose);
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(),
        home: Scaffold(
          body: NewGuiTabletLobby(
            gameProvider: games,
            roomProvider: provider,
            selectedGameId: _game.id,
            onSelect: (_) {},
            onStart: (_) {},
            onOpenTutorial: (game) => opened.add(game.id),
          ),
        ),
      ),
    );
    final lobby = tester.widget<TabletLobbyPrototype>(
      find.byType(TabletLobbyPrototype),
    );
    expect(
      {for (final game in lobby.games) game.id: game.hasTutorial},
      {'liars_poker': true, 'russian_roulette': true, 'yut': false},
    );
    lobby.onOpenTutorial!(lobby.games.first);
    expect(opened, ['liars_poker']);
    await tester.pumpWidget(const SizedBox());
  });

  group('로비에서 전체 설명 열기', () {
    // 휴대폰은 방에 선택된 게임의 튜토리얼만 따라오므로 순서가 중요합니다.
    Future<(String?, List<String>)> run(
      WidgetTester tester, {
      List<RoomPlayer> players = _players,
      String? roomCode = 'GUIDE',
      bool selects = true,
      bool opens = true,
      bool connected = true,
    }) async {
      final log = <String>[];
      final provider =
          _RoomProvider(_RoomService(), gameCatalog: const GameRegistry())
            ..connected = connected
            ..roomCode = roomCode
            ..players = players;
      addTearDown(provider.dispose);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final notice = await openLobbyTutorial(
        context: tester.element(find.byType(SizedBox)),
        provider: provider,
        game: _game,
        ensureSelection: () async {
          log.add('select');
          return selects;
        },
        open:
            ({
              required context,
              required roomCode,
              required tutorial,
              required players,
            }) async {
              log.add(
                'open:$roomCode:${tutorial.progressId}:'
                '${players.map((p) => p.uid).join(',')}',
              );
              return opens;
            },
      );
      return (notice, log);
    }

    testWidgets('방에 게임을 먼저 선택한 뒤 참가자 모두와 연다', (tester) async {
      final (notice, log) = await run(tester);
      expect(notice, isNull);
      expect(log, hasLength(2));
      expect(log.first, 'select');
      expect(log.last, startsWith('open:GUIDE:'));
      expect(log.last, endsWith(':one,two'));
    });

    testWidgets('참가자나 방이 없으면 아무것도 바꾸지 않고 안내한다', (tester) async {
      for (final (players, code) in [
        (const <RoomPlayer>[], 'GUIDE'),
        (_players, null),
      ]) {
        final (notice, log) = await run(
          tester,
          players: players,
          roomCode: code,
        );
        expect(notice, TabletLobbyText.guideNeedsPlayers);
        expect(log, isEmpty);
      }
    });

    testWidgets('서버 연결이 끊겨 있으면 기다리지 않고 안내한다', (tester) async {
      final (notice, log) = await run(tester, connected: false);
      expect(notice, TabletLobbyText.guideFailed);
      expect(log, isEmpty);
    });

    testWidgets('게임 선택이나 열기에 실패하면 이유를 안내한다', (tester) async {
      final (unselected, selectLog) = await run(tester, selects: false);
      expect(unselected, TabletLobbyText.guideFailed);
      expect(selectLog, ['select']);
      final (unopened, _) = await run(tester, opens: false);
      expect(unopened, TabletLobbyText.guideFailed);
    });
  });

  group('게임 선택과 방 수명', () {
    late _RoomService service;
    late _RoomProvider provider;
    late TabletLobbySelection selection;
    setUp(() {
      service = _RoomService();
      provider = _RoomProvider(service);
      selection = TabletLobbySelection(provider);
    });
    tearDown(() {
      selection.dispose();
      provider.dispose();
    });

    test('상세를 먼저 열고 방을 만들거나 다시 만들면 그 방에 게임을 선택한다', () async {
      selection.show(_game);
      expect(service.commands, isEmpty);
      provider.roomCode = 'FIRST';
      provider.notifyListeners();
      expect(await selection.prepare(), isTrue);
      provider.roomCode = null;
      provider.notifyListeners();
      provider.roomCode = 'NEXT1';
      provider.notifyListeners();
      expect(await selection.prepare(), isTrue);
      expect(service.commands, ['FIRST:liars_poker', 'NEXT1:liars_poker']);
    });

    test('선택 응답 전에 닫아도 선택 완료 뒤 해제한다', () async {
      provider.roomCode = 'FIRST';
      service.selectionWait = Completer<void>();
      selection.show(_game);
      await Future<void>.delayed(Duration.zero);
      final closed = selection.close();
      expect(service.commands, ['FIRST:liars_poker']);
      service.selectionWait!.complete();
      expect(await closed, isTrue);
      expect(service.commands, ['FIRST:liars_poker', 'FIRST:null']);
    });

    test('빠르게 닫고 다른 게임을 열어도 최신 선택을 지우지 않는다', () async {
      provider.roomCode = 'FIRST';
      service.selectionWait = Completer<void>();
      selection.show(_game);
      await Future<void>.delayed(Duration.zero);
      final closed = selection.close();
      selection.show(_other);
      service.selectionWait!.complete();
      await closed;
      expect(await selection.prepare(), isTrue);
      expect(service.commands, ['FIRST:liars_poker', 'FIRST:mafia']);
    });

    test('방이 바뀌면 이전 방 선택 성공을 새 방 시작에 사용하지 않는다', () async {
      provider.roomCode = 'FIRST';
      service.selectionWait = Completer<void>();
      selection.show(_game);
      final prepared = selection.prepare();
      await Future<void>.delayed(Duration.zero);
      provider.roomCode = 'NEXT1';
      provider.notifyListeners();
      service.selectionWait!.complete();
      expect(await prepared, isFalse);
      expect(await selection.prepare(), isTrue);
      expect(service.commands.last, 'NEXT1:liars_poker');
    });

    test('자리 배치 진입 후에는 선택을 해제하거나 다시 보내지 않는다', () async {
      provider.roomCode = 'FIRST';
      selection.show(_game);
      await selection.prepare();
      selection.didLaunch();
      provider.notifyListeners();
      await Future<void>.delayed(Duration.zero);
      expect(service.commands, ['FIRST:liars_poker']);
    });
  });

  testWidgets('선택 응답을 기다린 뒤 자리 배치를 열고 로비 route는 유지한다', (tester) async {
    final service = _RoomService()..selectionWait = Completer<void>();
    final provider = _RoomProvider(service)
      ..roomCode = 'FIRST'
      ..players = _players;
    final selection = TabletLobbySelection(provider);
    addTearDown(provider.dispose);
    addTearDown(selection.dispose);
    var launched = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                selection.show(_game);
                unawaited(
                  launchTabletGame(
                    context: context,
                    game: _game,
                    provider: provider,
                    ensureSelection: selection.prepare,
                    isCurrent: () => context.mounted,
                    onLaunched: () {
                      launched = true;
                      selection.didLaunch();
                    },
                  ),
                );
              },
              child: const Text('로비 시작'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('로비 시작'));
    await tester.pump();
    expect(service.commands, ['FIRST:liars_poker']);
    expect(launched, isFalse);
    service.selectionWait!.complete();
    await tester.pumpAndSettle();
    expect(service.commands, ['FIRST:liars_poker', 'FIRST:seating']);
    expect(launched, isTrue);
    expect(find.text('자리 배치'), findsOneWidget);
    final context = tester.element(find.text('자리 배치'));
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
    expect(find.text('로비 시작'), findsOneWidget);
  });

  testWidgets('두 명으로 일반 윷놀이 자리 배치를 시작한다', (tester) async {
    final service = _RoomService();
    final provider = _RoomProvider(service, gameCatalog: const GameRegistry())
      ..roomCode = 'YUT2'
      ..players = _players;
    addTearDown(provider.dispose);
    expect(isGamePlayableWith(_classicYut, 2, provider), isTrue);
    expect(gamePlayerRangeLabel(_classicYut, provider), '2–4명');
    expect(gameCannotStartMessage(_classicYut, 2, provider), isNull);
    expect(isGamePlayableWith(_strategyYut, 2, provider), isFalse);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(
                launchTabletGame(
                  context: context,
                  game: _classicYut,
                  provider: provider,
                  ensureSelection: () async => true,
                  isCurrent: () => context.mounted,
                  onLaunched: () {},
                ),
              ),
              child: const Text('일반 윷놀이 시작'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('일반 윷놀이 시작'));
    // 자리 배치 캐릭터는 계속 움직이므로 화면 전환 시간만큼만 흘립니다.
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(service.commands, ['YUT2:seating']);
    final editor = tester.widget<PlayerLayoutEditor>(
      find.byType(PlayerLayoutEditor),
    );
    expect(editor.initialLayout.playerCount, 2);
  });

  test('러시안 룰렛의 연속 지원 인원을 짧은 범위로 표시한다', () {
    final provider = _RoomProvider(
      _RoomService(),
      gameCatalog: const GameRegistry(),
    );
    addTearDown(provider.dispose);

    expect(gamePlayerRangeLabel(_russianRoulette, provider), '2–8명');
    expect(
      gameCannotStartMessage(_russianRoulette, 0, provider),
      '2~8명이 모이면 시작할 수 있어요 · 지금 0명',
    );
    expect(isGamePlayableWith(_russianRoulette, 2, provider), isTrue);
    expect(isGamePlayableWith(_russianRoulette, 6, provider), isTrue);
    expect(isGamePlayableWith(_russianRoulette, 8, provider), isTrue);
    expect(isGamePlayableWith(_russianRoulette, 9, provider), isFalse);
  });

  testWidgets('특별일 설명 보기와 시작하기는 같은 시즌 primary 색을 쓴다', (tester) async {
    final provider =
        _RoomProvider(_RoomService(), gameCatalog: const GameRegistry())
          ..roomCode = 'ABCDE'
          ..groupGames = [_russianRoulette]
          ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    final games = GameProvider(service: _GameService())
      ..games = [_russianRoulette];
    addTearDown(provider.dispose);
    addTearDown(games.dispose);

    Future<MosiButton> buttonFor(SpecialDayThemeData season) async {
      await tester.pumpWidget(
        SpecialDayThemeScope(
          data: season,
          child: MaterialApp(
            key: ValueKey('season-${season.id}'),
            theme: PlatformTheme.light(specialDayTheme: season),
            home: Scaffold(
              body: Builder(
                builder: (context) => SizedBox(
                  width: 900,
                  height: 650,
                  child: TabletGameShelf(
                    gameProvider: games,
                    roomProvider: provider,
                    selectedGameId: _russianRoulette.id,
                    onSelect: (_) {},
                    onOpenDetail: (_) {},
                    theme: MosiGameArt.russianRoulette.shelfTheme.resolve(
                      context,
                    ),
                    onlyPlayable: false,
                    onOnlyPlayableChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return tester.widget<MosiButton>(
        find.byKey(const Key('shelf-info-view-description')),
      );
    }

    final christmas = SpecialDayThemeData.fromMap({
      'id': 'christmas',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['christmas'],
    });
    final christmasButton = await buttonFor(christmas);
    expect(christmasButton.background, Color(christmas.primary!));
    expect(christmasButton.foreground, isNot(christmasButton.background));
    final christmasContext = tester.element(find.byType(TabletGameShelf));
    final christmasActionColors = resolveTabletLobbyActionColors(
      christmasContext,
      MosiGameArt.russianRoulette.shelfTheme.resolve(christmasContext),
    );
    expect(christmasActionColors.background, christmasButton.background);
    expect(christmasActionColors.foreground, christmasButton.foreground);

    final newYear = SpecialDayThemeData.fromMap({
      'id': 'new-year',
      'enabled': true,
      'colors': SeasonalThemeSchedule.palette['new-year'],
    });
    final newYearButton = await buttonFor(newYear);
    final newYearContext = tester.element(find.byType(TabletGameShelf));
    expect(SpecialDayThemeScope.of(newYearContext).id, 'new-year');
    expect(newYearContext.platformColors.primary, Color(newYear.primary!));
    expect(newYearButton.background, Color(newYear.primary!));
    expect(newYearButton.foreground, isNot(newYearButton.background));
    final newYearActionColors = resolveTabletLobbyActionColors(
      newYearContext,
      MosiGameArt.russianRoulette.shelfTheme.resolve(newYearContext),
    );
    expect(newYearActionColors.background, newYearButton.background);
    expect(newYearActionColors.foreground, newYearButton.foreground);
    expect(newYearButton.background, isNot(christmasButton.background));
  });

  testWidgets('시작 인원이 부족하면 오류 메시지 대신 버튼 피드백을 요청한다', (tester) async {
    final service = _RoomService();
    final provider = _RoomProvider(service)
      ..roomCode = 'FIRST'
      ..players = [_players.first];
    var insufficientFeedback = 0;
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(
                launchTabletGame(
                  context: context,
                  game: _game,
                  provider: provider,
                  ensureSelection: () async => true,
                  isCurrent: () => context.mounted,
                  onLaunched: () {},
                  onInsufficientPlayers: () => insufficientFeedback += 1,
                ),
              ),
              child: const Text('시작'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('시작'));
    await tester.pump();

    expect(insufficientFeedback, 1);
    expect(service.commands, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('자리 배치 복귀는 서버 선택 해제를 기다리지 않고 책 전환을 역재생한다', (tester) async {
    final service = _RoomService()..clearWait = Completer<void>();
    final provider = _RoomProvider(service)
      ..roomCode = 'FIRST'
      ..players = _players;
    final selection = TabletLobbySelection(provider);
    var returningTransitions = 0;
    addTearDown(provider.dispose);
    addTearDown(selection.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                selection.show(_game);
                unawaited(
                  launchTabletGame(
                    context: context,
                    game: _game,
                    provider: provider,
                    ensureSelection: selection.prepare,
                    isCurrent: () => context.mounted,
                    onLaunched: selection.didLaunch,
                    onTransitionReturning: () => returningTransitions += 1,
                    originRect: () => const Rect.fromLTWH(120, 120, 180, 240),
                  ),
                );
              },
              child: const Text('로비 시작'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('로비 시작'));
    await tester.pumpAndSettle();
    expect(find.text('자리 배치'), findsOneWidget);

    await tester.tap(find.byKey(const Key('test-setup-return')));
    await tester.pump();
    expect(returningTransitions, 1);
    expect(find.byType(MosiLoadingDots), findsNothing);
    await tester.pump(bookOpenTransitionDuration);
    await tester.pump();

    expect(find.text('로비 시작'), findsOneWidget);
    expect(service.commands, contains('FIRST:null'));
    service.clearWait!.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('활성 버튼은 접근성 실행을 지원하고 로딩 버튼은 실행하지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    Future<void> pump(bool loading) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MosiButton(
            label: '시작',
            loading: loading,
            onPressed: () => calls++,
          ),
        ),
      ),
    );
    await pump(false);
    var node = tester.getSemantics(find.byType(MosiButton));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester
        .renderObject(find.byType(MosiButton))
        .owner!
        .semanticsOwner!
        .performAction(node.id, SemanticsAction.tap);
    expect(calls, 1);
    await pump(true);
    node = tester.getSemantics(find.byType(MosiButton));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    semantics.dispose();
  });

  for (final size in [
    const Size(800, 600),
    const Size(1024, 768),
    const Size(1194, 834),
    const Size(600, 900),
  ]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('로비 $size 글자 $scale에서 선반·상세가 넘치지 않고 방 패널을 유지한다', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final provider = _RoomProvider(_RoomService())
          ..roomCode = 'ABCDE'
          ..players = _players
          ..groupGames = [_game, _other]
          ..groupGamesLoadStatus = RoomDataLoadStatus.loaded;
        final games = GameProvider(service: _GameService())
          ..games = [_game, _other];
        addTearDown(provider.dispose);
        addTearDown(games.dispose);
        final oldError = FlutterError.onError;
        FlutterError.onError = (error) {
          FlutterError.dumpErrorToConsole(error);
          oldError!(error);
        };
        addTearDown(() => FlutterError.onError = oldError);
        var detail = false;
        late StateSetter change;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    change = setState;
                    return TabletLobbyLayout(
                      rail: (_, _, _) => const SizedBox(
                        key: Key('test-lobby-rail'),
                        width: 64,
                      ),
                      header: detail
                          ? const SizedBox(
                              key: Key('test-detail-header'),
                              height: 48,
                            )
                          : null,
                      content: detail
                          ? TabletGameDetailContent(
                              game: _game,
                              roomProvider: provider,
                            )
                          : TabletGameShelf(
                              gameProvider: games,
                              roomProvider: provider,
                              selectedGameId: _game.id,
                              onSelect: (_) {},
                              onOpenDetail: (_) =>
                                  setState(() => detail = true),
                              theme: MosiGameArt.liarsPoker.shelfTheme,
                              onlyPlayable: false,
                              onOnlyPlayableChanged: (_) {},
                            ),
                      roomPanel: TabletRoomPanel(
                        provider: provider,
                        onStart: () {},
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('빈 자리'), findsNothing);
        expect(find.byKey(const ValueKey('room-player-one')), findsOneWidget);
        expect(find.byKey(const ValueKey('room-player-two')), findsOneWidget);
        final panelFinder = find.byType(TabletRoomPanel);
        final state = tester.state(find.byType(TabletRoomPanel));
        final panelRect = tester.getRect(panelFinder);
        final panelBefore = tester.widget<TabletRoomPanel>(panelFinder);
        await tester.tap(find.byKey(const Key('shelf-selected-cover')));
        await tester.pump();
        expect(find.byType(TabletGameDetailContent), findsOneWidget);
        expect(tester.state(find.byType(TabletRoomPanel)), same(state));
        expect(tester.getRect(panelFinder), panelRect);
        final panelAfter = tester.widget<TabletRoomPanel>(panelFinder);
        expect(panelAfter.deep, panelBefore.deep);
        expect(panelAfter.coverGemColor, panelBefore.coverGemColor);
        expect(panelAfter.startBackground, panelBefore.startBackground);
        expect(panelAfter.startForeground, panelBefore.startForeground);
        expect(panelAfter.maxSlots, panelBefore.maxSlots);
        expect(find.text('빈 자리'), findsNothing);
        expect(find.byKey(const ValueKey('room-player-one')), findsOneWidget);
        expect(find.byKey(const ValueKey('room-player-two')), findsOneWidget);
        expect(tester.takeException(), isNull);
        change(() => detail = false);
        await tester.pump();
        expect(tester.state(find.byType(TabletRoomPanel)), same(state));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('시작 처리 중에도 방 버튼 위치와 초기화 문구를 유지한다', (tester) async {
    final provider = _RoomProvider(_RoomService())
      ..roomCode = 'ABCDE'
      ..players = _players;
    addTearDown(provider.dispose);
    Future<void> pump(bool loading) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 372,
            child: TabletRoomPanel(
              provider: provider,
              startLoading: loading,
              onStart: () {},
            ),
          ),
        ),
      ),
    );
    await pump(false);
    final button = find.byKey(const Key('room-start-button'));
    final reset = find.byKey(const Key('room-reset-button'));
    final position = tester.getTopLeft(button);
    final resetPosition = tester.getTopLeft(reset);
    final buttonSize = tester.getSize(button);
    provider.isLoading = true;
    await pump(true);
    expect(tester.getTopLeft(button), position);
    expect(tester.getTopLeft(reset), resetPosition);
    expect(find.text('초기화'), findsOneWidget);
    expect(find.textContaining('초기화 중'), findsNothing);
    // 시작 처리 중에는 원형 로딩 대신 눌린 버튼에 진행 문구와 빛을 보입니다.
    expect(tester.getSize(button), buttonSize);
    expect(
      find.descendant(of: button, matching: find.text('게임 준비 중')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: button,
        matching: find.byKey(const Key('mosi-button-busy-sweep')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: button, matching: find.byType(MosiLoadingDots)),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('시작 인원이 최대 인원을 넘으면 오류 메시지 대신 버튼 피드백을 요청한다', (tester) async {
    final service = _RoomService();
    final provider = _RoomProvider(service)
      ..roomCode = 'FIRST'
      ..players = [
        for (var index = 0; index < 7; index++)
          RoomPlayer(
            uid: 'player-$index',
            nickname: '친구$index',
            characterId: 'burger',
            seatIndex: index,
            isConnected: true,
            role: 'player',
            status: 'active',
            penaltyAttemptCount: 0,
          ),
      ];
    var insufficientFeedback = 0;
    var tooManyFeedback = 0;
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(
                launchTabletGame(
                  context: context,
                  game: _game,
                  provider: provider,
                  ensureSelection: () async => true,
                  isCurrent: () => context.mounted,
                  onLaunched: () {},
                  onInsufficientPlayers: () => insufficientFeedback += 1,
                  onTooManyPlayers: () => tooManyFeedback += 1,
                ),
              ),
              child: const Text('시작'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('시작'));
    await tester.pump();

    expect(tooManyFeedback, 1);
    expect(insufficientFeedback, 0);
    expect(service.commands, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('인원 초과 피드백은 버튼에서 부드럽게 나타났다가 원래 상태로 돌아온다', (tester) async {
    final provider = _RoomProvider(_RoomService())
      ..roomCode = 'ABCDE'
      ..players = _players;
    var feedback = 0;
    addTearDown(provider.dispose);
    Future<void> pumpPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 372,
            child: TabletRoomPanel(
              provider: provider,
              tooManyPlayersFeedback: feedback,
              onStart: () {},
            ),
          ),
        ),
      ),
    );

    await pumpPanel();
    final button = find.byKey(const Key('room-start-button'));
    final position = tester.getTopLeft(button);
    feedback += 1;
    await pumpPanel();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.byKey(const Key('room-start-too-many-gradient')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('room-start-too-many-label')), findsOneWidget);
    expect(find.text('인원 초과'), findsOneWidget);
    expect(find.text('인원 부족'), findsNothing);
    expect(tester.getTopLeft(button), position);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('room-start-too-many-gradient')), findsNothing);
    expect(find.byKey(const Key('room-start-too-many-label')), findsNothing);
    expect(tester.getTopLeft(button), position);
  });

  testWidgets('인원 부족 피드백은 버튼에서 부드럽게 나타났다가 원래 상태로 돌아온다', (tester) async {
    final provider = _RoomProvider(_RoomService())
      ..roomCode = 'ABCDE'
      ..players = _players;
    var feedback = 0;
    addTearDown(provider.dispose);
    Future<void> pumpPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 372,
            child: TabletRoomPanel(
              provider: provider,
              insufficientPlayersFeedback: feedback,
              onStart: () {},
            ),
          ),
        ),
      ),
    );

    await pumpPanel();
    final button = find.byKey(const Key('room-start-button'));
    final position = tester.getTopLeft(button);
    feedback += 1;
    await pumpPanel();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.byKey(const Key('room-start-insufficient-gradient')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('room-start-insufficient-label')),
      findsOneWidget,
    );
    expect(find.text('인원 부족'), findsOneWidget);
    expect(tester.getTopLeft(button), position);

    await tester.pump(const Duration(milliseconds: 1000));
    expect(
      find.byKey(const Key('room-start-insufficient-gradient')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('room-start-insufficient-label')),
      findsNothing,
    );
    expect(tester.getTopLeft(button), position);
  });

  test('책 전환은 진입과 대기실 복귀에 같은 시간을 사용한다', () {
    final route = BookOpenRoute<void>(
      origin: const Rect.fromLTWH(100, 100, 180, 240),
      builder: (_) => const SizedBox.shrink(),
    );
    expect(route.transitionDuration, bookOpenTransitionDuration);
    expect(route.reverseTransitionDuration, route.transitionDuration);
  });

  test('책 전환은 선택 위치의 비율을 유지하며 화면 중앙으로 모인다', () {
    const viewport = Size(1280, 800);
    const origin = Rect.fromLTWH(180, 210, 210, 280);

    final centered = centeredBookRect(viewport, origin);

    expect(centered.center, const Offset(640, 400));
    expect(centered.width / centered.height, origin.width / origin.height);
    expect(centered.width, greaterThan(origin.width));
    expect(centered.height, lessThanOrEqualTo(viewport.height * 0.48));
  });

  testWidgets('책이 중앙에 모인 뒤 자리 배치 화면이 책 주변에서 커진다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const origin = Rect.fromLTWH(150, 220, 210, 280);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              BookOpenRoute<void>(
                origin: origin,
                cover: const ColoredBox(color: Colors.purple),
                builder: (_) => const ColoredBox(color: Colors.green),
              ),
            ),
            child: const Text('전환'),
          ),
        ),
      ),
    );
    final viewport = MediaQuery.sizeOf(tester.element(find.text('전환')));

    await tester.tap(find.text('전환'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 310));

    final cover = tester.getRect(
      find.byKey(const Key('book-transition-cover')),
    );
    final firstReveal = tester.getRect(
      find.byKey(const Key('book-screen-reveal')),
    );
    expect((cover.center - viewport.center(Offset.zero)).distance, lessThan(2));

    await tester.pump(const Duration(milliseconds: 180));
    final secondReveal = tester.getRect(
      find.byKey(const Key('book-screen-reveal')),
    );
    expect(secondReveal.width, greaterThan(firstReveal.width));
    expect(secondReveal.height, greaterThan(firstReveal.height));
  });

  testWidgets('준비 화면 뒤로가기는 처리 중에도 회전 로딩으로 바뀌지 않는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameSetupBackButton(onPressed: () {}, isBusy: true),
        ),
      ),
    );
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byType(MosiLoadingDots), findsNothing);
  });

  testWidgets('자리 대기 단절은 공통 상태 띠만 표시하고 화면을 막지 않는다', (tester) async {
    final provider = _RoomProvider(_RoomService())
      ..roomCode = 'ABCDE'
      ..roomStatus = 'seating'
      ..controllerPresenceState = ControllerPresenceState.reconnecting;
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LobbyReconnectGuard(
            provider: provider,
            child: const Text('자리 배치 대기'),
          ),
        ),
      ),
    );
    expect(find.text('태블릿 연결을 기다리는 중…'), findsOneWidget);
    expect(find.byKey(const Key('lobby-reconnect-barrier')), findsNothing);
    expect(find.text('자리 배치 대기'), findsOneWidget);
    provider.controllerPresenceState = ControllerPresenceState.connected;
    provider.notifyListeners();
    await tester.pump();
    expect(find.text('태블릿 연결을 기다리는 중…'), findsNothing);
    expect(find.text('자리 배치 대기'), findsOneWidget);
    provider.controllerPresenceState = ControllerPresenceState.reconnecting;
    provider.connected = false;
    provider.notifyListeners();
    await tester.pump();
    expect(find.text('태블릿 연결을 기다리는 중…'), findsNothing);
  });
}

class _RoomProvider extends RoomProvider {
  _RoomProvider(_RoomService service, {GameCatalog? gameCatalog})
    : super(
        service: service,
        gameService: _GameService(),
        gameCatalog: gameCatalog ?? _Catalog(),
      );
  bool connected = true;
  @override
  bool get isServerConnected => connected;
}

class _RoomService implements RoomService {
  @override
  Future<RoomSessionIdentity> roomIdentity(String code) async =>
      RoomSessionIdentity(
        uid: 'controller',
        role: 'controller',
        roomCode: code,
        roomInstanceId: 'instance',
        connectionId: 'connection',
        connectionSeq: 1,
      );

  final commands = <String>[];
  Completer<void>? selectionWait;
  Completer<void>? clearWait;
  @override
  Future<void> selectGame({required String roomCode, String? gameId}) async {
    commands.add('$roomCode:$gameId');
    if (gameId != null) {
      await selectionWait?.future;
    } else {
      await clearWait?.future;
    }
  }

  @override
  Future<List<RoomPlayer>> beginPlayerSeating(String roomCode) async {
    commands.add('$roomCode:seating');
    return _players;
  }

  @override
  Stream<Map<String, int>> watchSeatSignals(String roomCode) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GameService implements GameService {
  @override
  Future<List<GameInfo>> fetchGames() async => [_game, _other];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PendingGroupGames extends _GameService {
  final result = Completer<List<GameInfo>>();

  @override
  Future<List<GameInfo>> fetchGroupGames(
    List<String> uids, {
    required String roomCode,
    required String roomInstanceId,
  }) => result.future;
}

class _Catalog implements GameCatalog {
  @override
  Iterable<TemplateGame> get games => [const _TestGame()];
  @override
  TemplateGame? find(String id) =>
      id == 'liars_poker' ? const _TestGame() : null;
}

class _TestGame extends TemplateGame {
  const _TestGame();
  @override
  String get id => 'liars_poker';
  @override
  Widget? buildStartSetupScreen({
    required PlayerLayoutModel layout,
    required Future<bool> Function(
      PlayerLayoutModel, {
      Map<String, Object?>? options,
    })
    onPrepare,
    required void Function(PlayerLayoutModel) onComplete,
    required Future<bool> Function() onCancel,
  }) => Builder(
    builder: (context) => Scaffold(
      body: Column(
        children: [
          const Text('자리 배치'),
          TextButton(
            key: const Key('test-setup-return'),
            onPressed: () => unawaited(() async {
              if (await onCancel() && context.mounted) {
                Navigator.of(context).pop();
              }
            }()),
            child: const Text('대기실'),
          ),
        ],
      ),
    ),
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
