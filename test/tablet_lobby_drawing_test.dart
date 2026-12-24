import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/home/newgui/common/lobby_game_cover.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_top_bar.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_controller.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_prototype.dart';
import 'package:project00/preview/new_gui_tablet_lobby_preview.dart';

/// 켜 둔 태블릿이 필요한 만큼만 그리는지 확인합니다.
void main() {
  Future<void> pumpLobby(WidgetTester tester, {bool boot = false}) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TabletLobbyPrototype(
            games: previewLobbyGames,
            storeGames: previewStoreGames,
            players: const <LobbyPlayerView>[],
            roomCode: 'K7M2Q',
            selectedGameId: previewLobbyGames.first.id,
            startFromBoot: boot,
          ),
        ),
      ),
    );
  }

  Future<void> run(WidgetTester tester, int frames) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// [frames]프레임 동안 이미 있던 위젯이 다시 만들어진 횟수입니다.
  Future<Map<Type, int>> rebuilds(WidgetTester tester, int frames) async {
    final counts = <Type, int>{};
    // 돌아서 새로 보이게 된 판은 처음 만드는 것이므로 세지 않습니다.
    final built = Set<Element>.identity()..addAll(tester.allElements);
    debugOnRebuildDirtyWidget = (element, _) {
      if (built.add(element)) return;
      counts.update(
        element.widget.runtimeType,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    };
    try {
      await run(tester, frames);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    return counts;
  }

  void expectOnlySphere(Map<Type, int> counts) {
    expect(counts, isNotEmpty, reason: '구는 움직이고 있어야 합니다.');
    expect(counts[TabletLobbyPrototype], isNull);
    expect(counts[TabletLobbyTopBar], isNull);
    expect(counts[LobbyGameCover], isNull);
    expect(counts[LobbyBlankTile], isNull);
    expect(counts[Text], isNull);
  }

  testWidgets('구가 도는 동안 표지와 바깥 화면은 다시 만들지 않는다', (tester) async {
    await pumpLobby(tester);
    await run(tester, 10);
    await tester.tap(find.byKey(const ValueKey('lobby-menu-store')));
    await tester.pump();

    // 상점으로 바뀌는 절반(500ms) 전까지는 구만 돕니다.
    expectOnlySphere(await rebuilds(tester, 8));
  });

  testWidgets('손으로 돌리는 동안에도 구만 다시 그린다', (tester) async {
    await pumpLobby(tester);
    await run(tester, 10);
    final gesture = await tester.startGesture(const Offset(600, 420));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();

    final counts = <Type, int>{};
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(12, 0));
      (await rebuilds(tester, 1)).forEach(
        (type, count) =>
            counts.update(type, (n) => n + count, ifAbsent: () => count),
      );
    }
    expectOnlySphere(counts);
    await gesture.up();
  });

  testWidgets('첫 화면이 끝나고 쉬는 동안에는 프레임을 그리지 않는다', (tester) async {
    await pumpLobby(tester, boot: true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);

    await run(tester, 120);

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('쉬었다가 다시 움직여도 처음부터 이어서 움직인다', (tester) async {
    final controller = TabletLobbyController(
      vsync: tester,
      reduceMotion: false,
      startFromBoot: false,
    );
    addTearDown(controller.dispose);
    expect(tester.binding.transientCallbackCount, 0);

    controller.openStore();
    await run(tester, 25);
    expect(controller.phase, TabletLobbyPhase.store);
    expect(tester.binding.transientCallbackCount, 0);

    // 오래 쉰 시간은 다음 움직임에 섞이지 않습니다.
    await tester.pump(const Duration(minutes: 5));
    final resting = controller.motion.rotationX;
    controller.closeStore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.phase, TabletLobbyPhase.fromStore);
    expect(
      ((controller.motion.rotationX - resting + 180) % 360) - 180,
      closeTo(0, 1),
    );

    await run(tester, 25);
    expect(controller.phase, TabletLobbyPhase.lobby);
    expect(tester.binding.transientCallbackCount, 0);

    // 가까운 표지로 옮기는 움직임도 끝나면 멈춥니다.
    controller.select(2);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 1);
    await run(tester, 80);
    expect(controller.motion.rotationY, closeTo(-18, .001));
    expect(tester.binding.transientCallbackCount, 0);
  });
}
