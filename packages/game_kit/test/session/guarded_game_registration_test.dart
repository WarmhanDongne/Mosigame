import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/widgets/critical_network_guard.dart';
import 'package:game_kit/session/game_play_registration.dart';

/// 게임 위에 창이 떠 있어도 '나가기' 한 번에 게임 화면까지 닫혀야 합니다.
/// 예전 일레븐은 위에 뜬 창만 닫혀 게임 화면에 갇혔습니다.
void main() {
  for (final device in ['휴대폰', '태블릿']) {
    testWidgets('$device: 창이 떠 있어도 나가면 대기실로 돌아간다', (tester) async {
      const game = _Game();
      final room = _Room();
      addTearDown(room.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => device == '휴대폰'
                      ? game.buildPhoneScreen(
                          roomCode: 'ABCDE',
                          provider: room,
                          onExitRoom: () async => true,
                        )
                      : game.buildTabletScreen(
                          roomCode: 'ABCDE',
                          provider: room,
                          playerLayout: const PlayerLayoutModel(players: []),
                        ),
                ),
              ),
              child: const Text('대기실'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('대기실'));
      await tester.pumpAndSettle();
      showDialog<void>(
        context: tester.element(find.text('게임')),
        builder: (_) => const Text('설정'),
      ).ignore();
      await tester.pumpAndSettle();
      expect(find.text('설정'), findsOneWidget);

      tester
          .widget<CriticalNetworkGuard>(find.byType(CriticalNetworkGuard))
          .onExit!();
      await tester.pumpAndSettle();

      expect(find.text('설정'), findsNothing);
      expect(find.text('게임'), findsNothing);
      expect(find.text('대기실'), findsOneWidget);
    });
  }
}

class _Game extends GuardedGameRegistration {
  const _Game();
  @override
  String get id => 'test';
  @override
  String get title => '시험';
  @override
  String get leaveFunctionName => 'leave';
  @override
  Future<void> startGame(
    String roomCode, {
    Map<String, Object?>? options,
  }) async {}
  @override
  Widget phone(GamePlayPhoneEntry entry) => const Text('게임');
  @override
  Widget tablet(GamePlayTabletEntry entry) => const Text('게임');
}

class _Room extends ChangeNotifier implements GameRoomContext {
  @override
  Stream<bool> watchServerConnection() => Stream.value(true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
