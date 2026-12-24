import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_kit/shared/widgets/time_up_warning.dart';

/// [now] 시계로 마감 [_deadline]까지 남은 시간을 세는 타이머를 그립니다.
Widget _host({
  required int Function() now,
  bool warnsTimeUp = true,
  Duration? warnThreshold,
  TimeUpWarningBuilder? warningBuilder,
}) {
  return MaterialApp(
    home: Scaffold(
      body: GameTurnCountdown(
        expiresAt: _deadline,
        nowMillis: now,
        warnsTimeUp: warnsTimeUp,
        warnThreshold: warnThreshold ?? MosiTimeUpWarning.threshold,
        warningBuilder: warningBuilder,
        builder: (_, _) => const SizedBox(),
      ),
    ),
  );
}

const _deadline = 100000;

final Finder _sharedFlash = find.byWidgetPredicate(
  (widget) => widget is ColoredBox && widget.color == MosiTimeUpWarning.flash,
);

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> _tearDown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  test('기본 경고 시작점은 공용 5초 그대로다', () {
    expect(MosiTimeUpWarning.threshold, const Duration(seconds: 5));
    final countdown = GameTurnCountdown(
      expiresAt: 0,
      builder: (_, _) => const SizedBox(),
    );
    expect(countdown.warnThreshold, MosiTimeUpWarning.threshold);
    expect(countdown.warningBuilder, isNull);
  });

  testWidgets('옵션 없이 쓰는 다른 게임은 6초에 꺼지고 5초에 공용 경고가 켜진다', (tester) async {
    var left = 6000;
    await tester.pumpWidget(_host(now: () => _deadline - left));
    await _settle(tester);
    expect(_sharedFlash, findsNothing);

    left = 5000;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(_sharedFlash, findsOneWidget);

    await _tearDown(tester);
    expect(_sharedFlash, findsNothing);
  });

  testWidgets('기본값은 10초가 남아도 켜지지 않는다', (tester) async {
    await tester.pumpWidget(_host(now: () => _deadline - 10000));
    await _settle(tester);
    expect(_sharedFlash, findsNothing);
    await _tearDown(tester);
  });

  testWidgets('warnThreshold 10초면 11초에 꺼지고 10초에 켜진다', (tester) async {
    var left = 11000;
    await tester.pumpWidget(
      _host(
        now: () => _deadline - left,
        warnThreshold: const Duration(seconds: 10),
      ),
    );
    await _settle(tester);
    expect(_sharedFlash, findsNothing);

    left = 10000;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(_sharedFlash, findsOneWidget);

    // 0초(시간 초과)에는 걷습니다.
    left = 0;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(_sharedFlash, findsNothing);
    await _tearDown(tester);
  });

  testWidgets('warningBuilder는 공용 연출 대신 그려지고 초마다 새로 붙는다', (tester) async {
    var left = 4000;
    final starts = <int>[];
    await tester.pumpWidget(
      _host(
        now: () => _deadline - left,
        warningBuilder: (_, seconds) =>
            _Probe(seconds: seconds, starts: starts),
      ),
    );
    await _settle(tester);
    expect(_sharedFlash, findsNothing);
    expect(find.byType(_Probe), findsOneWidget);
    // 조작을 막지 않습니다.
    expect(
      find.ancestor(
        of: find.byType(_Probe),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsWidgets,
    );

    left = 3000;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(starts, [4, 3]);
    await _tearDown(tester);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({required this.seconds, required this.starts});

  final int seconds;
  final List<int> starts;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.starts.add(widget.seconds);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
