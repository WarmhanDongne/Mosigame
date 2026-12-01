// 자리 배치 편집기의 게임별 옵션(섞기·모서리 버튼 숨김, 가장자리 여백)을 확인합니다.
// 기본값이면 기존 게임 화면이 그대로인지도 함께 확인합니다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/player_layouts/services/player_layout_factory.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/player_layouts/widgets/player_layout_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Player implements GameRoomPlayer {
  const _Player(this.uid, this.seatIndex);

  @override
  final String uid;
  @override
  final int seatIndex;
  @override
  String get nickname => uid;
  @override
  String get characterId => 'bear';
  @override
  bool get isConnected => true;
  @override
  String get role => 'player';
  @override
  String get status => 'active';
  @override
  bool get isPlayer => true;
  @override
  bool get isActive => true;
}

/// 판 가운데 아래·위에 카드를 두는 시험용 좌표입니다.
List<Offset> _topBottom({
  required int playerCount,
  required Size boardSize,
  required Size cardSize,
}) {
  final left = (boardSize.width - cardSize.width) / 2 / boardSize.width;
  return [Offset(left, 0.8), Offset(left, 0.05)];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final layout = PlayerLayoutFactory.create(const [
    _Player('a', 0),
    _Player('b', 1),
  ]);

  Future<void> pumpEditor(
    WidgetTester tester, {
    Size screen = const Size(1194, 834),
    bool showSeatLayoutTools = true,
    double? edgeMargin,
    PlayerLayoutModel? previousLayout,
    SeatingCardPositionsBuilder? slotPositionsBuilder,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          initialLayout: layout,
          previousLayout: previousLayout,
          slotPositionsBuilder: slotPositionsBuilder,
          tableColor: Colors.green,
          showSeatLayoutTools: showSeatLayoutTools,
          edgeMargin: edgeMargin,
          onPrepare: (_) async => false,
          onComplete: (_) {},
          onCancel: () async => true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  }

  testWidgets('기본값이면 섞기·모서리 자리 버튼과 기존 여백이 그대로다', (tester) async {
    await pumpEditor(tester);
    expect(find.text('섞기'), findsOneWidget);
    expect(find.byKey(const Key('seat-layout-mode-toggle')), findsOneWidget);
    final back = tester.getRect(find.byKey(const Key('seat-layout-back')));
    final done = tester.getRect(find.byKey(const Key('seat-layout-done')));
    expect(back.left, 16);
    expect(1194 - done.right, 28);
    expect(834 - done.bottom, 28);
  });

  testWidgets('버튼을 숨기면 섞기·모서리 자리 버튼이 없다', (tester) async {
    await pumpEditor(tester, showSeatLayoutTools: false);
    expect(find.text('섞기'), findsNothing);
    expect(find.byKey(const Key('seat-layout-mode-toggle')), findsNothing);
    expect(find.byKey(const Key('seat-layout-back')), findsOneWidget);
    expect(find.byKey(const Key('seat-layout-done')), findsOneWidget);
  });

  testWidgets('버튼을 숨기면 저장된 모서리 방식 대신 게임 기본 방식으로 고정한다', (tester) async {
    await pumpEditor(
      tester,
      showSeatLayoutTools: false,
      slotPositionsBuilder: _topBottom,
      previousLayout: layout.withSeatLayoutMode(SeatLayoutMode.corners),
    );
    final a = tester.getCenter(find.text('a'));
    final b = tester.getCenter(find.text('b'));
    // 게임 좌표(아래·위)를 따릅니다. 모서리 방식이면 좌우로 놓입니다.
    expect(a.dx, closeTo(b.dx, 1));
    expect(a.dy, greaterThan(b.dy));
  });

  testWidgets('가장자리 여백을 주면 대기실·설정 완료 버튼이 화면 끝에서 같은 거리다', (tester) async {
    await pumpEditor(tester, showSeatLayoutTools: false, edgeMargin: 24);
    final back = tester.getRect(find.byKey(const Key('seat-layout-back')));
    final done = tester.getRect(find.byKey(const Key('seat-layout-done')));
    expect(back.left, 24);
    expect(1194 - done.right, 24);
    expect(834 - done.bottom, 24);
  });

  testWidgets('시스템 영역이 여백보다 크면 그만큼 띄운다', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 40);
    addTearDown(tester.view.resetPadding);
    await pumpEditor(tester, showSeatLayoutTools: false, edgeMargin: 24);
    final done = tester.getRect(find.byKey(const Key('seat-layout-done')));
    expect(834 - done.bottom, 40);
    expect(1194 - done.right, 24);
  });

  for (final screen in const [
    Size(1194, 834),
    Size(834, 1194),
    Size(600, 960),
  ]) {
    testWidgets('버튼을 숨기면 안내 알약이 화면 가운데에 있고 대기실과 겹치지 않는다 $screen', (
      tester,
    ) async {
      await pumpEditor(
        tester,
        screen: screen,
        showSeatLayoutTools: false,
        edgeMargin: 24,
      );
      final pill = tester.getRect(
        find.byKey(const Key('seat-layout-hint-pill')),
      );
      final back = tester.getRect(find.byKey(const Key('seat-layout-back')));
      expect(pill.center.dx, closeTo(screen.width / 2, 0.5));
      expect(pill.left, greaterThanOrEqualTo(back.right));
      expect(pill.right, lessThanOrEqualTo(screen.width - 24));
      expect(pill.width, lessThanOrEqualTo(696));
    });
  }
}
