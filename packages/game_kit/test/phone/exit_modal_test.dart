import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/characters/character_mood_view.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';

void main() {
  Future<Future<bool?>> open(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext game;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            game = context;
            return const Scaffold(body: Text('game'));
          },
        ),
      ),
    );
    final result = SharedPhoneExitModal.show(
      game,
      characterId: 'frog',
      roomCode: 'K7M2Q',
    );
    await tester.pumpAndSettle();
    return result;
  }

  for (final size in const [
    Size(320, 568),
    Size(390, 844),
    Size(568, 320),
    Size(844, 390),
  ]) {
    testWidgets('$size 화면에서 방 코드와 두 버튼이 넘치지 않고, 나가기는 true를 준다', (tester) async {
      final result = await open(tester, size);
      expect(tester.takeException(), isNull);
      expect(find.text('게임에서 나갈까요?'), findsOneWidget);
      expect(find.text('K7M2Q'), findsOneWidget);
      expect(find.byType(CharacterMoodView), findsOneWidget);
      await tester.tap(find.text('나가기'));
      await tester.pumpAndSettle();
      expect(await result, isTrue);
    });
  }

  testWidgets('계속하기는 false를 주고 게임에 남는다', (tester) async {
    final result = await open(tester, const Size(390, 844));
    await tester.tap(find.text('계속하기'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
    expect(find.text('game'), findsOneWidget);
  });
}
