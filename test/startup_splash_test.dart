import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/startup/startup_splash.dart';

void main() {
  Widget host({
    bool exiting = false,
    StartupFailure? failure,
    VoidCallback? onExitDone,
    bool showPendingRetry = true,
  }) => MaterialApp(
    home: StartupSplash(
      failure: failure,
      onRetry: () {},
      exiting: exiting,
      onExitDone: onExitDone ?? () {},
      showPendingRetry: showPendingRetry,
    ),
  );

  testWidgets('막대 진입과 회전 타임라인이 모든 구간에서 오버플로 없이 그려진다', (tester) async {
    await tester.pumpWidget(host());
    for (final duration in const [
      Duration(milliseconds: 100),
      Duration(milliseconds: 400),
      Duration(milliseconds: 800),
      Duration(milliseconds: 1100),
      Duration(milliseconds: 2100),
      Duration(milliseconds: 2800),
      Duration(milliseconds: 3300),
    ]) {
      await tester.pump(duration);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('준비 실패 화면은 재시도 버튼과 함께 표시된다', (tester) async {
    await tester.pumpWidget(host(failure: StartupFailure.network));

    expect(find.byType(MosiBalancedText), findsNWidgets(2));
    expect(find.byType(MosiButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('준비 완료 뒤 인트로가 끝나면 종료 콜백을 호출한다', (tester) async {
    var exited = false;
    await tester.pumpWidget(
      host(exiting: true, onExitDone: () => exited = true),
    );
    await tester.pump(const Duration(milliseconds: 3300));
    await tester.pump(const Duration(milliseconds: 500));

    expect(exited, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('방 준비 중에는 부트 재시도 버튼을 표시하지 않는다', (tester) async {
    await tester.pumpWidget(host(showPendingRetry: false));
    await tester.pump(const Duration(seconds: 9));
    expect(find.byType(MosiButton), findsNothing);
  });
}
