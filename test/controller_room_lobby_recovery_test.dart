import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/firebase_bootstrap.dart';
import 'package:project00/games/game_registry.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/controller_presence.dart';
import 'package:project00/platform/home/room/services/room_service.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
import 'package:project00/platform/home/tablet/screens/tablet_home.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_connector.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_host.dart';
import 'package:project00/platform/widgets/app_startup_surface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 태블릿 로비 위쪽에 보이는 방 코드입니다. 글자마다 칸이 나뉘어 있어 이어서 읽습니다.
String _shownRoomCode(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('lobby-room-code')),
        matching: find.byType(Text),
      ),
    )
    .map((letter) => letter.data)
    .join();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(MockFirebaseApp());
  setUpAll(() async {
    await Firebase.initializeApp();
    if (FirebaseBackend.isTest) await initializeFirebaseBackend();
  });
  late _Service service;
  late RoomProvider provider;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ControllerRoomSessionStore.instance.clear();
    await ControllerRoomSessionStore.instance.save(
      roomCode: 'ABCDE',
      sessionId: 'controller-session',
    );
    service = _Service();
    provider = RoomProvider(
      service: service,
      gameService: _Games(),
      currentUidReader: () => 'tablet',
    );
  });
  tearDown(() async {
    provider.dispose();
    await service.players.close();
    await service.connection.close();
    await service.gameStatus.close();
    await ControllerRoomSessionStore.instance.clear();
  });

  Future<void> pumpWaitingRoomReturnPrompt(WidgetTester tester) async {
    service
      ..failRestore = false
      ..waitingRoom = true;
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: const EmptyGameCatalog(),
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    for (
      var attempt = 0;
      attempt < 20 &&
          find
              .byKey(const ValueKey('session-return-decline'))
              .evaluate()
              .isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  test('saved controller room is restored before a new allocation', () async {
    service.failRestore = false;
    await provider.createRoom();
    expect(service.restores, 1);
    expect(service.creates, 0);
    expect(provider.roomCode, 'ABCDE');
  });

  testWidgets('태블릿 시작은 진행 중 게임을 묻지 않고 자동으로 연다', (tester) async {
    service
      ..failRestore = false
      ..activeGame = true;
    provider.selectedGameId = 'unknown-game';
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: const EmptyGameCatalog(),
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
        ),
      ),
    );
    // ControllerRoomSessionStore/SharedPreferences는 FakeAsync 바깥 zone에서
    // 초기화되므로 복원 Future가 실제 event loop에서 완료될 시간을 줍니다.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    for (
      var attempt = 0;
      attempt < 20 && find.byType(AppStartupSurface).evaluate().isNotEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.text('진행 중인 게임이 있어요'), findsNothing);
    expect(find.text('게임으로 돌아가기'), findsNothing);
    expect(find.text('기존 방 종료'), findsNothing);
    expect(find.byType(AppStartupSurface), findsNothing);
    expect(find.byType(NewGuiTabletLobby), findsOneWidget);
    // 복구가 끝나면 로비 상단의 이용 설명 버튼을 볼 수 있습니다.
    expect(find.byKey(const ValueKey('lobby-menu-how')), findsOneWidget);
  });

  testWidgets('새 태블릿 방은 로비 진입 전에 자동으로 만든다', (tester) async {
    await tester.runAsync(ControllerRoomSessionStore.instance.clear);
    service
      ..failRestore = false
      ..restoreNull = true
      ..createGate = Completer<void>();
    var readyCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: const EmptyGameCatalog(),
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
          onInitialViewReady: () => readyCalls++,
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 20));
    expect(service.creates, 1);
    expect(readyCalls, 0);
    expect(find.byType(AppStartupSurface), findsOneWidget);
    service.createGate!.complete();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();
    expect(service.creates, 1);
    expect(provider.roomCode, 'NEW12');
    expect(find.byType(AppStartupSurface), findsNothing);
    expect(find.byType(NewGuiTabletLobby), findsOneWidget);
    expect(_shownRoomCode(tester), 'NEW12');
    expect(readyCalls, 1);
  });

  testWidgets('설명 보기의 전체 설명은 참가자가 있을 때 방에 그 게임을 선택하고 연다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 로비의 공지 구독은 이 테스트와 무관하므로 응답을 기다리는 상태로 둡니다.
    const announcements =
        'dev.flutter.pigeon.cloud_firestore_platform_interface.'
        'FirebaseFirestoreHostApi.querySnapshot';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      announcements,
      (_) => Completer<ByteData?>().future,
    );
    addTearDown(() => messenger.setMockMessageHandler(announcements, null));
    await tester.runAsync(ControllerRoomSessionStore.instance.clear);
    service
      ..failRestore = false
      ..restoreNull = true;
    provider.dispose();
    provider = RoomProvider(
      service: service,
      gameService: _Games(),
      gameCatalog: const GameRegistry(),
      currentUidReader: () => 'tablet',
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TabletHome(
            gameCatalog: const GameRegistry(),
            roomProvider: provider,
            gameProvider: _GameProvider(),
            storeProvider: _GameProvider(scope: GameListScope.store),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    Future<void> settle() async {
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle();
    provider
      ..groupGames = [
        GameInfo.fromJson({'id': 'liars_poker', 'name': '라이어스 포커'}),
      ]
      ..groupGamesLoadStatus = RoomDataLoadStatus.loaded
      ..notifyListeners();
    await settle();
    await tester.tap(find.byKey(const ValueKey('lobby-see-info')));
    await settle();

    final button = find.byKey(const ValueKey('lobby-detail-tutorial'));
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(service.selectedGames, isEmpty);
    expect(find.text(TabletLobbyText.guideNeedsPlayers), findsOneWidget);

    provider
      ..players = const [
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
      ]
      ..notifyListeners();
    service.connection.add(true);
    await settle();
    // Firebase 채널 응답은 실제 event loop에서 돌아옵니다.
    Future<void> tapGuide() async {
      await tester.tap(button);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    await tapGuide();
    expect(service.selectedGames, ['NEW12:liars_poker']);
    // 테스트에는 실시간 DB가 없어 열기는 실패합니다. 멈추지 않고 이유를 알린 뒤
    // 다시 누를 수 있어야 합니다.
    expect(find.text(TabletLobbyText.guideFailed), findsOneWidget);
    await tapGuide();
    expect(service.selectedGames, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('기존 방 종료는 새 방을 만든 뒤 새 초대 코드를 바로 보여 준다', (tester) async {
    provider.dispose();
    final replacementProvider = _ReplacementRoomProvider(service: service)
      ..createGate = Completer<void>();
    provider = replacementProvider;
    await pumpWaitingRoomReturnPrompt(tester);

    expect(find.text('기존 방 종료'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-return-decline')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();

    expect(service.closedCodes, ['ABCDE']);
    expect(replacementProvider.createCalls, 1);
    expect(find.text('기존 방 종료'), findsOneWidget);

    replacementProvider.createGate!.complete();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 20));

    expect(provider.roomCode, 'NEW12');
    expect(_shownRoomCode(tester), 'NEW12');
    expect(find.text('기존 방 종료'), findsNothing);
    // 새 방 화면이 소유한 heartbeat·상태 구독을 실제 화면 이탈처럼 정리합니다.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('기존 방 종료 실패 시 새 방을 만들지 않고 선택 화면을 유지한다', (tester) async {
    provider.dispose();
    final replacementProvider = _ReplacementRoomProvider(service: service);
    provider = replacementProvider;
    service.failClose = true;
    await pumpWaitingRoomReturnPrompt(tester);

    await tester.tap(find.byKey(const ValueKey('session-return-decline')));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();

    expect(service.closedCodes, ['ABCDE']);
    expect(replacementProvider.createCalls, 0);
    expect(provider.roomCode, 'ABCDE');
    expect(find.text('기존 방 종료'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('태블릿은 진행 중 게임 복귀가 확정되기 전 공지 로비를 열지 않는다', (tester) async {
    service
      ..failRestore = false
      ..activeGame = true;
    provider.selectedGameId = 'known-game';
    final catalog = _MutableCatalog();
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: catalog,
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.byType(AppStartupSurface), findsOneWidget);
    expect(find.byType(PlatformAnnouncementHost), findsNothing);

    // 복귀 대상 게임을 이 앱에서 열 수 없게 되면 로비 잔류가 확정되고 그때
    // 공지 호스트를 처음 만듭니다.
    catalog.available = false;
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(AppStartupSurface), findsNothing);
    expect(find.byType(PlatformAnnouncementHost), findsOneWidget);
  });

  testWidgets('복원한 게임 화면이 열린 뒤 시작 로고를 한 번만 걷는다', (tester) async {
    service
      ..failRestore = false
      ..activeGame = true;
    provider.selectedGameId = 'known-game';
    var readyCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: _MutableCatalog(),
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
          onInitialViewReady: () => readyCalls++,
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 20));

    // 참가자를 아직 받지 못해 게임을 열 수 없는 동안에는 로고를 유지합니다.
    expect(find.byKey(_KnownGame.screenKey), findsNothing);
    expect(readyCalls, 0);

    provider
      ..players = [
        RoomPlayer.fromJson({'nickname': '친구1', 'seatIndex': 0}, key: 'one'),
      ]
      ..notifyListeners();
    for (
      var attempt = 0;
      attempt < 20 && find.byKey(_KnownGame.screenKey).evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    // 게임 화면이 들어오는 중에는 아직 걷지 않습니다.
    expect(find.byKey(_KnownGame.screenKey), findsOneWidget);
    expect(readyCalls, 0);

    await tester.pump(MosiTransitions.enter);
    await tester.pump();
    expect(readyCalls, 1);
    expect(find.byType(PlatformAnnouncementHost), findsNothing);

    // 게임을 마치고 로비로 돌아와도 준비 신호를 다시 보내지 않습니다.
    Navigator.of(tester.element(find.byKey(_KnownGame.screenKey))).pop();
    await tester.pump();
    await tester.pump(MosiTransitions.exit);
    for (
      var attempt = 0;
      attempt < 20 && find.byType(NewGuiTabletLobby).evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byKey(_KnownGame.screenKey), findsNothing);
    expect(find.byType(NewGuiTabletLobby), findsOneWidget);
    expect(readyCalls, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('foreground recovery reopens the tablet game status stream', (
    tester,
  ) async {
    provider.dispose();
    provider = _ForegroundRoomProvider(
      service: service,
      gameService: _Games(),
      currentUidReader: () => 'tablet',
    );
    service.failRestore = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TabletHome(
          gameCatalog: const EmptyGameCatalog(),
          roomProvider: provider,
          gameProvider: _GameProvider(),
          storeProvider: _GameProvider(scope: GameListScope.store),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      service.gameStatus.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump(const Duration(milliseconds: 20));
    final initialWatches = service.gameStatusWatchCalls;
    expect(initialWatches, greaterThan(0));

    (provider as _ForegroundRoomProvider).completeForegroundRecovery();
    await tester.pump();
    expect(service.gameStatusWatchCalls, initialWatches + 1);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  test(
    'same-account player removal preserves controller room and session',
    () async {
      service.failRestore = false;
      await provider.restoreControllerRoom();
      service.connection.add(true);
      service.players.add([
        RoomPlayer.fromJson({'nickname': 'same-account'}, key: 'tablet'),
      ]);
      await Future<void>.delayed(Duration.zero);
      await provider.removePlayer('tablet');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(provider.roomCode, 'ABCDE');
      expect(provider.wasKicked, false);
      expect(service.playerReads, 0);
      expect(service.closedCodes, isEmpty);
      expect(ControllerRoomSessionStore.instance.roomCode, 'ABCDE');
      await provider.createRoom();
      expect(service.creates, 0);
    },
  );

  test(
    'player role still exits when its participant node is removed',
    () async {
      await ControllerRoomSessionStore.instance.clear();
      provider.roomCode = 'ABCDE';
      provider.listenRoom();
      service.connection.add(true);
      service.players.add([
        RoomPlayer.fromJson({'nickname': 'phone'}, key: 'tablet'),
      ]);
      await Future<void>.delayed(Duration.zero);
      service.players.add([]);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(service.playerReads, 1);
      expect(provider.wasKicked, true);
      expect(provider.roomCode, isNull);
    },
  );

  test('late player removal cannot clear a restored controller', () async {
    service.failRestore = false;
    service.playerReadGate = Completer<bool>();
    provider.roomCode = 'ABCDE';
    provider.listenRoom();
    service.connection.add(true);
    service.players.add([
      RoomPlayer.fromJson({'nickname': 'phone'}, key: 'tablet'),
    ]);
    await Future<void>.delayed(Duration.zero);
    service.players.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(service.playerReads, 1);
    provider.clearRoom();
    await provider.restoreControllerRoom();
    service.playerReadGate!.complete(false);
    await Future<void>.delayed(Duration.zero);
    expect(provider.roomCode, 'ABCDE');
    expect(provider.wasKicked, false);
  });

  test(
    'initial restore blocks allocation; failed restore retries the existing room',
    () async {
      service.gate = Completer<String?>();
      final restore = provider.restoreControllerRoom();
      await provider.createRoom();
      expect(service.creates, 0);
      expect(provider.isLoading, true);
      service.gate!.completeError(
        FirebaseFunctionsException(code: 'internal', message: 'server error'),
      );
      await restore;
      expect(provider.isLoading, false);
      expect(provider.errorMessage, isNotNull);
      expect(ControllerRoomSessionStore.instance.roomCode, 'ABCDE');

      service.gate = null;
      service.failRestore = false;
      await provider.createRoom();
      expect(service.restores, 2);
      expect(service.creates, 0);
      expect(provider.roomCode, 'ABCDE');
      expect(provider.errorMessage, isNull);
    },
  );

  testWidgets(
    'failed restore offers retry and close; confirmed close allows a new invite',
    (tester) async {
      // Shared stores were initialized outside FakeAsync; use their owning zone.
      await tester.runAsync(provider.restoreControllerRoom);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 310,
              height: 800,
              child: TabletRoomPanel(provider: provider),
            ),
          ),
        ),
      );
      expect(find.text('초대하기'), findsNothing);
      expect(find.text('다시 시도'), findsOneWidget);
      expect(find.byKey(const Key('close-unrestored-room')), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('close-unrestored-room')));
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();
      expect(service.closedCodes, ['ABCDE']);
      expect(ControllerRoomSessionStore.instance.roomCode, isNull);
      expect(provider.errorMessage, isNull);
      expect(find.text('초대하기'), findsOneWidget);
      await tester.tap(find.text('초대하기'));
      await tester.pumpAndSettle();
      expect(service.creates, 1);
      expect(provider.roomCode, 'NEW12');
    },
  );

  test(
    'unconfirmed close preserves the stored room and cannot allocate a new room',
    () async {
      await provider.restoreControllerRoom();
      service.failClose = true;
      await provider.closeRoom();
      expect(ControllerRoomSessionStore.instance.roomCode, 'ABCDE');
      await provider.createRoom();
      expect(service.creates, 0);
      expect(provider.roomCode, isNull);
      expect(service.restores, 2);
    },
  );
}

class _Service implements RoomService {
  int restores = 0, creates = 0;
  int playerReads = 0;
  Completer<bool>? playerReadGate;
  final players = StreamController<List<RoomPlayer>>.broadcast();
  final connection = StreamController<bool>.broadcast();
  final gameStatus = StreamController<String?>.broadcast();
  int gameStatusWatchCalls = 0;
  bool activeGame = false;
  bool waitingRoom = false;
  bool restoreNull = false;
  bool failRestore = true, failClose = false;
  Completer<String?>? gate;
  Completer<void>? createGate;
  final closedCodes = <String>[];
  final selectedGames = <String>[];
  @override
  Future<void> selectGame({required String roomCode, String? gameId}) async {
    selectedGames.add('$roomCode:$gameId');
  }

  @override
  Future<String?> restoreControllerRoom() async {
    restores++;
    if (gate != null) return gate!.future;
    if (failRestore) {
      throw FirebaseFunctionsException(
        code: 'internal',
        message: 'server error',
      );
    }
    return restoreNull ? null : 'ABCDE';
  }

  @override
  Future<String> createRoom({String? operationId}) async {
    creates++;
    if (createGate != null) await createGate!.future;
    return 'NEW12';
  }

  @override
  Future<void> closeControllerRoom(String code) async {
    closedCodes.add(code);
    if (failClose) {
      throw FirebaseFunctionsException(
        code: 'internal',
        message: 'server error',
      );
    }
    await ControllerRoomSessionStore.instance.clear(onlyRoomCode: code);
  }

  @override
  Stream<bool> watchServerConnection() => connection.stream;
  @override
  Stream<DatabaseEvent> watchRoom(String code) => const Stream.empty();
  @override
  Stream<List<RoomPlayer>> watchRoomPlayers(
    String code, {
    bool observeCurrent = false,
    String? ownUid,
  }) => players.stream;
  @override
  Future<void> removePlayer(String code, String uid) async {
    players.add([]);
  }

  @override
  Future<bool> roomExists(String code) async => true;
  @override
  Future<bool> hasActivePlayerNode(String code) async {
    playerReads++;
    return playerReadGate?.future ?? false;
  }

  @override
  Stream<String?> watchRoomStatus(String code) => const Stream.empty();
  @override
  Stream<String?> watchGameStatus(String code) {
    gameStatusWatchCalls++;
    if (activeGame) return Stream<String?>.value('playing');
    if (waitingRoom) return Stream<String?>.value('waiting');
    return gameStatus.stream;
  }

  @override
  Stream<ControllerPresence> watchControllerPresence(String code) =>
      const Stream.empty();
  @override
  Stream<bool> watchRoomExists(String code) => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReplacementRoomProvider extends RoomProvider {
  _ReplacementRoomProvider({required _Service service})
    : _replacementService = service,
      super(
        service: service,
        gameService: _Games(),
        currentUidReader: () => 'tablet',
      );

  final _Service _replacementService;
  int createCalls = 0;
  Completer<void>? createGate;

  @override
  Future<void> restoreControllerRoom() async {
    roomCode = 'ABCDE';
    errorMessage = null;
    notifyListeners();
  }

  @override
  Future<void> closeControllerRoom() async {
    final code = roomCode;
    if (code == null) return;
    _replacementService.closedCodes.add(code);
    if (_replacementService.failClose) return;
    roomCode = null;
    players = [];
    errorMessage = null;
    notifyListeners();
  }

  @override
  Future<void> createRoom() async {
    createCalls++;
    if (createGate != null) await createGate!.future;
    roomCode = 'NEW12';
    errorMessage = null;
    notifyListeners();
  }
}

class _Games implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MutableCatalog implements GameCatalog {
  bool available = true;

  @override
  Iterable<TemplateGame> get games =>
      available ? const <TemplateGame>[_KnownGame()] : const <TemplateGame>[];

  @override
  TemplateGame? find(String id) => available ? const _KnownGame() : null;
}

class _KnownGame implements TemplateGame {
  const _KnownGame();

  static const screenKey = ValueKey('known-game-tablet');

  @override
  String get id => 'known-game';

  @override
  int get requiredAssetVersion => 0;

  @override
  Widget buildTabletScreen({
    required PlayerLayoutModel playerLayout,
    required GameRoomContext provider,
    required String roomCode,
  }) => const SizedBox.expand(key: screenKey);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ForegroundRoomProvider extends RoomProvider {
  _ForegroundRoomProvider({
    required super.service,
    required super.gameService,
    required super.currentUidReader,
  });

  int _revision = 0;

  @override
  int get foregroundRefreshRevision => _revision;

  void completeForegroundRecovery() {
    _revision++;
    notifyListeners();
  }
}

class _GameProvider extends ChangeNotifier implements GameProvider {
  _GameProvider({this.scope = GameListScope.library});

  @override
  final GameListScope scope;
  @override
  final List<GameInfo> games = <GameInfo>[];
  @override
  bool isLoading = false;
  @override
  String? errorMessage;
  @override
  Future<void> fetchGames() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
