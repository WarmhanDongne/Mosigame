import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/widgets/game_metadata_badge.dart';

void main() {
  testWidgets('시간과 인원 배지는 요청한 48px 흰색 캡슐 스타일을 사용한다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: MosiColors.violet,
          body: Row(
            children: [
              Expanded(
                child: GameMetadataBadge(
                  key: ValueKey('time-badge'),
                  type: GameMetadataBadgeType.playTime,
                  value: '15',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: GameMetadataBadge(
                  key: ValueKey('players-badge'),
                  type: GameMetadataBadgeType.players,
                  value: '3–6',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final time = find.byKey(const ValueKey('time-badge'));
    final players = find.byKey(const ValueKey('players-badge'));
    expect(tester.getSize(time).height, 48);
    expect(tester.getSize(players).height, 48);
    expect(
      find.descendant(
        of: time,
        matching: find.byIcon(Icons.access_time_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: players, matching: find.byIcon(Icons.group_rounded)),
      findsOneWidget,
    );

    final container = tester.widget<Container>(
      find.descendant(of: time, matching: find.byType(Container)).first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.border!.top.width, 2.5);
    expect(decoration.border!.top.color, MosiColors.white);
    expect(decoration.borderRadius, BorderRadius.circular(999));

    final value = tester.widget<Text>(find.text('15'));
    expect(value.style?.fontSize, 20);
    expect(value.style?.fontWeight, FontWeight.w800);
    expect(value.style?.color, MosiColors.white);
    expect(find.text('15분'), findsNothing);
    expect(find.text('3–6명'), findsNothing);
  });

  testWidgets('좁은 게임 카드에서는 같은 비율로 줄어 넘치지 않는다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 52,
            height: 28,
            child: GameMetadataBadge(
              type: GameMetadataBadgeType.players,
              value: '4 · 6',
              color: MosiColors.navy,
              height: 28,
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(GameMetadataBadge)).height, 28);
    expect(tester.takeException(), isNull);
  });

  testWidgets('태블릿 Wrap 안에서는 필요한 너비만 차지한다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              GameMetadataBadge(
                key: ValueKey('wrap-time-badge'),
                type: GameMetadataBadgeType.playTime,
                value: '15',
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('wrap-time-badge'))).width,
      lessThan(120),
    );
  });

  test('지원 인원은 연속 범위와 떨어진 값을 숫자로 구분한다', () {
    final game = GameInfo.fromJson({
      'id': 'final_call',
      'name': '파이널콜',
      'minPlayers': 3,
      'maxPlayers': 6,
    });
    final yut = GameInfo.fromJson({
      'id': 'yut',
      'name': '윷놀이',
      'minPlayers': 4,
      'maxPlayers': 6,
    });

    expect(formatGamePlayerRangeValue(game), '3–6');
    expect(
      formatGamePlayerRangeValue(game, supportedPlayerCounts: const [6, 4]),
      '4 · 6',
    );
    expect(
      formatGamePlayerRangeValue(
        game,
        supportedPlayerCounts: const [3, 4, 5, 6],
      ),
      '3–6',
    );
    expect(formatGamePlayerRangeValue(yut), '2–4');
  });
}
