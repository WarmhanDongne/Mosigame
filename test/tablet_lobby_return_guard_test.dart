import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';

// #365: 결과 화면에서 인원이 부족해져 서버가 방을 대기실로 되돌리면,
// 태블릿은 "인원 부족으로 로비로 이동합니다"를 1초 보여 준 뒤 게임 화면을 닫는다.

const _failureBanner = '요청을 처리하지 못했어요';

/// 테스트용 방 상태입니다. true면 서버가 대기실로 되돌린 상태입니다.
class _Room extends ValueNotifier<bool> {
  _Room({bool returned = false}) : super(returned);
}

Widget _game({bool failure = false}) => Scaffold(
  body: Column(
    children: [const Text('결과 화면'), if (failure) const Text(_failureBanner)],
  ),
);

/// [text]를 담은 게임 화면이 지금 보이는지입니다. 숨겨도 상태 유지를 위해
/// 트리에는 남으므로 [Visibility] 값으로 확인합니다.
bool _visible(WidgetTester tester, String text) => tester
    .widgetList<Visibility>(
      find.ancestor(of: find.text(text), matching: find.byType(Visibility)),
    )
    .every((visibility) => visibility.visible);

Future<void> _pumpGuard(
  WidgetTester tester,
  _Room room, {
  VoidCallback? onExit,
  bool failure = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: TabletLobbyReturnGuard(
        listenable: room,
        isReturnedToLobby: () => room.value,
        onExit: onExit,
        child: _game(failure: failure),
      ),
    ),
  );
}

void main() {
  testWidgets('방이 대기실로 바뀌면 안내를 1초 보여 준 뒤 닫는다', (tester) async {
    final room = _Room();
    var exits = 0;
    await _pumpGuard(tester, room, onExit: () => exits++);
    expect(find.text('결과 화면'), findsOneWidget);
    expect(
      find.text(GameFlowCopy.insufficientPlayersReturnToLobby),
      findsNothing,
    );

    room.value = true;
    await tester.pump();
    expect(
      find.text(GameFlowCopy.insufficientPlayersReturnToLobby),
      findsOneWidget,
    );
    expect(_visible(tester, '결과 화면'), isFalse, reason: '게임 화면은 숨긴다');

    await tester.pump(
      TabletLobbyReturnGuard.closeDelay - const Duration(milliseconds: 1),
    );
    expect(exits, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(exits, 1);

    // 한 번만 닫는다.
    room.value = false;
    room.value = true;
    await tester.pump(const Duration(seconds: 2));
    expect(exits, 1);
  });

  testWidgets('다시 하기 실패 안내가 떠 있어도 대기실이면 로비 이동 안내만 보인다', (tester) async {
    final room = _Room();
    await _pumpGuard(tester, room, onExit: () {}, failure: true);
    expect(_visible(tester, _failureBanner), isTrue);

    room.value = true;
    await tester.pump();
    expect(_visible(tester, _failureBanner), isFalse);
    expect(
      find.text(GameFlowCopy.insufficientPlayersReturnToLobby),
      findsOneWidget,
    );
    await tester.pump(TabletLobbyReturnGuard.closeDelay);
  });

  testWidgets('안내 중에는 게임 화면 입력을 막는다', (tester) async {
    final room = _Room();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TabletLobbyReturnGuard(
          listenable: room,
          isReturnedToLobby: () => room.value,
          onExit: () {},
          child: Center(
            child: ElevatedButton(
              onPressed: () => taps++,
              child: const Text('다시 하기'),
            ),
          ),
        ),
      ),
    );
    room.value = true;
    await tester.pump();
    await tester.tapAt(tester.getCenter(find.byType(TabletLobbyReturnGuard)));
    expect(taps, 0);
    await tester.pump(TabletLobbyReturnGuard.closeDelay);
  });

  testWidgets('게임 중 상태를 보기 전의 대기실 값으로는 닫지 않는다', (tester) async {
    final room = _Room(returned: true);
    var exits = 0;
    await _pumpGuard(tester, room, onExit: () => exits++);
    await tester.pump(const Duration(seconds: 2));
    expect(exits, 0);
    expect(find.text('결과 화면'), findsOneWidget);
  });

  testWidgets('기본 동작은 게임 라우트를 닫아 로비로 돌아간다', (tester) async {
    final room = _Room();
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: const Scaffold(body: Text('로비')),
      ),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => TabletLobbyReturnGuard(
          listenable: room,
          isReturnedToLobby: () => room.value,
          child: _game(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('결과 화면'), findsOneWidget);

    room.value = true;
    await tester.pump();
    await tester.pump(TabletLobbyReturnGuard.closeDelay);
    await tester.pumpAndSettle();
    expect(find.text('로비'), findsOneWidget);
    expect(find.byType(TabletLobbyReturnGuard), findsNothing);
  });
}
