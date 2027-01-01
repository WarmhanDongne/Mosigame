import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/widgets/game_reconnect_screen.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';

//=======================비정상 종료 후 복귀 선택 (P-01)==============================
// 대기실은 묻고 돌아갑니다. 진행 중이던 게임은 묻지 않고 바로 이어 엽니다.

void main() {
  Future<void> pumpPrompt(WidgetTester tester, Widget prompt) =>
      tester.pumpWidget(MaterialApp(home: prompt));

  testWidgets('복귀와 거절이 각각 한 번씩 전달된다', (tester) async {
    var returned = 0;
    var declined = 0;
    await pumpPrompt(
      tester,
      SessionReturnPrompt(
        onReturn: () => returned += 1,
        onDecline: () => declined += 1,
        roomCode: 'K7M2Q',
        characterId: 'cat',
      ),
    );
    expect(find.text('K7M2Q'), findsOneWidget);
    expect(find.text('내 자리'), findsOneWidget);

    await tester.tap(find.text('그룹으로 돌아가기'));
    await tester.pump();
    expect((returned, declined), (1, 0));

    await tester.tap(find.text('그룹에서 나가기'));
    await tester.pump();
    expect((returned, declined), (1, 1));
  });

  testWidgets('돌아가는 동안 두 버튼이 잠기고, 실패하면 이유와 빈자리를 다시 보여 준다', (tester) async {
    var taps = 0;
    Widget prompt({bool busy = false, bool failed = false}) =>
        SessionReturnPrompt(
          isBusy: busy,
          failed: failed,
          onReturn: () => taps += 1,
          onDecline: () => taps += 10,
        );
    await pumpPrompt(tester, prompt());
    await tester.tap(find.byKey(const ValueKey('session-return-accept')));
    await pumpPrompt(tester, prompt(busy: true));
    await tester.pump(SessionReturnPrompt.seating);
    expect(find.text('돌아가는 중'), findsOneWidget);
    expect(find.text('내 자리'), findsNothing);
    for (final key in ['session-return-accept', 'session-return-decline']) {
      await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
    }
    expect(taps, 1);

    await pumpPrompt(tester, prompt(failed: true));
    await tester.pump(SessionReturnPrompt.seating);
    expect(find.text('돌아가지 못했어요. 잠시 뒤 다시 눌러 주세요'), findsOneWidget);
    expect(find.text('내 자리'), findsOneWidget);
  });

  testWidgets('나가는 중에는 자리에 앉지 않는다', (tester) async {
    await pumpPrompt(
      tester,
      SessionReturnPrompt(isBusy: true, onReturn: () {}, onDecline: () {}),
    );
    await tester.pump(SessionReturnPrompt.seating);
    expect(find.text('나가는 중'), findsOneWidget);
    expect(find.text('내 자리'), findsOneWidget);
  });

  testWidgets('작은 화면과 큰 글자에서도 넘치지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(360, 740), 1.3),
      (Size(430, 932), 1.0),
    ]) {
      tester.view.physicalSize = size;
      await pumpPrompt(
        tester,
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: SessionReturnPrompt(
            failed: true,
            roomCode: 'K7M2Q',
            onReturn: () {},
            onDecline: () {},
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('태블릿 재접속 화면의 기존 동작은 그대로다', (tester) async {
    // actions를 넘기지 않으면 기다림 표시와 20초 뒤 나가기 버튼이 그대로여야
    // 합니다(ControllerReconnectGuard가 쓰는 경로).
    await tester.pumpWidget(
      const MaterialApp(
        home: GameReconnectScreen(title: '태블릿에 다시 연결하는 중', homeLabel: '게임 나가기'),
      ),
    );

    expect(find.text('게임 나가기'), findsNothing);
    await tester.pump(const Duration(seconds: 21));
    expect(find.text('게임 나가기'), findsOneWidget);
  });
}
