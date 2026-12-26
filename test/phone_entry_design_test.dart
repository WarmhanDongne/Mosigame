import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';

void main() {
  testWidgets('휴대폰 로비 단계는 기존 화면을 밀지 않고 앱 기본 대각 와이프로 덮는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            key: const ValueKey('phone-flow-origin'),
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  PhoneFlowRoute<void>(
                    builder: (_) => const Scaffold(
                      key: ValueKey('phone-flow-next'),
                      body: SizedBox.expand(),
                    ),
                  ),
                ),
                child: const Text('다음'),
              ),
            ),
          ),
        ),
      ),
    );
    final originBefore = tester.getRect(
      find.byKey(const ValueKey('phone-flow-origin')),
    );

    await tester.tap(find.text('다음'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    final next = find.byKey(const ValueKey('phone-flow-next'));
    expect(
      find.ancestor(
        of: next,
        matching: find.byKey(const Key('mosi-page-wipe')),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: next, matching: find.byType(FadeTransition)),
      findsNothing,
    );
    expect(
      find.ancestor(of: next, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('phone-flow-origin'))),
      originBefore,
    );

    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
  });

  testWidgets('빠른 연속 배경 변경은 진행 중 경계를 튀게 하지 않고 마지막 색을 이어서 덮는다', (tester) async {
    var color = MosiColors.violet;
    late StateSetter changeColor;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            changeColor = setState;
            return PhoneBackgroundWipe(
              color: color,
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );

    changeColor(() => color = MosiColors.lime);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final firstReveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(firstReveal.color, MosiColors.lime);
    expect(firstReveal.progress, inExclusiveRange(0, 1));

    changeColor(() => color = MosiColors.coral);
    await tester.pump();
    expect(
      tester
          .widget<PhoneBackgroundReveal>(
            find.byKey(const Key('phone-background-wipe-reveal')),
          )
          .color,
      MosiColors.lime,
    );
    await tester.pump(const Duration(milliseconds: 460));
    await tester.pump(const Duration(milliseconds: 100));

    final queuedReveal = tester.widget<PhoneBackgroundReveal>(
      find.byKey(const Key('phone-background-wipe-reveal')),
    );
    expect(queuedReveal.color, MosiColors.coral);
    expect(queuedReveal.progress, inExclusiveRange(0, 1));
    expect(
      tester
          .widget<ColoredBox>(
            find.byKey(const Key('phone-background-wipe-base')),
          )
          .color,
      MosiColors.lime,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });
}
