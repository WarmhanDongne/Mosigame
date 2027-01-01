// #292: 휴대폰 상단 상태 문구는 말줄임 없이 글자를 줄이거나 2줄로 칩(높이 52) 안에 맞춘다.
// 모든 상태 문구 × 4개 언어 × 타이머가 보이는 가장 좁은 칸에서 잘림이 없는지 확인한다.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/shared/widgets/game_turn_countdown.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

const _locales = [
  Locale('ko'),
  Locale('en'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

/// 화면이 고르는 모든 태그(11라운드 기준으로 가장 긴 숫자).
List<String> _tags() => [
  ElevenScreenCopy.tagFirstDraw,
  ElevenScreenCopy.tagFirst(11),
  ElevenScreenCopy.tagSecond(11),
  ElevenScreenCopy.tagTimeout(11),
  ElevenScreenCopy.tagRoundResult(11),
  ElevenScreenCopy.tagEarlyEnd,
];

/// noir_view `_status`가 쓰는 모든 상태 문구.
List<String> _messages() => [
  ElevenScreenCopy.firstChoose,
  ElevenScreenCopy.secondChoose,
  ElevenScreenCopy.lastTileStatus,
  ElevenScreenCopy.timeAlmostUp,
  ElevenScreenCopy.submittingNow,
  ElevenScreenCopy.resultChecking,
];

/// 렌더된 상태 문구가 칸 안에 다 들어가고 말줄임이 없는지 확인한다.
void _expectNotClipped(WidgetTester tester, String reason) {
  final finder = find.byKey(ElevenPhoneStatusText.textKey);
  expect(finder, findsOneWidget, reason: reason);
  final text = tester.widget<Text>(finder);
  expect(text.overflow, isNot(TextOverflow.ellipsis), reason: reason);
  expect(text.maxLines, lessThanOrEqualTo(2), reason: reason);
  expect(
    text.style!.fontSize,
    greaterThanOrEqualTo(ElevenNoirSpacing.statusTwoLineMinFontSize),
    reason: reason,
  );
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText)),
  );
  final box = tester.renderObject<RenderBox>(
    find.ancestor(of: finder, matching: find.byType(LayoutBuilder)).first,
  );
  final painter = TextPainter(
    text: TextSpan(text: text.data, style: text.style),
    maxLines: text.maxLines,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: box.size.width);
  expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
  // 화면에 실제로 그려진 글자(테마에서 물려받은 자간 포함)의 폭으로도 확인한다.
  if (text.maxLines == 1) {
    expect(
      paragraph.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(box.size.width + .01),
      reason: '$reason: 그려진 글자가 칸보다 넓다',
    );
  }
  expect(painter.didExceedMaxLines, isFalse, reason: reason);
  expect(
    painter.width,
    lessThanOrEqualTo(box.size.width + .01),
    reason: reason,
  );
  expect(
    painter.height,
    lessThanOrEqualTo(box.size.height + .01),
    reason: '$reason: ${painter.height} > ${box.size.height}',
  );
  painter.dispose();
}

Future<void> _renderView(WidgetTester tester, PhoneCase fixture) async {
  tester.view.physicalSize = const Size(844, 390);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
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
          rules: (_) => const SizedBox(),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadElevenTestFonts);
  tearDown(() => GameLocale.current = const Locale('ko'));

  const ends = {'P08', 'P09', 'P10'};

  for (final locale in _locales) {
    testWidgets('every phone status screen fits without clipping in $locale', (
      tester,
    ) async {
      GameLocale.current = locale;
      for (final fixture in phoneCases.where((c) => !ends.contains(c.id))) {
        await _renderView(tester, fixture);
        expect(tester.takeException(), isNull, reason: fixture.id);
        // 안내가 종이에만 있는 화면은 꼬리표만 크게 쓴다.
        if (find.byKey(ElevenPhoneStatusText.textKey).evaluate().isEmpty) {
          final chip = tester.widget<ElevenPhoneStatusChip>(
            find.byType(ElevenPhoneStatusChip),
          );
          expect(chip.message, isEmpty, reason: fixture.id);
          expect(chip.tag, isNotEmpty, reason: fixture.id);
          continue;
        }
        _expectNotClipped(tester, '${fixture.id} $locale');
      }
    });

    testWidgets('every tag × status message fits beside the timer in $locale', (
      tester,
    ) async {
      GameLocale.current = locale;
      // 가장 좁은 경우: 11라운드 후공 차례, 점수 두 자리, 타이머 표시.
      final base = phoneCases.firstWhere((c) => c.id == 'P05');
      final widest = PhoneCase(
        base.id,
        {
          ...base.public,
          'round': 11,
          'scores': {'a': 10, 'b': 10},
        },
        uid: base.uid,
        private: base.private,
        selected: base.selected,
        countdownSeconds: 599,
        text: base.text,
        canSubmit: base.canSubmit,
      );
      await _renderView(tester, widest);
      expect(find.byType(GameTurnCountdown), findsOneWidget);
      final chipWidth = tester
          .getSize(find.byType(ElevenPhoneStatusChip))
          .width;
      final timerSize = tester.getSize(find.byType(GameTurnCountdown));

      for (final tag in _tags()) {
        for (final message in _messages()) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: chipWidth,
                    child: ElevenPhoneStatusChip(
                      tag: tag,
                      message: message,
                      timer: SizedBox.fromSize(size: timerSize),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$tag $message');
          expect(
            tester.getSize(find.byType(ElevenPhoneStatusChip)).height,
            ElevenNoirSpacing.chipHeight,
          );
          _expectNotClipped(tester, '$locale [$tag] $message');
        }
      }
    });
  }

  test('short messages stay on one line at the full size', () {
    final (size, lines) = ElevenPhoneStatusText.fit(
      '내 차례예요',
      const BoxConstraints(maxWidth: 300, maxHeight: 46),
    );
    expect((size, lines), (ElevenNoirSpacing.statusFontSize, 1));
  });

  test('long messages shrink first, then wrap to two lines', () {
    const message = '아주 긴 상태 문구가 들어와도 말줄임 없이 다 보여야 해요';
    final (size, lines) = ElevenPhoneStatusText.fit(
      message,
      const BoxConstraints(maxWidth: 150, maxHeight: 46),
    );
    expect(lines, 2);
    expect(size, lessThanOrEqualTo(ElevenNoirSpacing.statusMinFontSize));
  });
}
