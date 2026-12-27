import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/player_layouts/player_layout_editor.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_start_cover.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/platform/theme/lobby_cover_tokens.dart';

/// 설정 완료를 누르면 가운데 표지가 커져 화면을 덮고 게임으로 넘어가는지 봅니다.
void main() {
  const game = LobbyGameView(
    id: 'final_call',
    name: '파이널 콜',
    players: '4, 6',
    playTime: 20,
  );
  final layout = PlayerLayoutModel(
    players: [
      for (var i = 0; i < 4; i++)
        PlayerLayoutPlayer(
          uid: 'p$i',
          nickname: '참가자$i',
          characterId: 'frog',
          seatIndex: i,
        ),
    ],
  );

  Future<void> pumpEditor(
    WidgetTester tester, {
    required Future<bool> Function() onPrepare,
    required VoidCallback onComplete,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    const size = Size(1194, 834);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, padding: padding),
          child: PlayerLayoutEditor(
            skin: const LobbySeatSkin(game: game),
            initialLayout: layout,
            onPrepare: (_) => onPrepare(),
            onComplete: (_) => onComplete(),
            onCancel: () async => true,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Rect startCover(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(LobbyStartCover),
      matching: find.byType(LobbyCoverArtwork),
    ),
  );

  for (final padding in const [EdgeInsets.zero, EdgeInsets.only(top: 24)]) {
    testWidgets('표지가 가운데 자리에서 커져 화면을 다 덮는다 (위 여백 ${padding.top})', (
      tester,
    ) async {
      var completed = 0;
      await pumpEditor(
        tester,
        padding: padding,
        onPrepare: () async => true,
        onComplete: () => completed++,
      );
      final tile = tester.getRect(find.byType(LobbyGameCover));

      await tester.tap(find.byKey(const Key('seat-layout-done')));
      await tester.pump();
      final start = startCover(tester);
      expect((start.center - tile.center).distance, lessThan(1));
      expect(start.width, closeTo(tile.width, 1));

      await tester.pump(LobbyCoverSpec.grow ~/ 2);
      expect(startCover(tester).width, greaterThan(start.width));
      expect(completed, 0, reason: '서버가 빨라도 표지가 다 커진 뒤에 넘어간다.');

      await tester.pump(LobbyCoverSpec.grow);
      await tester.pump();
      expect(startCover(tester), Offset.zero & const Size(1194, 834));
      expect(completed, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(completed, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('서버가 늦으면 덮은 채 기다리고 실패하면 자리 배치로 돌아온다', (tester) async {
    final pending = Completer<bool>();
    var prepared = 0;
    var completed = 0;
    await pumpEditor(
      tester,
      onPrepare: () {
        prepared++;
        return pending.future;
      },
      onComplete: () => completed++,
    );
    await tester.tap(find.byKey(const Key('seat-layout-done')));
    await tester.pump();
    expect(prepared, 1, reason: '서버 준비는 표지가 커지는 동안 함께 시작한다.');
    await tester.pump(LobbyCoverSpec.grow);
    await tester.pump(const Duration(seconds: 2));
    expect(startCover(tester).size, const Size(1194, 834));
    expect(completed, 0);

    pending.complete(false);
    await tester.pump();
    await tester.pump();
    await tester.pump(LobbyCoverSpec.grow ~/ 2);
    expect(startCover(tester).width, lessThan(1194), reason: '다시 줄어든다.');
    // 정해진 시간이 지난 다음 장에서 연출이 끝나므로 한 장을 더 넘깁니다.
    await tester.pump(LobbyCoverSpec.grow ~/ 2);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    expect(find.byType(LobbyStartCover), findsNothing);
    expect(completed, 0);

    // 자리 배치로 돌아왔으므로 설정 완료를 다시 누를 수 있습니다.
    await tester.tap(find.byKey(const Key('seat-layout-done')));
    await tester.pump();
    expect(prepared, 2);
    expect(find.byType(LobbyStartCover), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('대기실 복귀 확인 중에도 버튼은 회전 로딩으로 바뀌지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pending = Completer<bool>();
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          initialLayout: layout,
          onPrepare: (_) async => false,
          onComplete: (_) {},
          onCancel: () => pending.future,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(MosiButton, '대기실'));
    await tester.pump();
    expect(find.byType(MosiLoadingDots), findsNothing);
    expect(find.widgetWithText(MosiButton, '대기실'), findsOneWidget);
    pending.complete(false);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
