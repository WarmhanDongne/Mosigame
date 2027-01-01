// D15 후속: 휴대폰 화면이 앱 언어(GameLocale)에 따라 번역 문구로 그려지는지 확인한다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_kit/localization/game_locale.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

final _hangul = RegExp(r'[가-힣]');

void main() {
  setUpAll(loadElevenTestFonts);
  tearDown(() => GameLocale.current = const Locale('ko'));

  for (final (locale, expected) in [
    (const Locale('en'), 'Pick a tile and submit'),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      '选一张牌并提交',
    ),
  ]) {
    testWidgets('phone P02 renders in $locale', (tester) async {
      GameLocale.current = locale;
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = phoneCases.firstWhere((c) => c.id == 'P02');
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
      expect(find.text(expected), findsOneWidget);
      final shown = tester
          .widgetList<Text>(find.bySubtype<Text>())
          .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
          .toList();
      expect(shown, contains(expected));
      final texts = shown.where(_hangul.hasMatch).toList();
      expect(texts, isEmpty, reason: '한국어가 남은 문구: $texts');
    });
  }

  // #292: 상단 점수 칩은 “나” 글자 없이 두 아바타를 그리고, 읽기 문구는 언어별로 바뀐다.
  for (final (locale, expected) in [
    (const Locale('ko'), '점수 나 2, 상대 1'),
    (const Locale('en'), 'Score: me 2, opponent 1'),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      '比分 我 2，对手 1',
    ),
    (
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      '比分 我 2，對手 1',
    ),
  ]) {
    testWidgets('phone score chip label in $locale', (tester) async {
      GameLocale.current = locale;
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = phoneCases.firstWhere((c) => c.id == 'P02');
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
      expect(find.bySemanticsLabel(expected), findsOneWidget);
      semantics.dispose();
    });
  }
}
