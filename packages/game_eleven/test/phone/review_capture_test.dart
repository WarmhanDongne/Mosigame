import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

void main() {
  setUpAll(loadElevenTestFonts);

  Future<void> capture(
    WidgetTester tester,
    PhoneCase fixture,
    String name, {
    Size size = const Size(844, 390),
    double turnProgress = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: ElevenNoirColors.table,
          body: ElevenPhoneNoirView(
            game: fixture.game,
            uid: fixture.uid,
            screen: fixture.screen,
            stage: fixture.stage,
            selected: fixture.selected,
            submitting: false,
            onSelect: (_) {},
            onSubmit: () {},
            onExit: () {},
            onRules: () {},
            turnProgress: turnProgress,
          ),
        ),
      ),
    );
    await tester.pump();
    await captureElevenReview(
      tester,
      find.byType(ElevenPhoneNoirView),
      lane: 'v2-lane-a',
      name: name,
    );
  }

  for (final fixture in phoneCases) {
    testWidgets('${fixture.id} review', (tester) async {
      await capture(tester, fixture, fixture.id);
    }, skip: !elevenReviewEnabled);
  }

  for (final (id, name) in [('P03', 'P03-D'), ('P05', 'P05-C')]) {
    testWidgets('$name review', (tester) async {
      await capture(
        tester,
        phoneCases.firstWhere((item) => item.id == id),
        name,
      );
    }, skip: !elevenReviewEnabled);
  }

  for (final (id, name) in [
    ('P02', 'P02-small'),
    ('P05', 'P05-small'),
    ('P03', 'P03-D-small'),
  ]) {
    testWidgets('$name review', (tester) async {
      await capture(
        tester,
        phoneCases.firstWhere((item) => item.id == id),
        name,
        size: const Size(667, 375),
      );
    }, skip: !elevenReviewEnabled);
  }

  for (final ms in [0, 250, 500, 700]) {
    testWidgets('P-Turn-$ms review', (tester) async {
      final fixture = phoneCases.firstWhere((item) => item.id == 'P05');
      await capture(
        tester,
        fixture,
        'P-Turn-${ms.toString().padLeft(5, '0')}',
        turnProgress: (ms / 500).clamp(0, 1),
      );
    }, skip: !elevenReviewEnabled);
  }
}
