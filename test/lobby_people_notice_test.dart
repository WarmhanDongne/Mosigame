import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_people_notice.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';

const _asset = 'assets/images/characters/pawn.webp';

LobbyPlayerView _player(String name, {bool left = false, bool bday = false}) =>
    LobbyPlayerView(
      id: name,
      name: name,
      characterAsset: _asset,
      left: left,
      birthday: bday,
    );

/// 태블릿 로비가 들어오고 나간 사람을 알리는지 확인합니다.
void main() {
  Future<void> show(
    WidgetTester tester,
    List<LobbyPlayerView> players, {
    String room = 'K7M2Q',
  }) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ko'),
        home: Scaffold(
          body: TabletLobbyPrototype(
            games: const <LobbyGameView>[
              LobbyGameView(id: 'yut', name: '윷', players: '2–4', playTime: 10),
            ],
            storeGames: const <LobbyGameView>[],
            players: players,
            roomCode: room,
            startFromBoot: false,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    tester.takeException();
  }

  final notice = find.byKey(const ValueKey('lobby-people-notice'));

  testWidgets('들어오고 나간 사람을 이름으로 알리고 잠시 뒤 사라진다', (tester) async {
    await show(tester, [_player('현서')]);
    expect(notice, findsNothing);

    await show(tester, [_player('현서'), _player('서윤')]);
    expect(find.text('서윤 님이 들어왔어요'), findsOneWidget);
    await tester.pump(LobbyPeopleNotices.hold);
    await tester.pump(const Duration(milliseconds: 400));
    expect(notice, findsNothing);

    // 나간 사람은 목록에 left로 남아도 나갔다고 알립니다.
    await show(tester, [_player('현서', left: true), _player('서윤')]);
    expect(find.text('현서 님이 나갔어요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('생일인 사람과 다른 방으로 바뀔 때는 알리지 않는다', (tester) async {
    await show(tester, [_player('현서')]);
    await show(tester, [_player('현서'), _player('서윤', bday: true)]);
    expect(notice, findsNothing);
    await show(tester, [_player('도윤')], room: 'AB2C3');
    expect(notice, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('여럿이면 차례로 보여 주고 같은 사람은 마지막 소식만 남긴다', (tester) async {
    final notices = LobbyPeopleNotices();
    addTearDown(notices.dispose);
    notices
      ..add(LobbyPeopleNotice(_player('가'), joined: true))
      ..add(LobbyPeopleNotice(_player('나'), joined: true))
      ..add(LobbyPeopleNotice(_player('다'), joined: true))
      ..add(LobbyPeopleNotice(_player('나'), joined: false));
    expect(notices.current?.text, '가 님이 들어왔어요');
    await tester.pump(LobbyPeopleNotices.quick);
    expect(notices.current?.text, '다 님이 들어왔어요');
    await tester.pump(LobbyPeopleNotices.quick);
    expect(notices.current?.text, '나 님이 나갔어요');
    await tester.pump(LobbyPeopleNotices.hold);
    expect(notices.current, isNull);
  });
}
