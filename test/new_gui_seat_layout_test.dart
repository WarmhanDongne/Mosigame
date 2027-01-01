import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_seat_parts.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';

void main() {
  const game = LobbyGameView(
    id: 'final_call',
    name: '파이널 콜',
    players: '2–6',
    playTime: 20,
  );

  PlayerLayoutModel layout(int count) => PlayerLayoutModel(
    players: [
      for (var i = 0; i < count; i++)
        PlayerLayoutPlayer(
          uid: 'p$i',
          nickname: '참가자$i',
          characterId: 'frog',
          seatIndex: i,
        ),
    ],
  );

  Future<List<PlayerLayoutModel>> pump(
    WidgetTester tester, {
    int count = 4,
    Size size = const Size(1194, 834),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prepared = <PlayerLayoutModel>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          skin: const LobbySeatSkin(game: game),
          initialLayout: layout(count),
          onPrepare: (value) async {
            prepared.add(value);
            return false;
          },
          onComplete: (_) {},
          onCancel: () async => true,
        ),
      ),
    );
    await tester.pump();
    return prepared;
  }

  // 자리에 선 캐릭터는 계속 숨 쉬므로 멈출 때까지 기다리면 끝나지 않습니다.
  // 카드가 새 자리로 옮겨 가는 시간만 프레임 단위로 흘립니다.
  Future<void> settle(WidgetTester tester) async {
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Offset cardCenter(WidgetTester tester, String uid) =>
      tester.getCenter(find.byKey(ValueKey(uid)));

  testWidgets('네 명은 시안의 모서리·면 자리에 놓인다', (tester) async {
    await pump(tester);
    const corners = [
      Offset(271, 227),
      Offset(923, 227),
      Offset(923, 639),
      Offset(271, 639),
    ];
    for (var i = 0; i < 4; i++) {
      expect((cardCenter(tester, 'p$i') - corners[i]).distance, lessThan(4));
    }

    await tester.tap(find.byKey(const Key('seat-layout-mode-side')));
    await settle(tester);
    const sides = [
      Offset(597, 188),
      Offset(1025, 433),
      Offset(597, 678),
      Offset(169, 433),
    ];
    for (var i = 0; i < 4; i++) {
      expect((cardCenter(tester, 'p$i') - sides[i]).distance, lessThan(4));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('여섯 명은 게임판처럼 같은 거리·60° 간격으로 둘러앉는다', (tester) async {
    for (final size in const [Size(1194, 834), Size(1024, 768)]) {
      await pump(tester, count: 6, size: size);
      for (final (mode, start) in const [('corner', -90), ('side', -60)]) {
        await tester.tap(find.byKey(Key('seat-layout-mode-$mode')));
        await settle(tester);
        final at = [for (var i = 0; i < 6; i++) cardCenter(tester, 'p$i')];
        final middle = at.reduce((a, b) => a + b) / 6;
        final first = (at.first - middle).distance;
        for (var i = 0; i < 6; i++) {
          final from = at[i] - middle;
          expect(from.distance, closeTo(first, .5), reason: '$size $mode $i');
          final want = (start + 60 * i) * math.pi / 180;
          final off = (from.direction - want + math.pi) % (math.pi * 2);
          expect(off, closeTo(math.pi, .01), reason: '$size $mode $i');
          expect(
            tester
                .getRect(find.byKey(ValueKey('p$i')))
                .overlaps(tester.getRect(find.byType(LobbyGameCover).first)),
            isFalse,
            reason: '$size $mode $i가 표지에 닿습니다.',
          );
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('두 카드를 차례로 누르면 자리가 바뀌고 완료하면 그대로 저장된다', (tester) async {
    final prepared = await pump(tester);
    await tester.tap(find.byKey(const ValueKey('p0')));
    await tester.pump();
    expect(
      tester
          .widget<LobbySeatCard>(
            find.descendant(
              of: find.byKey(const ValueKey('p0')),
              matching: find.byType(LobbySeatCard),
            ),
          )
          .selected,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('p2')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('seat-layout-done')));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 300));
    expect(prepared.single.seatIndexes, [2, 1, 0, 3]);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [
    Size(1194, 834),
    Size(1366, 1024),
    Size(960, 600),
  ]) {
    for (final count in const [2, 3, 6, 9, 12]) {
      testWidgets('$count명 카드가 ${size.width.toInt()}폭에서 겹치지 않는다', (
        tester,
      ) async {
        await pump(tester, count: count, size: size);
        for (final mode in const ['corner', 'side']) {
          await tester.tap(find.byKey(Key('seat-layout-mode-$mode')));
          await settle(tester);
          final rects = [
            for (var i = 0; i < count; i++)
              tester.getRect(find.byKey(ValueKey('p$i'))),
          ];
          for (var a = 0; a < count; a++) {
            expect(rects[a].left, greaterThanOrEqualTo(0));
            expect(rects[a].right, lessThanOrEqualTo(size.width));
            for (var b = a + 1; b < count; b++) {
              expect(rects[a].overlaps(rects[b]), isFalse, reason: '$a와 $b');
            }
          }
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
