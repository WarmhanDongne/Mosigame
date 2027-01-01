import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/animations/room_show.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_kit/core/constants/room_character.dart';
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
    bool rules = false,
    ElevenRoomShow? show,
    bool submitting = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: ElevenRoomColors.wall,
          body: Stack(
            children: [
              Positioned.fill(
                child: ElevenPhoneNoirView(
                  game: fixture.game,
                  uid: fixture.uid,
                  screen: fixture.screen,
                  stage: fixture.stage,
                  selected: fixture.selected,
                  submitting: submitting,
                  show: show,
                  onSelect: (_) {},
                  onSubmit: () {},
                  onExit: () {},
                  rules: (_) => const SizedBox(),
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
    final context = tester.element(find.byType(ElevenPhoneNoirView));
    await tester.runAsync(
      () => Future.wait([
        for (final asset in [
          roomCharacterById('bear').topAssetPath!,
          roomCharacterById('bear').turnAssetPath!,
        ])
          precacheImage(AssetImage(asset), context),
      ]),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await captureElevenReview(
      tester,
      rules ? find.byType(Scaffold) : find.byType(ElevenPhoneNoirView),
      lane: 'phone',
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

  // 시작 인트로의 한순간들입니다. 태블릿과 같은 시각입니다.
  for (final (size, tag) in const [
    (Size(844, 390), ''),
    (Size(667, 375), '-small'),
  ]) {
    for (final at in [.2, .6, 1.2, 1.5, 2.15, 2.75, 3.3, 3.6, 4.2]) {
      testWidgets('intro$tag $at review', (tester) async {
        await capture(
          tester,
          phoneCases.firstWhere((item) => item.id == 'G1'),
          'intro$tag-${(at * 100).round().toString().padLeft(3, '0')}',
          size: size,
          show: ElevenRoomShow()
            ..startIntro()
            ..advance(at),
        );
      }, skip: !elevenReviewEnabled);
    }
  }

  // 끙끙 밀기·시간 초과 밀기·내려오기의 한순간들입니다.
  final p02 = phoneCases.firstWhere((item) => item.id == 'P02');
  for (final at in [.05, .3, .55, .75, 1.0, 1.35, 1.6, 1.7]) {
    testWidgets('push $at review', (tester) async {
      final show = ElevenRoomShow()
        ..startPush(
          ElevenRoomPush(value: 7, from: const ElevenHandOrder().centerOf(7)),
          animate: true,
        )
        ..advance(at);
      await capture(
        tester,
        p02,
        'push-${(at * 100).round().toString().padLeft(3, '0')}',
        show: show,
        submitting: true,
      );
    }, skip: !elevenReviewEnabled);
  }
  for (final at in [.2, .4, .5, .62]) {
    testWidgets('arrive $at review', (tester) async {
      final show = ElevenRoomShow()
        ..sync(here: true, animate: true)
        ..advance(at);
      await capture(
        tester,
        p02,
        'arrive-${(at * 100).round().toString().padLeft(3, '0')}',
        show: show,
      );
    }, skip: !elevenReviewEnabled);
  }
  // 선공이 태블릿에서 카드를 미는 동안의 후공 휴대폰입니다. 타일만 고를 수 있습니다.
  testWidgets('P05 waiting review', (tester) async {
    await capture(
      tester,
      phoneCases.firstWhere((item) => item.id == 'P05'),
      'P05-waiting',
      show: ElevenRoomShow()
        ..sync(
          here: true,
          arriveAfter: ElevenRoomMotion.arriveAfterPush,
          animate: true,
        ),
    );
  }, skip: !elevenReviewEnabled);

  // 정렬을 펼친 모습입니다. 고른 정렬이 진하게 보입니다.
  for (final (locale, tag) in const [
    (Locale('ko'), 'ko'),
    (Locale('en'), 'en'),
    (Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'), 'zhHans'),
  ]) {
    testWidgets('P02 sort $tag review', (tester) async {
      GameLocale.current = locale;
      addTearDown(() => GameLocale.current = const Locale('ko'));
      await capture(tester, p02, 'P02-sort-$tag');
      await tester.tap(find.byKey(const ValueKey('eleven-phone-sort')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await captureElevenReview(
        tester,
        find.byType(ElevenPhoneNoirView),
        lane: 'phone',
        name: 'P02-sort-$tag',
      );
    }, skip: !elevenReviewEnabled);
  }

  testWidgets('P02 low review', (tester) async {
    await capture(
      tester,
      PhoneCase(
        p02.id,
        p02.public,
        private: p02.private,
        countdownSeconds: 9,
        text: p02.text,
      ),
      'P02-low',
    );
  }, skip: !elevenReviewEnabled);

  for (final id in ['P08', 'P09', 'P10']) {
    for (final at in [.2, .8, 1.4, 1.75]) {
      testWidgets('$id end $at review', (tester) async {
        await capture(
          tester,
          phoneCases.firstWhere((item) => item.id == id),
          'end-$id-${(at * 100).round().toString().padLeft(3, '0')}',
          show: ElevenRoomShow()
            ..startEnd(animate: true)
            ..advance(at),
        );
      }, skip: !elevenReviewEnabled);
    }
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
