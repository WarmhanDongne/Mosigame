// ELEVEN 휴대폰 규칙 요약판(룰북 B안)이 휴대폰 크기·언어와 상관없이 같은 비율로
// 한 판에 들어가고, 넘치거나 글자가 잘리지 않는지 확인한다.

import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';
import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';

import '../support/eleven_test_support.dart';
import 'rule_summary_support.dart';

/// 작은 SE 가로부터 큰 Pro Max 가로까지, 그리고 세로 한 가지입니다.
const _sizes = [
  Size(568, 320),
  Size(667, 375),
  Size(844, 390),
  Size(932, 430),
  Size(390, 844),
];

const _locales = [
  Locale('ko'),
  Locale('en'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

/// 태블릿: 1194×834(시안), 4:3 iPad, 큰 12.9형, 세로 한 가지입니다.
const _tabletSizes = [
  Size(1194, 834),
  Size(1024, 768),
  Size(1366, 1024),
  Size(834, 1194),
];

/// 글자가 화면 밖으로 나갔거나 줄 수를 넘어 잘렸는지 모읍니다.
(List<String> outside, List<String> clipped) _scanText(Size size) {
  final screen = Offset.zero & size;
  final clipped = <String>[];
  final outside = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final render = element.renderObject! as RenderParagraph;
    final text = render.text.toPlainText();
    final rect = MatrixUtils.transformRect(
      render.getTransformTo(null),
      Offset.zero & render.size,
    );
    if (!screen.inflate(1).contains(rect.topLeft) ||
        !screen.inflate(1).contains(rect.bottomRight)) {
      outside.add(text);
    }
    if (render.didExceedMaxLines) clipped.add(text);
  }
  return (outside, clipped);
}

Future<void> _pumpTablet(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showMosiDialog<void>(
              context: context,
              builder: (_) => const ElevenTabletRuleSummary(),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        backgroundColor: elevenRuleBarrier,
        body: ElevenPhoneRuleSummary(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await loadElevenTestFonts();
    await loadRuleSummaryFont();
  });
  tearDown(() => GameLocale.current = const Locale('ko'));

  for (final locale in _locales) {
    for (final size in _sizes) {
      final w = size.width.toInt();
      final h = size.height.toInt();
      testWidgets('요약판은 $locale $w×$h에서 넘치지 않고 화면 안에 들어간다', (tester) async {
        GameLocale.current = locale;
        await _pump(tester, size);
        expect(tester.takeException(), isNull);

        final (outside, clipped) = _scanText(size);
        expect(outside, isEmpty, reason: '화면 밖으로 나간 글자: $outside');
        // 중국어는 테스트 엔진에 기기 글꼴(PingFang 등)이 없어 폭을 잴 수 없으므로
        // 넘침만 보고 잘림은 한국어·영어에서 확인합니다.
        if (locale.languageCode != 'zh') {
          expect(clipped, isEmpty, reason: '줄 수를 넘어 잘린 글자: $clipped');
        }
      });
    }
  }

  testWidgets('판은 화면 전체를 쓰고 안쪽 내용은 720:351 기준 비율을 지킨다', (tester) async {
    final ratios = <double>[];
    for (final size in _sizes.where((s) => s.width > s.height)) {
      await _pump(tester, size);
      // 판 배경은 화면 전체를 덮습니다(game_kit #281).
      expect(
        tester.getRect(find.byKey(const Key('phone-rule-summary-fullscreen'))),
        Offset.zero & size,
      );
      // FittedBox는 버튼 위 남은 영역 전체를 차지하므로, 비율은 그 안에서
      // 줄어드는 실제 내용(기준 크기 SizedBox)으로 잽니다.
      final fitted = find
          .descendant(
            of: find.byType(PhoneGameRuleSummary),
            matching: find.byType(FittedBox),
          )
          .first;
      final sheet = tester.getRect(
        find.descendant(of: fitted, matching: find.byType(SizedBox)).first,
      );
      expect(sheet.left, greaterThanOrEqualTo(0));
      expect(sheet.right, lessThanOrEqualTo(size.width));
      expect(sheet.top, greaterThanOrEqualTo(0));
      expect(sheet.bottom, lessThanOrEqualTo(size.height));
      ratios.add(sheet.width / sheet.height);
    }
    // 가로 기준 720×351에서 좌우 여백 28, 상하 여백 24, 버튼 높이 40을 뺀 본문.
    const designContent = Size(720 - 28, 351 - 24 - 40);
    for (final ratio in ratios) {
      expect(ratio, closeTo(designContent.width / designContent.height, .01));
    }
  });

  testWidgets('휴대폰 판은 알겠어요 하나만 두고 실제 ELEVEN 타일을 그린다', (tester) async {
    await _pump(tester, const Size(844, 390));
    expect(find.text('게임 규칙'), findsOneWidget);
    expect(find.text('게임 시작'), findsOneWidget);
    expect(find.text('내 차례에는 60초 안에 둘 중 하나'), findsOneWidget);
    expect(find.text('둘 다 내면'), findsOneWidget);
    expect(find.text('알겠어요'), findsOneWidget);
    expect(find.text('게임 설명 다시 보기'), findsNothing);
    expect(find.byType(GameRuleBadge), findsNothing);
    expect(find.byType(ElevenNoirTile), findsWidgets);
  });

  // #290: 룰북 그림 타일은 가운데 숫자 하나만, 목표 칸에는 '11' 동그라미가 없습니다.
  Future<void> expectSingleNumberTiles(WidgetTester tester) async {
    final tiles = tester.widgetList<ElevenNoirTile>(
      find.byType(ElevenNoirTile),
    );
    expect(tiles, isNotEmpty);
    // 앞면 타일 하나당 숫자 글자는 하나뿐입니다.
    for (final tile in tiles.where((t) => t.value != null)) {
      final texts = find.descendant(
        of: find.byWidget(tile),
        matching: find.text('${tile.value}'),
      );
      expect(texts, findsOneWidget);
    }
    // '11' 글자는 모두 타일 안에만 있습니다(목표 동그라미 없음).
    expect(
      find.text('11'),
      findsNWidgets(
        find
            .descendant(
              of: find.byType(ElevenNoirTile),
              matching: find.text('11'),
            )
            .evaluate()
            .length,
      ),
    );
    expect(find.text('11라운드 동안 더 많이 이기세요'), findsOneWidget);
  }

  testWidgets('휴대폰 룰북 타일은 숫자 하나만 두고 11 동그라미가 없다', (tester) async {
    await _pump(tester, const Size(844, 390));
    await expectSingleNumberTiles(tester);
    await _pump(tester, const Size(390, 844));
    await expectSingleNumberTiles(tester);
  });

  testWidgets('태블릿 룰북 타일은 숫자 하나만 두고 11 동그라미가 없다', (tester) async {
    await _pumpTablet(tester, const Size(1194, 834));
    await expectSingleNumberTiles(tester);
  });

  testWidgets('알겠어요를 누르면 닫힌다', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const ElevenPhoneRuleSummary(),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(ElevenPhoneRuleSummary), findsOneWidget);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.byType(ElevenPhoneRuleSummary), findsNothing);
  });

  test('강조색은 시안 #FF6B5E, 버튼은 로비 빨강을 쓴다', () {
    expect(elevenRulePalette.accent, const Color(0xFFFF6B5E));
    expect(elevenRulePalette.button, const Color(0xFFC9242A));
    expect(elevenRulePalette.ground, const Color(0xFF262524));
    expect(elevenRuleBarrier.a, closeTo(.86, .005));
  });

  for (final locale in _locales) {
    for (final size in _tabletSizes) {
      final w = size.width.toInt();
      final h = size.height.toInt();
      testWidgets('태블릿 요약판은 $locale $w×$h에서 넘치지 않는다', (tester) async {
        GameLocale.current = locale;
        await _pumpTablet(tester, size);
        expect(tester.takeException(), isNull);
        expect(find.byType(ElevenTabletRuleSummary), findsOneWidget);
        final (outside, clipped) = _scanText(size);
        expect(outside, isEmpty, reason: '화면 밖으로 나간 글자: $outside');
        if (locale.languageCode != 'zh') {
          expect(clipped, isEmpty, reason: '줄 수를 넘어 잘린 글자: $clipped');
        }
      });
    }
  }

  testWidgets('태블릿 판은 휴대폰과 같은 내용에 알겠어요 하나만 둔다', (tester) async {
    await _pumpTablet(tester, const Size(1194, 834));
    expect(find.text('내 차례에는 60초 안에 둘 중 하나'), findsOneWidget);
    expect(find.text('둘 다 내면'), findsOneWidget);
    expect(find.text('게임 설명 다시 보기'), findsNothing);
    expect(find.byType(ElevenNoirTile), findsWidgets);
    await tester.tap(find.text('알겠어요'));
    await tester.pumpAndSettle();
    expect(find.byType(ElevenTabletRuleSummary), findsNothing);
  });
}
