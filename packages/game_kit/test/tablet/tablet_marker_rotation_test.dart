import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/services/player_layout_factory.dart';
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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Size> pumpMarker(WidgetTester tester, int quarterTurns) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          initialLayout: PlayerLayoutFactory.create(const [
            _Player('a', 0),
            _Player('b', 1),
          ]),
          tableColor: Colors.green,
          tabletMarkerQuarterTurns: quarterTurns,
          onPrepare: (_) async => false,
          onComplete: (_) {},
          onCancel: () async => true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    final rotated = find.ancestor(
      of: find.text('태블릿'),
      matching: find.byType(RotatedBox),
    );
    expect(rotated, findsOneWidget);
    expect(tester.widget<RotatedBox>(rotated).quarterTurns, quarterTurns);
    expect(tester.takeException(), isNull);
    return tester.getSize(rotated);
  }

  testWidgets('기본 태블릿 표시는 가로로 넓다', (tester) async {
    final size = await pumpMarker(tester, 0);
    expect(size.width, greaterThan(size.height));
  });

  testWidgets('한 번 돌리면 태블릿 표시가 오른쪽으로 90도 세워진다', (tester) async {
    final size = await pumpMarker(tester, 1);
    expect(size.height, greaterThan(size.width));
  });
}
