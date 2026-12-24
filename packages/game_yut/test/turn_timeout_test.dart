import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_yut/src/hanok/parts.dart';
import 'package:game_yut/src/hanok/tablet.dart';
import 'package:game_yut/src/session.dart';
import 'package:game_yut/src/tablet.dart';
import 'package:game_yut/src/timing.dart';
import 'package:game_yut/src/turn_timeout.dart';
import 'package:game_yut/src/view.dart';

YutGameView _game(int deadlineAt, {int round = 1, bool paused = false}) =>
    YutGameView.fromPublic('yut', {
      'status': 'playing',
      'phase': 'rolling',
      'round': round,
      'turnUid': 'a',
      'turnDeadlineAt': deadlineAt,
      if (paused) 'recovery': {'paused': true},
    });

void main() {
  // testWidgets 안의 기기 시계는 pump로만 흐르지 않으므로, 마감을 이미 지났거나 한참
  // 남은 값으로 두고 보정값(서버 시각 - 기기 시각)만 바꿔 확인합니다.
  int deviceNow() => DateTime.now().millisecondsSinceEpoch;

  setUp(() async => ServerClock.stop());
  tearDown(() async => ServerClock.stop());

  group('시간 초과 예약', () {
    late int sent;
    late YutTurnTimeout timeout;
    setUp(() {
      sent = 0;
      timeout = YutTurnTimeout(() async => sent++);
    });

    testWidgets('기기 시계가 빨라도 서버 마감 전에는 보내지 않는다', (tester) async {
      // 기기가 10초 빠릅니다. 기기 시계로는 5초 전에 끝난 마감이 서버로는 5초 남았습니다.
      ServerClock.debugSetOffset(-10000);
      timeout.sync(_game(deviceNow() - 5000));
      await tester.pump(const Duration(seconds: 4));
      expect(sent, 0);
      timeout.cancel();
    });

    testWidgets('기기 시계가 느려도 서버 마감이 지나면 바로 보낸다', (tester) async {
      ServerClock.debugSetOffset(10000);
      timeout.sync(_game(deviceNow() + 5000));
      await tester.pump(YutTiming.timeoutGrace);
      expect(sent, 1);
      timeout.cancel();
    });

    testWidgets('서버 시각을 받기 전에는 보내지 않고, 받은 뒤에 보낸다', (tester) async {
      expect(ServerClock.hasSynced, isFalse);
      timeout.sync(_game(deviceNow() - 5000));
      await tester.pump(YutTiming.timeoutGrace);
      await tester.pump(YutTiming.timeoutRetry * 3);
      expect(sent, 0);
      ServerClock.debugSetOffset(0);
      await tester.pump(YutTiming.timeoutRetry);
      expect(sent, 1);
      timeout.cancel();
    });

    testWidgets('보냈는데 차례가 그대로면 정해진 횟수까지만 다시 보낸다', (tester) async {
      ServerClock.debugSetOffset(0);
      final game = _game(deviceNow() - 5000);
      timeout.sync(game);
      await tester.pump(YutTiming.timeoutGrace);
      expect(sent, 1);
      // 화면이 같은 상태를 다시 그려도 예약이 새로 시작되지 않습니다.
      timeout.sync(game);
      await tester.pump(YutTiming.timeoutRetry);
      expect(sent, 2);
      for (var i = 0; i < 10; i++) {
        await tester.pump(YutTiming.timeoutRetry);
      }
      expect(sent, YutTiming.timeoutAttempts);
    });

    testWidgets('차례가 넘어가거나 멈추거나 화면이 닫히면 다시 보내지 않는다', (tester) async {
      ServerClock.debugSetOffset(0);
      final past = deviceNow() - 5000;
      final stops = <void Function()>[
        () => timeout.sync(_game(deviceNow() + 60000, round: 2)),
        () => timeout.sync(_game(past, paused: true)),
        () => timeout.cancel(),
      ];
      for (final stop in stops) {
        sent = 0;
        timeout.sync(_game(past));
        await tester.pump(YutTiming.timeoutGrace);
        expect(sent, 1);
        stop();
        await tester.pump(YutTiming.timeoutRetry * 3);
        expect(sent, 1);
        timeout.cancel();
      }
    });
  });

  for (final gameId in ['yut', 'strategy_yut_edition']) {
    testWidgets('$gameId 태블릿은 빠른 시계에서도 서버 마감 전에 시간 초과를 보내지 않는다', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1280, 800);
      addTearDown(tester.view.reset);
      ServerClock.debugSetOffset(-60000);
      final session = await _pumpTablet(tester, gameId, deviceNow() - 5000);
      await tester.pump(const Duration(seconds: 3));
      expect(session.commands, 0);
      await tester.pumpWidget(const SizedBox.shrink());

      ServerClock.debugSetOffset(0);
      final late = await _pumpTablet(tester, gameId, deviceNow() - 5000);
      await tester.pump(YutTiming.timeoutGrace);
      expect(late.commands, 1);
      await tester.pump(YutTiming.timeoutRetry);
      expect(late.commands, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(YutTiming.timeoutRetry * 3);
      expect(late.commands, 2, reason: '닫힌 화면은 다시 보내지 않습니다.');
    });
  }

  testWidgets('흔들기 숫자는 서버 시각으로 센다', (tester) async {
    ServerClock.debugSetOffset(-10000);
    // 서버로는 방금(0초 전), 빠른 기기 시계로는 10초 전에 시작한 흔들기입니다.
    final startedAt = ServerClock.nowMillis();
    int? shown;
    await tester.pumpWidget(
      HanokShakeCount(
        startedAt: startedAt,
        builder: (_, seconds) {
          shown = seconds;
          return const SizedBox.shrink();
        },
      ),
    );
    expect(shown, 5);
  });
}

