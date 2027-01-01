import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/template_game.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_keeper.dart';

import 'support/firebase_test_bootstrap.dart';

/// 서버가 답하지 않아도 태블릿 로비가 빈 채로 멈추지 않는지 확인합니다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  late _Rooms rooms;
  late _Games games;
  late _Games store;
  late TabletLobbyKeeper keeper;

  void prepare() {
    rooms = _Rooms();
    games = _Games();
    store = _Games();
    keeper = TabletLobbyKeeper(rooms: rooms, games: games, store: store);
    addTearDown(() {
      keeper.dispose();
      rooms.dispose();
      games.dispose();
      store.dispose();
    });
  }

  testWidgets('시작하면 상점과 게임 목록을 한 번씩 읽는다', (tester) async {
    prepare();
    rooms.code = 'K7M2Q';
    keeper
      ..start()
      ..start();
    await tester.pump();
    expect((games.reads, store.reads), (1, 1));
    expect(keeper.trouble, TabletLobbyTrouble.none);
    await tester.pump(const Duration(minutes: 2));
    expect(rooms.creates, 0);
  });

  testWidgets('방을 못 만들면 간격을 늘려 다시 만들고, 되면 그친다', (tester) async {
    prepare();
    rooms.failures = 2;
    keeper.start();
    expect(keeper.trouble, TabletLobbyTrouble.none);
    await tester.pump(const Duration(seconds: 2));
    expect(rooms.creates, 1);
    expect(keeper.trouble, TabletLobbyTrouble.room);
    await tester.pump(const Duration(seconds: 3));
    expect(rooms.creates, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(rooms.creates, 2);
    await tester.pump(const Duration(seconds: 8));
    expect(rooms.creates, 3);
    expect(rooms.roomCode, isNotNull);
    expect(keeper.trouble, TabletLobbyTrouble.none);
    await tester.pump(const Duration(minutes: 2));
    expect(rooms.creates, 3);
  });

  testWidgets('게임 목록이 실패하면 다시 읽고, 누르면 바로 다시 한다', (tester) async {
    prepare();
    rooms
      ..code = 'K7M2Q'
      ..groupGamesLoadStatus = RoomDataLoadStatus.failure
      ..failures = 1;
    keeper.start();
    await tester.pump(const Duration(seconds: 2));
    expect(rooms.groupReads, 1);
    expect(keeper.trouble, TabletLobbyTrouble.games);
    await keeper.retryNow();
    expect(rooms.groupReads, 2);
    expect(keeper.trouble, TabletLobbyTrouble.none);
  });

  testWidgets('상점 목록만 실패하면 조용히 다시 읽는다', (tester) async {
    prepare();
    rooms.code = 'K7M2Q';
    store.failures = 1;
    keeper.start();
    await tester.pump();
    expect(store.reads, 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(store.reads, 2);
    expect(keeper.trouble, TabletLobbyTrouble.none);
  });
}

class _Rooms extends RoomProvider {
  _Rooms() : super(gameCatalog: const EmptyGameCatalog());

  String? code;
  int failures = 0;
  int creates = 0;
  int groupReads = 0;

  @override
  String? get roomCode => code;

  @override
  Future<void> createRoom() async {
    creates++;
    if (failures-- <= 0) code = 'K7M2Q';
    notifyListeners();
  }

  @override
  Future<void> retryGroupGames() async {
    groupReads++;
    if (failures-- <= 0) groupGamesLoadStatus = RoomDataLoadStatus.loaded;
    notifyListeners();
  }
}

class _Games extends GameProvider {
  _Games() : super(service: _NoService());

  int reads = 0;
  int failures = 0;

  @override
  Future<void> fetchGames() {
    reads++;
    errorMessage = failures-- > 0 ? '실패' : null;
    notifyListeners();
    return SynchronousFuture<void>(null);
  }
}

class _NoService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
