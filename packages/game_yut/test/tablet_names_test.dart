import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_yut/src/hanok/copy.dart';
import 'package:game_yut/src/hanok/tablet.dart';
import 'package:game_yut/src/hanok/theme.dart';
import 'package:game_yut/src/session.dart';

const _names = ['가람', '나래', '다온', '라온'];

void main() {
  Future<void> pump(
    WidgetTester tester,
    String gameId, {
    required bool finished,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1180, 820);
    addTearDown(tester.view.reset);
    const args = YutSessionArgs(
      roomCode: 'NAMES',
      uid: 'controller',
      watchPrivate: false,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          yutUidProvider.overrideWithValue('controller'),
          yutSessionProvider(
            args,
          ).overrideWith(() => _Session(args, gameId, finished)),
        ],
        child: MaterialApp(
          home: HanokTabletScreen(
            roomCode: 'NAMES',
            provider: _Room(),
            gameId: gameId,
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('차례인 이름표는 노란색이 아니라 제 팀 색으로 채워진다', (tester) async {
    await pump(tester, 'strategy_yut', finished: false);
    Color? fill(String name) =>
        (tester
                    .widget<AnimatedContainer>(
                      find.ancestor(
                        of: find.text(name),
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color;
    expect(fill('가람'), HanokColors.blue);
    expect(
      tester.widget<Text>(find.text('가람')).style!.color,
      HanokColors.cream,
    );
    expect(fill('나래'), HanokColors.cream);
    expect(tester.widget<Text>(find.text('나래')).style!.color, HanokColors.red);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('전략 윷놀이 결과 화면에는 이름표가 없고, 일반 윷놀이는 등수와 함께 남는다', (tester) async {
    await pump(tester, 'strategy_yut', finished: true);
    expect(find.text(HanokCopy.victory), findsOneWidget);
    for (final name in _names) {
      expect(find.text(name), findsNothing);
    }
    await tester.pumpWidget(const SizedBox.shrink());

    await pump(tester, 'yut', finished: true);
    for (final name in _names) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _Session extends YutSessionController {
  _Session(super.args, this.gameId, this.finished);
  final String gameId;
  final bool finished;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  YutSessionState build() {
    final strategy = gameId == 'strategy_yut';
    return YutSessionState(
      loading: false,
      publicState: {
        'status': finished ? 'finished' : 'playing',
        'phase': finished ? 'finished' : 'moving',
        if (finished) 'finishReason': 'winner',
        if (finished) 'winnerUid': 'a',
        if (finished && strategy) 'winningTeam': 'blue',
        'finishOrder': [
          if (finished) ...(strategy ? ['blue'] : ['a', 'b', 'c', 'd']),
        ],
        'round': 2,
        'turnUid': 'a',
        'turnTeam': 'blue',
        'players': {
          for (final (i, name) in _names.indexed)
            'abcd'[i]: {
              'nickname': name,
              'characterId': 'frog',
              'seatIndex': i,
              'team': strategy
                  ? (i.isEven ? 'blue' : 'white')
                  : const ['east', 'south', 'west', 'north'][i],
            },
        },
        'pieces': {
          for (final owner
              in strategy
                  ? const ['blue', 'white']
                  : const ['a', 'b', 'c', 'd'])
            owner: [
              for (var id = 0; id < (strategy ? 4 : 2); id++)
                {'id': id, 'position': -1, 'status': 'ready'},
            ],
        },
      },
    );
  }

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}
