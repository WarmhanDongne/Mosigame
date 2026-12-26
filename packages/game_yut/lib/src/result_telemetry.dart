import 'package:flutter/widgets.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_yut/src/view.dart';

/// 끝까지 한 판의 결과 화면만 셉니다. 중간에 끝낸 판은 결과로 세지 않습니다.
Widget yutResultTelemetry(YutGameView game, Widget child) =>
    game.finishReason == 'winner'
    ? UsageTelemetryView.result(
        gameId: game.gameId,
        instance: game.startedAt,
        child: child,
      )
    : child;
