import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/penalty/roulette.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_liars_poker/tablet/screens/game_penalty.dart';
import 'package:game_liars_poker/tablet/widgets/result.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view
      ..physicalSize = const Size(1194, 834)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => MosiRemoteControl(child: child!),
        home: Scaffold(body: child),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('결과 화면의 다시하기와 나가기를 리모컨으로 누른다', (tester) async {
    final log = <String>[];
    await pump(
      tester,
      Result(
        winnerPlayer: const PlayerLayoutPlayer(
          uid: 'p1',
          nickname: '서윤',
          characterId: 'frog',
          seatIndex: 1,
        ),
        onRestartGame: () => log.add('restart'),
        onExitToLobby: () => log.add('exit'),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(log, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(log, ['restart', 'exit']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('벌칙 결과를 반영하는 동안에는 확인으로도 다시 돌지 않는다', (tester) async {
    for (final resolving in [true, false]) {
      var asked = 0;
      await pump(
        tester,
        LiarsPokerTabletGamePenalty(
          key: ValueKey(resolving),
          attemptCount: 0,
          characterId: 'frog',
          isResolving: resolving,
          onPrepareResult: () async {
            asked++;
            return null;
          },
          onResult: (RouletteResult _) {},
        ),
      );
      for (var i = 0; i < 2; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.select);
        await tester.pump();
      }
      expect(asked, resolving ? 0 : 1, reason: '반영 중: $resolving');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