Future<_Session> _pumpTablet(
  WidgetTester tester,
  String gameId,
  int deadlineAt,
) async {
  const args = YutSessionArgs(
    roomCode: 'CLOCK',
    uid: 'controller',
    watchPrivate: false,
  );
  final session = _Session(args, deadlineAt);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        yutUidProvider.overrideWithValue('controller'),
        yutSessionProvider(args).overrideWith(() => session),
      ],
      child: MaterialApp(
        home: gameId == 'strategy_yut_edition'
            ? YutTabletScreen(
                roomCode: 'CLOCK',
                provider: _Room(),
                gameId: gameId,
              )
            : HanokTabletScreen(
                roomCode: 'CLOCK',
                provider: _Room(),
                gameId: gameId,
              ),
      ),
    ),
  );
  return session;
}

class _Session extends YutSessionController {
  _Session(super.args, this.deadlineAt);
  final int deadlineAt;
  int commands = 0;

  @override
  final recoverySession = GameRecoverySession()
    ..localUsable = true
    ..serverConfirmed = true;

  @override
  YutSessionState build() => YutSessionState(
    loading: false,
    publicState: {
      'status': 'playing',
      'phase': 'rolling',
      'round': 2,
      'turnUid': 'a',
      'turnTeam': 'blue',
      'turnDeadlineAt': deadlineAt,
      'players': {
        for (final (index, uid) in const ['a', 'b'].indexed)
          uid: {
            'nickname': uid,
            'characterId': 'frog',
            'seatIndex': index,
            'team': index == 0 ? 'blue' : 'white',
          },
      },
      'pieces': {
        for (final owner in const ['a', 'b', 'blue', 'white'])
          owner: [
            {'id': 0, 'position': -1, 'status': 'ready'},
          ],
      },
    },
  );

  /// 서버처럼 이른 요청을 무시하면서도 성공으로 답하는 상황입니다.
  @override
  Future<bool> execute(Future<Object?> Function() command) async {
    commands++;
    return true;
  }

  @override
  void reportScreenReady({required bool assetsReady}) {}
}

class _Room extends Fake implements GameRoomContext {}
