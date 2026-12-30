// #291: 태블릿 링 경고와 화면 번쩍임이 같은 10초([ElevenV2RingMotion.warnFrom])에 켜진다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';
import 'package:game_kit/shared/widgets/time_up_warning.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'screen_fixtures.dart';

Widget _host(int elapsedMs) => MaterialApp(
  home: Scaffold(
    body: ElevenTabletBoardView(
      game: tabletFixture(
        ElevenTabletScreen.t04FirstChoosing,
        elapsedMs: elapsedMs,
      ),
      screen: ElevenTabletScreen.t04FirstChoosing,
      onPick: (_) {},
      rules: (_) => const SizedBox(),
      settings: (_) => const SizedBox(),
      onRestart: () {},
      onHome: () {},
      animate: false,
    ),
  ),
);

void main() {
  testWidgets('태블릿 링 타이머는 10초 기준과 P05-W 번쩍임을 쓴다', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sharedFlash = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox && widget.color == MosiTimeUpWarning.flash,
    );

    // 12초 남음: 아직 경고 없음.
    await tester.pumpWidget(_host(48000));
    await tester.pump();
    final countdown = tester.widget<GameTurnCountdown>(
      find.byType(GameTurnCountdown),
    );
    expect(countdown.warnsTimeUp, isTrue);
    expect(countdown.warnThreshold, ElevenV2RingMotion.warnFrom);
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);

    // 9초 남음: 링 경고와 같은 구간에 P05-W 번쩍임이 깔리고 공용 5초 연출은 없다.
    await tester.pumpWidget(_host(51000));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ElevenTimeWarningFlash), findsOneWidget);
    expect(sharedFlash, findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(find.byType(ElevenTimeWarningFlash), findsNothing);
  });
}
