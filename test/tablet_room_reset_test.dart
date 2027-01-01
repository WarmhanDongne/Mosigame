import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/controller_presence.dart';
import 'package:project00/platform/home/room/services/room_service.dart';

void main() {
  group('RoomProvider room command guard', () {
    test('초기화 연타는 현재 방을 한 번만 닫는다', () async {
      final closeCompleter = Completer<void>();
      final service = _FakeRoomService(closeCompleter: closeCompleter);
      final provider = _provider(service)..roomCode = 'ABCDE';

      final first = provider.closeRoom();
      final second = provider.closeRoom();

      expect(service.closeCalls, 1);
      expect(provider.isLoading, isTrue);

      closeCompleter.complete();
      await Future.wait([first, second]);

      expect(service.closeCalls, 1);
      expect(provider.roomCode, isNull);
      expect(provider.isLoading, isFalse);
      provider.dispose();
    });

    test('게임 선택 저장은 방 로딩을 켜지 않고 뒤따른 초기화를 순서대로 실행한다', () async {
      final selectionCompleter = Completer<void>();
      final closeCompleter = Completer<void>();
      final service = _FakeRoomService(
        selectionCompleter: selectionCompleter,
        closeCompleter: closeCompleter,
      );
      final provider = _provider(service)..roomCode = 'ABCDE';

      final selection = provider.selectGame('russian_roulette');
      await Future<void>.delayed(Duration.zero);

      expect(provider.isSelectingGame, isTrue);
      expect(provider.isLoading, isFalse);
      expect(service.selectCalls, 1);

      final reset = provider.closeRoom();
      await Future<void>.delayed(Duration.zero);

      expect(provider.isLoading, isTrue);
      expect(service.closeCalls, 0);

      selectionCompleter.complete();
      expect(await selection, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(service.closeCalls, 1);

      closeCompleter.complete();
      await reset;
      expect(provider.roomCode, isNull);
      provider.dispose();
    });

    // [room create test]
    test('방이 있는 동안에는 새 초대 코드를 만들지 않는다', () async {
      final service = _FakeRoomService();
      final provider = _provider(service)..roomCode = 'ABCDE';

      await provider.createRoom();

      expect(service.createCalls, 0);
      expect(service.closeCalls, 0);
      expect(provider.roomCode, 'ABCDE');
      provider.dispose();
    });

    test('방 생성 재시도는 같은 작업 ID를 재사용한다', () async {
      final service = _FakeRoomService(failFirstCreate: true);
      final provider = _provider(service);

      await provider.createRoom();
      expect(provider.roomCode, isNull);
      await provider.createRoom();

      expect(service.createOperationIds, hasLength(2));
      expect(service.createOperationIds[0], isNotNull);
      expect(service.createOperationIds[1], service.createOperationIds[0]);
      expect(provider.roomCode, 'NEW12');
      provider.dispose();
    });

    //[delete wrong room]
    test('이전 방의 늦은 정리 요청은 현재 방을 지우지 않는다', () {
      final provider = _provider(_FakeRoomService())..roomCode = 'NEW12';

      provider.clearRoom(expectedRoomCode: 'OLD12');

      expect(provider.roomCode, 'NEW12');
      provider.dispose();
    });
  });
}

RoomProvider _provider(_FakeRoomService service) =>
    RoomProvider(service: service, gameService: _FakeGameService());

class _FakeRoomService implements RoomService {
  _FakeRoomService({
    this.closeCompleter,
    this.selectionCompleter,
    this.failFirstCreate = false,
  });

  final Completer<void>? closeCompleter;
  final Completer<void>? selectionCompleter;
  final bool failFirstCreate;
  int closeCalls = 0;
  int selectCalls = 0;
  int removeCalls = 0;
  int createCalls = 0;
  final List<String?> createOperationIds = [];

  @override
  Future<void> closeControllerRoom(String roomCode) {
    closeCalls += 1;
    return closeCompleter?.future ?? Future<void>.value();
  }

  @override
  Future<void> selectGame({required String roomCode, String? gameId}) {
    selectCalls += 1;
    return selectionCompleter?.future ?? Future<void>.value();
  }

  @override
  Future<String> createRoom({String? operationId}) async {
    createCalls += 1;
    createOperationIds.add(operationId);
    if (failFirstCreate && createCalls == 1) {
      throw StateError('response lost');
    }
    return 'NEW12';
  }

  @override
  Future<void> removePlayer(String roomCode, String userUid) {
    removeCalls += 1;
    return Future<void>.value();
  }

  @override
  Stream<DatabaseEvent> watchRoom(String roomCode) => const Stream.empty();

  @override
  Stream<List<RoomPlayer>> watchRoomPlayers(
    String roomCode, {
    bool observeCurrent = false,
    String? ownUid,
  }) => const Stream.empty();

  @override
  Stream<String?> watchRoomStatus(String roomCode) => const Stream.empty();

  @override
  Stream<ControllerPresence> watchControllerPresence(String roomCode) =>
      const Stream.empty();

  @override
  Stream<bool> watchRoomExists(String roomCode) => const Stream.empty();

  @override
  Stream<bool> watchServerConnection() => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGameService implements GameService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
