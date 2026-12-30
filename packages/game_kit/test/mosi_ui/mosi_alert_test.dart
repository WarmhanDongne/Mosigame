import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/mosi_ui/mosi_connection_alert.dart';

void main() {
  late BuildContext screen;

  Future<void> pump(WidgetTester tester, {List<Widget> over = const []}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Builder(
                  builder: (context) {
                    screen = context;
                    return const SizedBox.expand();
                  },
                ),
                ...over,
              ],
            ),
          ),
        ),
      );

  testWidgets('화면 가운데에 떴다가 저절로 사라진다', (tester) async {
    await pump(tester);
    MosiAlert.show(screen, '방 코드를 복사했어요', kind: MosiAlertKind.done);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final card = tester.getCenter(find.byType(MosiAlertCard));
    expect(card, tester.getCenter(find.byType(Scaffold)));

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byType(MosiAlertCard), findsNothing);
  });

  testWidgets('새 알림이 오면 앞의 알림은 바로 사라진다', (tester) async {
    await pump(tester);
    MosiAlert.show(screen, '첫 알림', kind: MosiAlertKind.done);
    await tester.pump();
    MosiAlert.show(screen, '둘째 알림', kind: MosiAlertKind.news);
    await tester.pump();
    expect(find.text('첫 알림'), findsNothing);
    expect(find.text('둘째 알림'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('버튼을 누르면 창이 닫히고 다시 시도한다', (tester) async {
    await pump(tester);
    var retries = 0;
    MosiAlert.show(
      screen,
      '저장하지 못했어요',
      kind: MosiAlertKind.failed,
      action: MosiAlertAction(label: '다시 시도', onPressed: () => retries++),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(retries, 1);
    expect(find.byType(MosiAlertCard), findsNothing);
  });

  testWidgets('이어지는 알림은 3초 뒤 그림만 남고, 누르면 다시 펴진다', (tester) async {
    await pump(
      tester,
      over: const [
        Positioned.fill(
          child: MosiConnectionAlert(
            phase: MosiConnectionPhase.reconnecting,
            labels: MosiConnectionLabels.same('태블릿 연결을 기다리는 중'),
          ),
        ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('태블릿 연결을 기다리는 중'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('태블릿 연결을 기다리는 중'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('mosi-alert-mini')));
    await tester.pump();
    expect(find.text('태블릿 연결을 기다리는 중'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('여러 곳이 함께 알려도 하나만 보인다', (tester) async {
    await pump(
      tester,
      over: [
        const Positioned.fill(
          child: MosiConnectionAlert(
            phase: MosiConnectionPhase.lost,
            labels: MosiConnectionLabels.same('연결이 끊겼어요'),
          ),
        ),
        Positioned.fill(
          child: MosiConnectionAlert(
            phase: MosiConnectionPhase.lost,
            labels: const MosiConnectionLabels.same('연결을 복구하지 못했어요'),
            actions: [MosiAlertAction(label: '다시 시도', onPressed: () {})],
          ),
        ),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MosiAlertCard), findsOneWidget);
    expect(find.text('연결을 복구하지 못했어요'), findsOneWidget);

    // 누른 결과가 뜨는 동안에는 이어지는 알림이 자리를 비켜 줍니다.
    MosiAlert.show(screen, '나가지 못했어요', kind: MosiAlertKind.failed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MosiAlertCard), findsOneWidget);
    expect(find.text('나가지 못했어요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
