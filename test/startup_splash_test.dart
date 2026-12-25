import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/startup/startup_intro_painter.dart';
import 'package:project00/platform/startup/startup_splash.dart';
import 'package:project00/platform/theme/startup_intro_tokens.dart';

void main() {
  Widget host({
    bool exiting = false,
    StartupFailure? failure,
    VoidCallback? onExitDone,
    bool showPendingRetry = true,
    Future<bool> Function()? loadSeen,
    bool reduceMotion = false,
  }) => MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: StartupSplash(
          failure: failure,
          onRetry: () {},
          exiting: exiting,
          onExitDone: onExitDone ?? () {},
          showPendingRetry: showPendingRetry,
          loadSeen: loadSeen,
        ),
      ),
    ),
  );

  double secondsOf(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<StartupIntroPainter>()
      .single
      .seconds;

  for (final size in const [Size(390, 844), Size(1194, 834), Size(834, 1194)]) {
    testWidgets('시작 모션이 ${size.width.toInt()}폭에서 처음부터 끝까지 그려진다', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host());
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
      expect(secondsOf(tester), StartupIntroSpec.end);
    });
  }

  testWidgets('본 적이 있으면 뒷부분부터 시작한다', (tester) async {
    await tester.pumpWidget(host(loadSeen: () async => true));
    await tester.pump();
    expect(
      secondsOf(tester),
      greaterThanOrEqualTo(StartupIntroSpec.shortStart - .01),
    );
    await tester.pump(const Duration(milliseconds: 3400));
    expect(secondsOf(tester), StartupIntroSpec.end);
  });

  testWidgets('화면을 누르면 완성된 로고로 건너뛴다', (tester) async {
    await tester.pumpWidget(host());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byType(StartupSplash));
    await tester.pump();
    await tester.pump(StartupIntroSpec.skip);
    await tester.pump(const Duration(milliseconds: 20));
    expect(secondsOf(tester), StartupIntroSpec.end);
  });

  testWidgets('동작 줄이기에서는 완성된 로고만 보여 준다', (tester) async {
    await tester.pumpWidget(host(reduceMotion: true));
    expect(secondsOf(tester), StartupIntroSpec.end);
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
    await tester.pump(const Duration(milliseconds: 6700));
    await tester.pump(const Duration(milliseconds: 500));

    expect(exited, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('방 준비 중에는 부트 재시도 버튼을 표시하지 않는다', (tester) async {
    await tester.pumpWidget(host(showPendingRetry: false));
    await tester.pump(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(MosiButton), findsNothing);
  });
}
