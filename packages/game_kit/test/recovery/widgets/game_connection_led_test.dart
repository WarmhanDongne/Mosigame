import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/recovery/widgets/connection_notice_host.dart';
import 'package:game_kit/recovery/widgets/game_connection_led.dart';
import 'package:game_kit/recovery/widgets/game_recovery_layer.dart';

void main() {
  testWidgets('LED 복구 표시는 세션 준비 판정과 실제 재시도 동작을 바꾸지 않는다', (tester) async {
    final connection = StreamController<bool>.broadcast();
    final session = GameRecoverySession();
    addTearDown(connection.close);
    addTearDown(session.dispose);
    var recoveryRetries = 0;
    var commandRetries = 0;
    session.retry = () => recoveryRetries++;

    await tester.pumpWidget(
      MaterialApp(
        home: GameConnectionLedHost(
          connectionChanges: connection.stream,
          child: GameRecoveryLayer(
            session: session,
            request: GameRequestRecovery(
              message: '요청 실패',
              onRetry: () => commandRetries++,
            ),
            child: const Scaffold(body: Text('보존된 게임 화면')),
          ),
        ),
      ),
    );
    connection.add(false);
    await tester.pump(const Duration(milliseconds: 1600));
    connection.add(true);
    await tester.pump();

    // 눌러야 하는 알림이 '다시 연결됐어요'보다 먼저 보입니다.
    expect(
      tester
          .widgetList<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .map((alert) => alert.phase),
      contains(MosiConnectionPhase.restored),
    );
    expect(find.text('보존된 게임 화면'), findsOneWidget);
    expect(session.canSend, isFalse);
    await tester.tap(find.text('다시 시도'));
    expect(recoveryRetries, 1);
    expect(commandRetries, 0);

    session
      ..localUsable = true
      ..serverConfirmed = true
      ..paused = false;
    session.changed();
    await tester.pump();
    await tester.tap(find.text('다시 시도'));
    expect(session.canSend, isTrue);
    expect(commandRetries, 1);
    expect(recoveryRetries, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('다시 연결 중 단계는 1·2·4·8초 간격으로 올라 5에서 멈춘다', () {
    int step(int ms) =>
        ConnectionNoticeHost.stepFor(Duration(milliseconds: ms), 5);
    expect(step(0), 1);
    expect(step(1000), 2);
    expect(step(3000), 3);
    expect(step(7000), 4);
    expect(step(15000), 5);
    expect(step(60000), 5);
  });

  testWidgets('게임 연결 표시도 공통 알림의 끊김 → 복구 중 → 완료 순서를 쓴다', (tester) async {
    final connection = StreamController<bool>.broadcast();
    addTearDown(connection.close);
    await tester.pumpWidget(
      MaterialApp(
        home: GameConnectionLedHost(
          connectionChanges: connection.stream,
          child: const Scaffold(body: Text('게임')),
        ),
      ),
    );
    connection.add(false);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('연결이 끊겼어요'), findsOneWidget);
    expect(
      tester
          .widget<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .phase,
      MosiConnectionPhase.lost,
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 1100));
    // 이어지는 동안에는 게임을 가리지 않게 그림만 남습니다.
    expect(find.byKey(const ValueKey('mosi-alert-mini')), findsOneWidget);
    expect(
      tester
          .widget<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .phase,
      MosiConnectionPhase.reconnecting,
    );

    connection.add(true);
    await tester.pump();
    expect(find.text('다시 연결됐어요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
