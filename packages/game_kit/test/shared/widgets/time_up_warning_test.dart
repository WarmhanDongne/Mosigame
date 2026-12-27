import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/time_up_warning.dart';

void main() {
  testWidgets('빨간 경고는 남은 초가 바뀔 때마다 한 번만 깜빡인다', (tester) async {
    final seconds = ValueNotifier<int?>(null);
    final revision = ValueNotifier<int>(0);
    final warning = TimeUpWarningOverlay();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      warning.dispose();
      seconds.dispose();
      revision.dispose();
    });

    await tester.pumpWidget(
      _WarningHarness(seconds: seconds, revision: revision, warning: warning),
    );

    seconds.value = 5;
    await tester.pump();
    await tester.pump();
    expect(_flashBox, findsOneWidget);
    expect(_flashOpacity(tester), closeTo(0.04, 0.001));

    await tester.pump(const Duration(milliseconds: 200));
    expect(_flashOpacity(tester), greaterThan(0.04));

    await tester.pump(MosiTimeUpWarning.pulseDuration);
    expect(_flashOpacity(tester), closeTo(0.04, 0.001));

    // 같은 초에서 부모만 다시 그려져도 경고가 다시 시작하면 안 됩니다.
    revision.value += 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_flashOpacity(tester), closeTo(0.04, 0.001));

    // 숫자가 다음 초로 바뀌는 순간에만 새 경고가 한 번 시작됩니다.
    seconds.value = 4;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_flashOpacity(tester), greaterThan(0.04));

    seconds.value = 0;
    await tester.pump();
    await tester.pump();
    expect(_flashBox, findsNothing);
  });

  testWidgets('11초 이상과 비활성 상태에서는 경고를 표시하지 않는다', (tester) async {
    final seconds = ValueNotifier<int?>(11);
    final revision = ValueNotifier<int>(0);
    final warning = TimeUpWarningOverlay();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      warning.dispose();
      seconds.dispose();
      revision.dispose();
    });

    await tester.pumpWidget(
      _WarningHarness(seconds: seconds, revision: revision, warning: warning),
    );
    await tester.pump();
    expect(_flashBox, findsNothing);

    seconds.value = 10;
    await tester.pump();
    await tester.pump();
    expect(_flashBox, findsOneWidget);

    revision.value = -1;
    await tester.pump();
    await tester.pump();
    expect(_flashBox, findsNothing);
  });

  testWidgets('동작 줄이기 설정에서는 깜빡이지 않고 고정 경고를 유지한다', (tester) async {
    final seconds = ValueNotifier<int?>(5);
    final revision = ValueNotifier<int>(0);
    final warning = TimeUpWarningOverlay();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      warning.dispose();
      seconds.dispose();
      revision.dispose();
    });

    await tester.pumpWidget(
      _WarningHarness(
        seconds: seconds,
        revision: revision,
        warning: warning,
        disableAnimations: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    final fixedOpacity = _flashOpacity(tester);

    await tester.pump(MosiTimeUpWarning.pulseDuration);
    expect(_flashOpacity(tester), fixedOpacity);

    seconds.value = 4;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_flashOpacity(tester), fixedOpacity);
  });
}

final Finder _flashBox = find.byWidgetPredicate(
  (widget) => widget is ColoredBox && widget.color == MosiTimeUpWarning.flash,
);

double _flashOpacity(WidgetTester tester) {
  final opacity = find
      .ancestor(of: _flashBox, matching: find.byType(Opacity))
      .first;
  return tester.widget<Opacity>(opacity).opacity;
}

class _WarningHarness extends StatelessWidget {
  const _WarningHarness({
    required this.seconds,
    required this.revision,
    required this.warning,
    this.disableAnimations = false,
  });

  final ValueNotifier<int?> seconds;
  final ValueNotifier<int> revision;
  final TimeUpWarningOverlay warning;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      home: ValueListenableBuilder<int>(
        valueListenable: revision,
        builder: (context, revisionValue, _) {
          return ValueListenableBuilder<int?>(
            valueListenable: seconds,
            builder: (context, secondsValue, _) {
              final enabled = revisionValue >= 0;
              warning.update(
                context,
                secondsValue == null ? null : Duration(seconds: secondsValue),
                enabled: enabled,
              );
              return const SizedBox.expand();
            },
          );
        },
      ),
    );
  }
}
