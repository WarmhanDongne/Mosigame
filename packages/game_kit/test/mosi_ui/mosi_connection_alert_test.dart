import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';

const _labels = MosiConnectionLabels(
  lost: '연결이 끊겼어요',
  reconnecting: '다시 연결하는 중',
  restored: '다시 연결됐어요',
);

void main() {
  late StreamController<bool> connection;

  setUp(() => connection = StreamController<bool>.broadcast());
  tearDown(() => connection.close());

  Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: MosiConnectionAlertHost(
        connectionChanges: connection.stream,
        labels: _labels,
        child: const Scaffold(body: Text('로비')),
      ),
    ),
  );

  Finder alertWith(String text) => find.descendant(
    of: find.byType(MosiConnectionAlert),
    matching: find.text(text),
  );

  testWidgets('잠깐 흔들렸다 돌아오면 알림을 띄우지 않는다', (tester) async {
    await pumpHost(tester);
    connection.add(false);
    await tester.pump(const Duration(milliseconds: 800));
    connection.add(true);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(MosiConnectionAlert), findsNothing);
  });

  testWidgets('끊김 → 다시 연결 중 → 복구 순서로 바뀐 뒤 사라진다', (tester) async {
    await pumpHost(tester);
    connection.add(false);
    await tester.pump(const Duration(milliseconds: 1600));
    expect(alertWith('연결이 끊겼어요'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(
      tester
          .widget<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .phase,
      MosiConnectionPhase.reconnecting,
    );
    // 끊긴 채 이어지면 게임을 가리지 않게 그림만 남습니다.
    expect(find.byKey(const ValueKey('mosi-alert-mini')), findsOneWidget);

    connection.add(true);
    await tester.pump();
    expect(alertWith('다시 연결됐어요'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MosiConnectionAlert), findsNothing);
    expect(find.text('로비'), findsOneWidget);
  });

  testWidgets('방 구독이 없는 유휴 로비는 90초 뒤에도 연결 장애로 표시하지 않는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MosiConnectionAlertHost(
          connectionChanges: null,
          labels: _labels,
          child: const Scaffold(body: Text('로비')),
        ),
      ),
    );
    connection.add(
      false,
    ); // SDK idle false exists, but this lobby needs no room transport.
    await tester.pump(const Duration(seconds: 90));
    expect(find.byType(MosiConnectionAlert), findsNothing);
  });

  testWidgets('단절된 방에서 빈 로비로 바뀌면 이전 재연결 타이머를 정리한다', (tester) async {
    await pumpHost(tester);
    connection.add(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester
          .widget<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .phase,
      MosiConnectionPhase.reconnecting,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MosiConnectionAlertHost(
          connectionChanges: null,
          labels: _labels,
          child: const Scaffold(body: Text('로비')),
        ),
      ),
    );
    connection.add(false);
    await tester.pump(const Duration(seconds: 90));
    expect(find.byType(MosiConnectionAlert), findsNothing);
    // Adopting a room later re-enables genuine transport loss protection.
    await pumpHost(tester);
    connection.add(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(seconds: 3));
    expect(
      tester
          .widget<MosiConnectionAlert>(find.byType(MosiConnectionAlert))
          .phase,
      MosiConnectionPhase.reconnecting,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
