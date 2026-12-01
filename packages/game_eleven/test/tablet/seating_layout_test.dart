// ELEVEN 자리 배치 화면이 시안(SeatEleven·SeatElevenPortrait)대로 놓이는지,
// 여러 태블릿 크기에서 요소가 잘리거나 겹치지 않는지 확인합니다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_eleven.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/services/player_layout_factory.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';
import 'package:game_kit/player_layouts/widgets/player_layout_editor.dart';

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
  bool get isPlayer => true;
  @override
  bool get isActive => true;
  @override
  String get status => 'active';
}

/// 상단 줄(여백 12 + 높이 48) + 간격 12. 편집기의 콘텐츠 판 시작 높이입니다.
const double _boardTop = 72;

void main() {
  const game = ElevenGame();

  const sizes = {
    'iPad Pro 11 가로 (시안)': Size(1194, 834),
    'iPad Pro 11 세로 (시안)': Size(834, 1194),
    'iPad Pro 13 가로': Size(1366, 1024),
    'iPad Pro 13 세로': Size(1024, 1366),
    'iPad mini 가로': Size(1133, 744),
    'iPad mini 세로': Size(744, 1133),
    'iPad 10세대 가로': Size(1180, 820),
    'iPad 10세대 세로': Size(820, 1180),
    'Android 10인치 가로': Size(1280, 800),
    'Android 10인치 세로': Size(800, 1280),
    'Android 7인치 가로': Size(1024, 600),
    'Android 7인치 세로': Size(600, 1024),
    '세로로 긴 창 (iPadOS 창·분할 화면)': Size(507, 834),
    '가로로 낮은 창': Size(1194, 560),
  };

  Future<void> pumpSeating(WidgetTester tester, Size screen) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 실제 런처(tablet_game_launcher.dart)가 넘기는 ELEVEN 값과 같습니다.
    await tester.pumpWidget(
      MaterialApp(
        home: PlayerLayoutEditor(
          initialLayout: PlayerLayoutFactory.create(const [
            _Player('Pot', 0),
            _Player('김하준', 1),
          ]),
          tableColor: game.tableColor,
          seatTheme: MosiSeatTheme.of(game.id),
          slotPositionsBuilder: game.layoutSeatPositionsBuilder,
          tabletMarkerQuarterTurns: game.layoutTabletMarkerQuarterTurns,
          showSeatLayoutTools: game.layoutShowsSeatTools,
          edgeMargin: game.layoutEdgeMargin,
          onPrepare: (_) async => false,
          onComplete: (_) {},
          onCancel: () async => true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  }

  test('ELEVEN은 섞기·모서리 버튼을 숨기고 여백 24, 태블릿 표시는 회전 없음', () {
    expect(game.layoutShowsSeatTools, isFalse);
    expect(game.layoutEdgeMargin, 24);
    expect(game.layoutTabletMarkerQuarterTurns, 0);
    expect(game.layoutSeatPositionsBuilder, isNotNull);
  });

  for (final entry in sizes.entries) {
    final screen = entry.value;

    testWidgets('${entry.key}: 시안대로 놓이고 잘리거나 겹치지 않는다', (tester) async {
      await pumpSeating(tester, screen);

      // 1. 섞기·모서리 자리 버튼이 없다.
      expect(find.text('섞기'), findsNothing);
      expect(find.text('모서리 자리'), findsNothing);
      expect(find.byKey(const Key('seat-layout-mode-toggle')), findsNothing);

      final back = tester.getRect(find.byKey(const Key('seat-layout-back')));
      final pill = tester.getRect(
        find.byKey(const Key('seat-layout-hint-pill')),
      );
      final done = tester.getRect(find.byKey(const Key('seat-layout-done')));
      final seat0 = tester.getRect(find.byKey(const ValueKey('Pot')));
      final seat1 = tester.getRect(find.byKey(const ValueKey('김하준')));
      final markerFinder = find.ancestor(
        of: find.text('태블릿'),
        matching: find.byType(RotatedBox),
      );
      final marker = tester.getRect(markerFinder);

      // 2. 안내 알약은 화면 가운데, 대기실·설정 완료는 가장자리에서 같은 여백.
      expect(pill.center.dx, closeTo(screen.width / 2, 0.5));
      expect(back.left, closeTo(24, 0.5));
      expect(screen.width - done.right, closeTo(24, 0.5));
      expect(screen.height - done.bottom, closeTo(24, 0.5));

      // 2. 이름 카드–테이블–이름 카드 간격이 같다(시안 화면에서는 44).
      final board = Size(screen.width, screen.height - _boardTop);
      final diameter = seatingTableDiameter(board);
      const theme = MosiSeatTheme.eleven;
      final tableCenterY =
          _boardTop + board.height / 2 + diameter * theme.tableDy;
      final tableRadius = diameter * theme.tableFit / 2;
      final topGap = (tableCenterY - tableRadius) - seat1.bottom;
      final bottomGap = seat0.top - (tableCenterY + tableRadius);
      expect(topGap, closeTo(bottomGap, 0.5));
      expect(topGap, greaterThan(0));
      if (screen == const Size(1194, 834)) {
        expect(topGap, closeTo(44, 0.5));
      }
      // seat 0은 아래, seat 1은 위(게임 판과 같은 방향). 둘 다 가운데 줄.
      expect(seat0.top, greaterThan(seat1.bottom));
      expect(seat0.center.dx, closeTo(screen.width / 2, 0.5));
      expect(seat1.center.dx, closeTo(screen.width / 2, 0.5));

      // 3. 태블릿 표시는 회전 없이 가로로 놓이고, 글자도 돌지 않는다.
      expect(tester.widget<RotatedBox>(markerFinder).quarterTurns, 0);
      expect(marker.width, greaterThan(marker.height));
      final label = tester.getRect(find.text('태블릿'));
      expect(label.width, greaterThan(label.height));

      // 5. 모든 요소가 화면 안에 있고 서로 겹치지 않는다.
      final screenRect = Offset.zero & screen;
      final parts = {
        '대기실': back,
        '안내': pill,
        '설정 완료': done,
        '자리 0': seat0,
        '자리 1': seat1,
        '태블릿 표시': marker,
      };
      for (final part in parts.entries) {
        expect(
          screenRect.intersect(part.value),
          part.value,
          reason: '${part.key}이(가) 화면 밖으로 나갔습니다: ${part.value}',
        );
      }
      final names = parts.keys.toList();
      for (var i = 0; i < names.length; i++) {
        for (var j = i + 1; j < names.length; j++) {
          final a = parts[names[i]]!;
          final b = parts[names[j]]!;
          expect(
            a.overlaps(b),
            isFalse,
            reason: '${names[i]}와(과) ${names[j]}이(가) 겹칩니다: $a / $b',
          );
        }
      }
    });
  }
}
