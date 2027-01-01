import 'dart:async';

// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_guide_sheet.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';

import 'support/firebase_test_bootstrap.dart';

/// 태블릿이 게임을 바꿔도 휴대폰의 설명 창이 닫혔다 열리지 않는지 확인합니다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FirebaseTestCore());
  setUpAll(initializeFirebaseAppsForTest);

  late _Views views;

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    views = _Views();
    final provider = _Provider()
      ..groupGames = <GameInfo>[_game('final_call'), _game('liars_poker')];
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: NewGuiPhoneRoomWait(
          provider: provider,
          myUid: 'me',
          onLeave: (_) {},
          views: views,
        ),
      ),
    );
    views.show('final_call', detail: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_sheet(tester).game.id, 'final_call');
  }

  testWidgets('다른 게임으로 넘어가는 동안 창이 그대로 있고 내용만 바뀐다', (tester) async {
    await open(tester);
    final sheet = tester.element(find.byType(PhoneGameGuideSheet));
    final top = tester.getTopLeft(_done).dy;

    // 태블릿은 앞 게임을 닫고, 옆 게임으로 넘긴 뒤, 새 게임을 엽니다.
    for (final next in <String>['final_call', 'liars_poker']) {
      views.show(next);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        expect(_sheet(tester).game.id, next);
        expect(tester.getTopLeft(_done).dy, top);
      }
    }
    views.show('liars_poker', detail: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_sheet(tester).game.id, 'liars_poker');
    expect(tester.element(find.byType(PhoneGameGuideSheet)), sheet);

    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(PhoneGameGuideSheet), findsOneWidget);
  });

  testWidgets('직접 닫은 창은 태블릿이 게임을 바꿔도 다시 올라오지 않는다', (tester) async {
    await open(tester);
    await tester.tap(_done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    views.show('liars_poker', detail: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PhoneGameGuideSheet), findsNothing);

    // 태블릿이 설명을 닫았다가 새로 열면 다시 보여 줍니다.
    views.show('liars_poker');
    views.show('final_call', detail: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_sheet(tester).game.id, 'final_call');
  });

  testWidgets('모르는 게임을 읽는 동안에는 앞 게임을 보여 준다', (tester) async {
    await open(tester);
    views.show('store_only', detail: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(_sheet(tester).game.id, 'final_call');
  });

  testWidgets('태블릿이 설명을 닫아도 직접 닫기 전까지 남아 있다', (tester) async {
    await open(tester);
    views.show('final_call');
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 600));
    expect(_sheet(tester).game.id, 'final_call');
  });

  testWidgets('태블릿이 상점으로 가면 잠시 뒤 닫힌다', (tester) async {
    await open(tester);
    views.show('liars_poker', store: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(PhoneGameGuideSheet), findsNothing);
  });
}

final Finder _done = find.byKey(const ValueKey('phone-game-guide-done'));

PhoneGameGuideSheet _sheet(WidgetTester tester) =>
    tester.widget(find.byType(PhoneGameGuideSheet));

GameInfo _game(String id) => GameInfo.fromJson(<String, dynamic>{
  'id': id,
  'name': id,
  'description': id,
  'enabled': true,
  'minPlayers': 2,
  'maxPlayers': 6,
  'playTime': 10,
});

class _Views extends RoomViewService {
  final StreamController<RoomGameView?> _stream =
      StreamController<RoomGameView?>(sync: true);

  void show(String gameId, {bool detail = false, bool store = false}) =>
      _stream.add(RoomGameView(gameId: gameId, detail: detail, store: store));

  @override
  Stream<RoomGameView?> watch(String roomCode) => _stream.stream;
}

class _Provider extends RoomProvider {
  _Provider() : super(gameCatalog: const EmptyGameCatalog());

  @override
  String? get roomCode => 'K7M2Q';
}
