// [turn_timeout.dart] 는 윷놀이 태블릿이 마감 시각에 시간 초과를 보내는 예약을 맡는 파일이다.
import 'package:game_kit/session/game_turn_timeout.dart';
import 'package:game_yut/src/view.dart';

/// 윷놀이 상태를 공용 예약([GameTurnTimeout])에 맞춰 넘깁니다.
class YutTurnTimeout {
  YutTurnTimeout(Future<Object?> Function() send)
    : _timeout = GameTurnTimeout(send);

  final GameTurnTimeout _timeout;

  /// 화면이 새 상태를 그릴 때마다 부릅니다. 같은 마감이면 예약을 그대로 둡니다.
  void sync(YutGameView game) => _timeout.sync(
    '${game.phase}:${game.round}',
    game.finished || game.paused ? 0 : game.deadlineAt,
  );

  void cancel() => _timeout.cancel();
}
