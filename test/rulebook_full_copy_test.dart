import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';
// ignore: implementation_imports
import 'package:game_russian_roulette/src/rule_summary.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import '../packages/game_kit/test/support/overflow_sweep.dart';

void main() {
  testWidgets('실제 폰트·4언어·작은 휴대폰에서도 룰북 전체 문장이 표시된다', (tester) async {
    await loadSweepFonts(tester);
    final previousLocale = GameLocale.current;
    addTearDown(() {
      GameLocale.current = previousLocale;
      tester.view.reset();
    });
    tester.view.devicePixelRatio = 1;
    for (final locale in [
      const Locale('ko'),
      const Locale('en'),
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    ]) {
      GameLocale.current = locale;
      for (final size in [
        const Size(568, 320),
        const Size(844, 390),
        const Size(320, 568),
      ]) {
        tester.view.physicalSize = size;
        for (final entry in [
          (finalCallRulePalette, finalCallRuleContent),
          (liarsPokerRulePalette, liarsPokerRuleContent),
          (russianRouletteRulePalette, russianRouletteRuleContent),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: sweepTheme(),
              home: Builder(
                builder: (context) => Localizations.override(
                  context: context,
                  locale: locale,
                  child: MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: const TextScaler.linear(1.15)),
                    child: PhoneGameRuleSummary(
                      palette: entry.$1,
                      content: entry.$2,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          if (locale.languageCode == 'ko' && entry.$1 == finalCallRulePalette) {
            await OverflowSweep().shot(
              tester,
              'final_call_${size.width.toInt()}x${size.height.toInt()}',
            );
          }
          expect(tester.takeException(), isNull, reason: '$locale $size');
          for (final element in find.byType(RichText).evaluate()) {
            final paragraph = element.renderObject! as RenderParagraph;
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: '$locale $size: ${paragraph.text.toPlainText()}',
            );
          }
        }
      }
    }
  });
}
