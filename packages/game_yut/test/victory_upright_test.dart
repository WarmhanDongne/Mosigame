import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/characters/character_top_art.dart';
import 'package:game_yut/src/hanok/stage.dart';
import 'package:game_yut/src/hanok/yard.dart';
import 'package:game_yut/src/view.dart';

void main() {
  testWidgets('승리 화면의 캐릭터는 기울지 않고 똑바로 선다', (tester) async {
    final game = YutGameView.fromPublic('yut', {
      'status': 'finished',
      'phase': 'finished',
      'finishReason': 'winner',
      'winnerUid': 'a',
      'round': 5,
      'turnUid': 'a',
      'finishOrder': const ['a', 'b'],
      'players': {
        for (final (i, uid) in const ['a', 'b'].indexed)
          uid: {
            'nickname': uid,
            'characterId': 'owl',
            'seatIndex': i,
            'team': const ['east', 'west'][i],
          },
      },
      'pieces': {
        for (final uid in const ['a', 'b'])
          uid: [
            for (var id = 0; id < 2; id++)
              {
                'id': id,
                'position': uid == 'a' ? 29 : 3,
                'path': uid == 'a' ? const [29] : const [1, 2, 3],
                'status': uid == 'a' ? 'finished' : 'onBoard',
              },
          ],
      },
    });
    final stage = YardStage()..receive(game);
    await tester.pumpWidget(
      MaterialApp(
        home: YutYard(stage: stage, game: game),
      ),
    );
    CharacterTopArt.instance.preload(const ['owl']);
    // 판과 캐릭터 그림을 실제로 읽고, 캐릭터가 다 커질 때까지 흘립니다.
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(stage.celebrating, isTrue);

    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(YutYard),
        matching: find.byType(CustomPaint),
      ),
    );
    final canvas = _AngleCanvas();
    paint.painter!.paint(canvas, const Size(1180, 820));
    // 이긴 캐릭터는 다른 말보다 나중에, 가장 크게 그립니다.
    final (width, angle) = canvas.images.last;
    expect(width, greaterThan(200));
    expect(angle, closeTo(0, .001));
    expect(canvas.images.any((image) => image.$2.abs() > .5), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    stage.dispose();
  });
}

/// 그림마다 그린 폭과 그때의 회전만 적습니다.
class _AngleCanvas extends Fake implements Canvas {
  final images = <(double, double)>[];
  final _stack = <double>[];
  double _angle = 0;

  @override
  void save() => _stack.add(_angle);
  @override
  void restore() => _angle = _stack.removeLast();
  @override
  void rotate(double radians) => _angle += radians;
  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint paint) =>
      images.add((dst.width, _angle));
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
