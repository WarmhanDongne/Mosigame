import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/src/draw_to_game_clock.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'screen_fixtures.dart';

/// 화면 비율이 1194:834와 달라 시안 둘레에 여백이 생겨도 배경(잉크·크림 밴드·딤·
/// 줄무늬)은 화면 끝까지 채워져야 한다. 콘텐츠만 비율을 지켜 가운데에 남는다.
void main() {
  const sizes = {
    'iPad Pro 11 (구형)': Size(1194, 834),
    'iPad Pro 11 (M4 이후)': Size(1210, 834),
    'iPad mini': Size(1133, 744),
    'iPad 10세대·Air 11': Size(1180, 820),
    'iPad 9세대 (4:3)': Size(1080, 810),
    'iPad Pro 13 (4:3)': Size(1376, 1032),
    'Android 16:10': Size(1280, 800),
    'Galaxy Tab 세로로 긴 비율': Size(1000, 834),
  };

  Future<Size> pump(
    WidgetTester tester,
    Size size,
    ElevenTabletScreen screen, {
    int? resultMs,
    ElevenDrawToGameClock? transition,
    bool drawFirstOut = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ElevenTabletBoardView(
            game: tabletFixture(screen),
            screen: screen,
            animate: false,
            drawFirstScale: 1,
            drawFirstOut: drawFirstOut,
            drawTransitionStep: transition?.step ?? -1,
            drawTransition: transition == null
                ? null
                : tabletFixture(ElevenTabletScreen.t03DrawReveal).public.draw,
            transitionReturned: transition?.returned ?? true,
            flownSlots: transition?.flownSlots,
            flattenedSlots: transition?.flattenedSlots,
            boardOpen: transition?.boardOpen ?? true,
            onPick: (_) {},
            rules: (_) => const SizedBox(),
            settings: (_) => const SizedBox(),
            onRestart: () {},
            onHome: () {},
            resultClock: resultMs == null
                ? null
                : AlwaysStoppedAnimation(
                    resultMs /
                        ElevenV2ResultTimeline.total(
                          ElevenResultTimeline.round,
                        ).inMilliseconds,
                  ),
          ),
        ),
      ),
    );
    await tester.pump();
    return size;
  }

  void expectCovers(WidgetTester tester, String key, Size size) {
    final rect = tester.getRect(find.byKey(ValueKey(key)));
    expect(rect.left, lessThanOrEqualTo(0.5), reason: '$key left');
    expect(rect.top, lessThanOrEqualTo(0.5), reason: '$key top');
    expect(rect.right, greaterThanOrEqualTo(size.width - 0.5), reason: key);
    expect(rect.bottom, greaterThanOrEqualTo(size.height - 0.5), reason: key);
  }

  void expectSpansWidth(WidgetTester tester, String key, Size size) {
    final rect = tester.getRect(find.byKey(ValueKey(key)));
    expect(rect.left, lessThanOrEqualTo(0.5), reason: '$key left');
    expect(rect.right, greaterThanOrEqualTo(size.width - 0.5), reason: key);
  }

  for (final entry in sizes.entries) {
    final size = entry.value;

    testWidgets('${entry.key}: 게임 화면 배경이 화면 끝까지 채워진다', (tester) async {
      await pump(tester, size, ElevenTabletScreen.t04FirstChoosing);
      expectCovers(tester, 'eleven-game-ink', size);
      expectSpansWidth(tester, 'eleven-center-line', size);
      // T04: A(아래) 차례라 아래 크림 밴드가 화면 아래 끝·좌우 끝까지 닿는다.
      final bottom = tester.getRect(
        find.byKey(const ValueKey('eleven-turn-cream-bottom')),
      );
      expectSpansWidth(tester, 'eleven-turn-cream-bottom', size);
      expect(bottom.bottom, greaterThanOrEqualTo(size.height - 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('${entry.key}: 뽑기 화면 크림 밴드가 화면 끝까지 채워진다', (tester) async {
      await pump(tester, size, ElevenTabletScreen.t03DrawReveal);
      expectCovers(tester, 'eleven-draw-ink', size);
      final top = tester.getRect(
        find.byKey(const ValueKey('eleven-draw-cream-top')),
      );
      final bottom = tester.getRect(
        find.byKey(const ValueKey('eleven-draw-cream-bottom')),
      );
      expectSpansWidth(tester, 'eleven-draw-cream-top', size);
      expectSpansWidth(tester, 'eleven-draw-cream-bottom', size);
      expect(top.top, lessThanOrEqualTo(0.5));
      expect(bottom.bottom, greaterThanOrEqualTo(size.height - 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('${entry.key}: 선공 딤과 연결 크림 바탕이 화면 끝까지 채워지고 카드 간격은 그대로다', (
      tester,
    ) async {
      await pump(tester, size, ElevenTabletScreen.t03DrawFirst);
      expectCovers(tester, 'eleven-draw-first-dim', size);

      final clock = ElevenDrawToGameClock()
        ..seek(const {4, 10}, const Duration(milliseconds: 4400));
      addTearDown(clock.dispose);
      await pump(
        tester,
        size,
        ElevenTabletScreen.t04FirstChoosing,
        transition: clock,
      );
      expectCovers(tester, 'eleven-transition-cream', size);
      // 시안 비율(1194:834)을 지킨 채 줄거나 늘어나므로 11장 간격은 94 × 배율로 일정하다.
      final scale = [
        size.width / 1194,
        size.height / 834,
      ].reduce((a, b) => a < b ? a : b);
      final centers = [
        for (var slot = 0; slot < 11; slot++)
          tester.getCenter(find.byKey(ValueKey('eleven-flying-card-$slot'))),
      ];
      for (var slot = 1; slot < 11; slot++) {
        expect(
          centers[slot].dx - centers[slot - 1].dx,
          closeTo(94 * scale, 0.01),
          reason: 'slot $slot',
        );
        expect(centers[slot].dy, closeTo(centers[0].dy, 0.01));
      }
      // 줄 전체가 화면 가운데에 놓인다(시안 x 177–1117의 가운데 647, 화면 가운데 597).
      final mid = (centers.first.dx + centers.last.dx) / 2;
      expect(mid, closeTo(size.width / 2 + (647 - 597) * scale, 0.01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('${entry.key}: 결과 딤과 최종 줄무늬가 화면 끝까지 채워진다', (tester) async {
      await pump(tester, size, ElevenTabletScreen.t07RoundWin, resultMs: 400);
      expectCovers(tester, 'eleven-result-dim', size);

      await pump(tester, size, ElevenTabletScreen.t13Final);
      expectCovers(tester, 'eleven-final-stage', size);
      expect(tester.takeException(), isNull);
    });
  }
}
