import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_yut/src/view.dart';
import 'package:game_yut/src/widgets.dart';

void main() {
  testWidgets('윷놀이는 승부가 난 결과 화면만 게임 이름과 함께 센다', (tester) async {
    final sent = <(String, Object?, String?)>[];
    UsageTelemetry.sink = (event, {parameters = const {}, onceKey}) async =>
        sent.add((event.name, parameters['game_id'], onceKey));
    addTearDown(() => UsageTelemetry.sink = null);

    for (final (game, reason) in const [
      ('yut', 'winner'),
      ('strategy_yut', 'winner'),
      ('strategy_yut_edition', 'winner'),
      ('yut', 'manual'),
    ]) {
      final view = YutGameView.fromPublic(game, {
        'status': 'finished',
        'finishReason': reason,
        'startedAt': 1000,
      });
      await tester.pumpWidget(yutResultTelemetry(view, const SizedBox()));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
    }

    expect(sent, const [
      ('game_result_view', 'yut', 'yut/1000/result'),
      ('game_result_view', 'strategy_yut', 'strategy_yut/1000/result'),
      (
        'game_result_view',
        'strategy_yut_edition',
        'strategy_yut_edition/1000/result',
      ),
    ]);
  });
}
