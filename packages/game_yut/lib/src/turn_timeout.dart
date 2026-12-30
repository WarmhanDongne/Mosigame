// [turn_timeout.dart] 는 윷놀이 태블릿이 마감 시각에 시간 초과를 보내는 예약을 맡는 파일이다.
import 'dart:async';

import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_yut/src/timing.dart';
import 'package:game_yut/src/view.dart';

/// 마감이 지나면 시간 초과를 보냅니다(진행용 태블릿 전용).
///
/// 마감은 서버 시각이라 [ServerClock]으로 잽니다. 기기 시계로 재면 시계가 빠른
/// 태블릿이 마감 전에 보내고, 서버가 무시한 뒤 차례가 멈춥니다. 보낸 뒤에도 같은
/// 마감이 그대로면 [YutTiming.timeoutAttempts]번까지 다시 보냅니다.
class YutTurnTimeout {
  YutTurnTimeout(this._send);

  final Future<Object?> Function() _send;
  Timer? _timer;
  String? _key;
  int _attempts = 0;

  /// 화면이 새 상태를 그릴 때마다 부릅니다. 같은 마감이면 예약을 그대로 둡니다.
  void sync(YutGameView game) {
    if (game.finished || game.paused || game.deadlineAt <= 0) {
      cancel();
      return;
    }
    final key = '${game.phase}:${game.round}:${game.deadlineAt}';
    if (_key == key) return;
    _key = key;
    _attempts = 0;
    _waitForDeadline(key, game.deadlineAt);
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _key = null;
  }

  void _waitForDeadline(String key, int deadlineAt) => _arm(
    ServerClock.remainingUntil(deadlineAt) + YutTiming.timeoutGrace,
    key,
    deadlineAt,
  );

  void _arm(Duration wait, String key, int deadlineAt) {
    _timer?.cancel();
    _timer = Timer(wait, () => unawaited(_fire(key, deadlineAt)));
  }

  Future<void> _fire(String key, int deadlineAt) async {
    // 보정값을 받기 전에는 마감이 정말 지났는지 알 수 없습니다.
    if (!ServerClock.hasSynced) {
      _arm(YutTiming.timeoutRetry, key, deadlineAt);
      return;
    }
    // 예약한 뒤에 보정값이 바뀌었으면 남은 만큼 더 기다립니다.
    if (!ServerClock.hasPassed(deadlineAt)) {
      _waitForDeadline(key, deadlineAt);
      return;
    }
    _attempts++;
    await _send();
    // 새 마감이 도착했거나 화면이 닫혔으면 끝난 예약입니다.
    if (_key != key || _attempts >= YutTiming.timeoutAttempts) return;
    _arm(YutTiming.timeoutRetry, key, deadlineAt);
  }
}
