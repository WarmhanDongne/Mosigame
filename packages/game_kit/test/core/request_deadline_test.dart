import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/time/request_deadline.dart';

void main() {
  const limit = Duration(seconds: 5);

  testWidgets('답이 오면 그 값으로 끝나고 타이머가 남지 않는다', (tester) async {
    expect(await RequestDeadline().wait(Future.value(3), limit), 3);
    await expectLater(
      RequestDeadline().wait(Future<int>.error('실패'), limit),
      throwsA('실패'),
    );
  });

  testWidgets('시간이 지나면 끝내고 늦게 온 답은 버린다', (tester) async {
    final late = Completer<int>();
    Object? error;
    unawaited(
      RequestDeadline()
          .wait(late.future, limit)
          .then<void>((_) {}, onError: (Object e) => error = e),
    );
    await tester.pump(limit - const Duration(milliseconds: 1));
    expect(error, isNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(error, isA<TimeoutException>());
    late.complete(1);
    await tester.pump();
  });

  testWidgets('취소하면 기다리던 것을 모두 바로 끝낸다', (tester) async {
    final deadline = RequestDeadline();
    var ended = 0;
    for (var i = 0; i < 2; i++) {
      unawaited(
        deadline
            .wait(Completer<int>().future, limit)
            .then<void>((_) {}, onError: (Object _) => ended++),
      );
    }
    deadline.cancel();
    await tester.pump();
    // 타이머가 하나라도 남으면 이 테스트가 끝날 때 실패합니다.
    expect(ended, 2);
  });
}
