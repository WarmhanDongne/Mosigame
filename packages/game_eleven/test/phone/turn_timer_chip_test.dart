// #291: 휴대폰 타이머 칩(ElevenPhoneTurnTimerChip)과 P05-W 10초 경고.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/widgets/turn_timer_chip.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

const _deadline = 1000000;

Widget _host({
  required int Function() now,
  bool visible = true,
  bool reduceMotion = false,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  home: Scaffold(
    body: Center(
      child: ElevenPhoneTurnTimerChip(
        turnDeadlineAt: _deadline,
        visible: visible,
        nowMillis: now,
      ),
    ),
  ),
);

Color _chipColor(WidgetTester tester) {
  final box = tester.widget<Container>(
    find.ancestor(of: find.bySubtype<Text>(), matching: find.byType(Container)),
  );
  return (box.decoration! as BoxDecoration).color!;
}

double _chipScale(WidgetTester tester) => tester
    .widget<Transform>(
      find.ancestor(
        of: find.bySubtype<Text>(),
        matching: find.byType(Transform),
      ),
    )
    .transform
    .getMaxScaleOnAxis();

double _flashOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.byType(ElevenTimeWarningFlash),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> _tearDown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  test('경고 구간은 화면에 보이는 1–10초다', () {
    expect(ElevenV2RingMotion.warnFrom, const Duration(seconds: 10));
    expect(ElevenV2TimeWarnMotion.isWarning(null), isFalse);
    expect(ElevenV2TimeWarnMotion.isWarning(Duration.zero), isFalse);
    expect(
      ElevenV2TimeWarnMotion.isWarning(const Duration(milliseconds: 1)),
      isTrue,
    );
    expect(
      ElevenV2TimeWarnMotion.isWarning(const Duration(seconds: 10)),
      isTrue,
    );
    expect(
      ElevenV2TimeWarnMotion.isWarning(const Duration(milliseconds: 10001)),
      isFalse,
    );
  });

  test('번쩍임 불투명도는 0 → (8%) 1 → (42%) 0', () {
    expect(ElevenV2TimeWarnMotion.flashOpacity(0), 0);
    expect(ElevenV2TimeWarnMotion.flashOpacity(0.04), closeTo(0.5, 1e-9));
    expect(ElevenV2TimeWarnMotion.flashOpacity(0.08), closeTo(1, 1e-9));
    expect(ElevenV2TimeWarnMotion.flashOpacity(0.25), closeTo(0.5, 1e-9));
    expect(ElevenV2TimeWarnMotion.flashOpacity(0.42), 0);
    expect(ElevenV2TimeWarnMotion.flashOpacity(0.9), 0);
  });

  testWidgets('내 차례가 아니면 칩도 경고도 없다', (tester) async {
    await tester.pumpWidget(_host(now: () => _deadline - 5000, visible: false));
    await _settle(tester);
    expect(find.bySubtype<Text>(), findsNothing);
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('15초는 평소 칩, 10초부터 칩 맥박과 화면 번쩍임이 1초마다 켜진다', (tester) async {
    var left = 15000;
    await tester.pumpWidget(_host(now: () => _deadline - left));
    await _settle(tester);
    expect(find.text('0:15'), findsOneWidget);
    expect(_chipColor(tester), ElevenRoomColors.clockWell);
    expect(_chipScale(tester), 1);
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);

    // 11초: 아직 경고 없음.
    left = 11000;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.text('0:11'), findsOneWidget);
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);

    // 10초: 칩은 흰 바탕·1.22배에서 시작하고 화면 번쩍임이 깔린다.
    left = 10000;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('0:10'), findsOneWidget);
    expect(_chipColor(tester), ElevenRoomColors.white);
    expect(_chipScale(tester), closeTo(1.22, 1e-6));
    await tester.pump();
    expect(find.byType(ElevenTimeWarningFlash), findsOneWidget);

    // 80ms: 번쩍임 최고점. 400ms: 칩은 흰 바탕 그대로 1배로 돌아오고 번쩍임은 거의 꺼짐.
    await tester.pump(const Duration(milliseconds: 78));
    expect(_flashOpacity(tester), greaterThan(0.9));
    await tester.pump(const Duration(milliseconds: 340));
    expect(_chipColor(tester), ElevenRoomColors.white);
    expect(_chipScale(tester), closeTo(1, 1e-6));
    expect(_flashOpacity(tester), lessThan(0.1));

    // 다음 초: 다시 한 번 맥박.
    left = 9000;
    await tester.pump(const Duration(milliseconds: 582));
    await tester.pump();
    expect(find.text('0:09'), findsOneWidget);
    expect(_chipColor(tester), ElevenRoomColors.white);

    // 0:00(시간 초과): 경고를 걷는다. 자동 제출(P06)은 화면 상태가 처리한다.
    left = 0;
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.text('0:00'), findsOneWidget);
    expect(_chipColor(tester), ElevenRoomColors.clockWell);
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('동작 줄이기면 칩과 번쩍임이 움직이지 않고 고정된다', (tester) async {
    await tester.pumpWidget(
      _host(now: () => _deadline - 5000, reduceMotion: true),
    );
    await _settle(tester);
    expect(_chipColor(tester), ElevenRoomColors.white);
    expect(_chipScale(tester), 1);
    final fixed = _flashOpacity(tester);
    expect(fixed, ElevenV2TimeWarnMotion.flashReducedOpacity);
    await tester.pump(const Duration(milliseconds: 300));
    expect(_chipColor(tester), ElevenRoomColors.white);
    expect(_flashOpacity(tester), fixed);
    await _tearDown(tester);
  });
}
