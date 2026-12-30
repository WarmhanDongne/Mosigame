import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_kit/localization/game_locale.dart';

import '../support/eleven_test_support.dart';
import 'rule_summary_support.dart';
import 'screen_fixtures.dart';

void main() {
  setUpAll(() async {
    await loadElevenTestFonts();
    await loadRuleSummaryFont();
  });

  Future<void> capture(
    WidgetTester tester,
    PhoneCase fixture,
    String name, {
    Size size = const Size(844, 390),
    double turnProgress = 1,
    bool rules = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: ElevenNoirColors.table,
          body: Stack(
            children: [
              Positioned.fill(
                child: ElevenPhoneNoirView(
                  game: fixture.game,
                  uid: fixture.uid,
                  screen: fixture.screen,
                  stage: fixture.stage,
                  selected: fixture.selected,
                  submitting: false,
                  onSelect: (_) {},
                  onSubmit: () {},
                  onExit: () {},
                  rules: (_) => const SizedBox(),
                  turnProgress: turnProgress,
                ),
              ),
              // 규칙(?) 버튼으로 연 상태: 딤 .86 위 가운데 요약판입니다.
              if (rules) ...[
                const Positioned.fill(
                  child: ColoredBox(color: elevenRuleBarrier),
                ),
                const Positioned.fill(child: ElevenPhoneRuleSummary()),
              ],
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await captureElevenReview(
      tester,
      rules ? find.byType(Scaffold) : find.byType(ElevenPhoneNoirView),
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

  // #292 상단 줄: 두 사람 프로필 점수 칩과 긴 상태 문구(언어별) 맞춤 확인용입니다.
  for (final (locale, tag) in [
    (const Locale('ko'), 'ko'),
    (const Locale('en'), 'en'),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      'zhHans',
    ),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      'zhHant',
    ),
  ]) {
    for (final id in ['P05', 'P06', 'P07']) {
      testWidgets('$id-topbar-$tag review', (tester) async {
        GameLocale.current = locale;
        addTearDown(() => GameLocale.current = const Locale('ko'));
        await capture(
          tester,
          phoneCases.firstWhere((item) => item.id == id),
          '$id-topbar-$tag',
        );
      }, skip: !elevenReviewEnabled);
    }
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

  // 휴대폰 규칙 요약판(룰북 B안)을 게임 화면 844×390 위에 연 상태입니다.
  for (final (id, name) in [
    ('P02', 'P-Rules-my-turn'),
    ('P04', 'P-Rules-their-turn'),
  ]) {
    testWidgets('$name review', (tester) async {
      await capture(
        tester,
        phoneCases.firstWhere((item) => item.id == id),
        name,
        rules: true,
      );
    }, skip: !elevenReviewEnabled);
  }
}
