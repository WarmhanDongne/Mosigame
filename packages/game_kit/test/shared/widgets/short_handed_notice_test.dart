import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/short_handed_notice.dart';

void main() {
  test('끝나기 직전까지 있던 사람과 비교해 나간 사람을 찾는다', () {
    final watch = ShortHandedWatch()
      ..update(['a', 'b', 'c', 'd'], finished: false)
      ..update(['a', 'c', 'd'], finished: true)
      ..update(['a', 'c', 'd'], finished: true);
    expect(watch.left, {'b'});
    watch.update(['a', 'c'], finished: false);
    expect(watch.left, isEmpty);
  });

  for (final phone in const [false, true]) {
    testWidgets('8초 뒤 한 번만 로비로 보낸다 (휴대폰 $phone)', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = phone ? const Size(320, 568) : const Size(1194, 834);
      addTearDown(tester.view.reset);
      var exits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: GameShortHandedNotice(
            phone: phone,
            need: GameShortHandedNotice.needPlayers(4),
            onLobby: () => exits++,
            players: const [
              ShortHandedPlayer(characterId: 'cat', nickname: '지우'),
              ShortHandedPlayer(
                characterId: 'bear',
                nickname: '하준',
                left: true,
              ),
              ShortHandedPlayer(characterId: 'owl', nickname: '민서'),
              ShortHandedPlayer(characterId: 'bee', nickname: '서연'),
            ],
          ),
        ),
      );
      expect(find.text('하준님이 나갔어요'), findsOneWidget);
      expect(find.text('4명이 있어야 계속할 수 있어요'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      expect(exits, 0);
      await tester.pump(const Duration(seconds: 3));
      expect(exits, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
