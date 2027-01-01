import 'dart:async';

/// 서버 답을 정한 시간까지만 기다립니다.
///
/// `Future.timeout`은 화면이 닫혀도 정한 시간이 지날 때까지 타이머가 남습니다.
/// 기다리는 쪽이 사라질 때 [cancel]을 부르면 타이머를 바로 치우고, 기다리던
/// 호출은 시간이 다 된 것과 같은 [TimeoutException]으로 끝냅니다.
class RequestDeadline {
  final Map<Timer, void Function()> _waiting = <Timer, void Function()>{};

  Future<T> wait<T>(Future<T> request, Duration limit) {
    final result = Completer<T>();
    late final Timer timer;
    void settle(void Function() complete) {
      if (result.isCompleted) return;
      timer.cancel();
      _waiting.remove(timer);
      complete();
    }

    void expire() => settle(
      () => result.completeError(
        TimeoutException('Request deadline exceeded', limit),
      ),
    );
    timer = Timer(limit, expire);
    _waiting[timer] = expire;
    request.then(
      (value) => settle(() => result.complete(value)),
      onError: (Object error, StackTrace stackTrace) =>
          settle(() => result.completeError(error, stackTrace)),
    );
    return result.future;
  }

  void cancel() {
    for (final expire in _waiting.values.toList()) {
      expire();
    }
  }
}
