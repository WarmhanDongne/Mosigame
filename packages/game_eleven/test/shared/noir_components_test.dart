// 시안 A 공통 부품(토큰·타일·토스트·모션 상수) 위젯 테스트와 골든(S5-0b 3).
//
// 골든은 macOS에서 만든 PNG라 다른 OS의 글자·안티에일리어싱 차이로 픽셀이 달라질 수
// 있어 macOS에서만 비교한다. 글꼴은 test/support/eleven_test_support.dart가 불러 숫자는
// StardosStencil, 한글은 대체 글꼴(IBMPlexSansKR)로 그린다.
// 갱신: packages/game_eleven 에서 `flutter test --update-goldens test/shared/noir_components_test.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/models/timing.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_dashed_box.dart';
import 'package:game_eleven/shared/widgets/noir_icons.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';

import '../support/eleven_test_support.dart';

Widget _stage(Widget child, {Size size = const Size(400, 200)}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  home: Scaffold(
    backgroundColor: ElevenNoirColors.table,
    body: Center(
      child: RepaintBoundary(
        key: const ValueKey('golden'),
        child: Container(
          width: size.width,
          height: size.height,
          color: ElevenNoirColors.table,
          alignment: Alignment.center,
          child: child,
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(loadElevenTestFonts);

  group('tokens', () {
    test('colors are the screens.md 1-1 values', () {
      expect(ElevenNoirColors.ink, const Color(0xFF141414));
      expect(ElevenNoirColors.cream, const Color(0xFFF7F0E4));
      expect(ElevenNoirColors.table, const Color(0xFF262524));
      expect(ElevenNoirColors.blackTile, const Color(0xFF1B1B1B));
      expect(ElevenNoirColors.red, const Color(0xFFC9242A));
      expect(ElevenNoirColors.accentRed, const Color(0xFFE23A3A));
      expect(ElevenNoirColors.warnRed, const Color(0xFFD42A2F));
    });

    test('number font is StardosStencil 700 (decision 8)', () {
      expect(ElevenNoirFonts.number, 'StardosStencil');
      expect(ElevenNoirFonts.numberWeight, FontWeight.w700);
    });
  });

  group('motion constants', () {
    test('bounce curve follows MotionKit', () {
      expect(ElevenCurves.bounce, const Cubic(0.3, 1.3, 0.6, 1));
    });

    test('client timing follows motion kit v2 (#248)', () {
      // 카드 모으기 결과 연출: 카드가 제자리로 돌아와 사라진 뒤(2026-11-29).
      expect(ElevenTiming.roundResult, const Duration(milliseconds: 2950));
      expect(ElevenTiming.drawReveal, const Duration(milliseconds: 1830));
    });
  });

  group('round result timeline (T07/T08/T10/T11-N-D keyframes)', () {
    const round = ElevenResultTimeline.round;
    const end = ElevenResultTimeline.end;
    const tail = ElevenResultTimeline.endTail;

    test('round: dim 0.6–0.8s in, 2.7–2.9s out, 4.0s total', () {
      expect(ElevenV2ResultTimeline.total(round).inMilliseconds, 4000);
      expect(ElevenV2ResultTimeline.dim(600, round), 0);
      expect(ElevenV2ResultTimeline.dim(700, round), closeTo(0.43, 1e-9));
      expect(ElevenV2ResultTimeline.dim(800, round), 0.86);
      expect(ElevenV2ResultTimeline.dim(2700, round), 0.86);
      expect(ElevenV2ResultTimeline.dim(2900, round), 0);
    });

    test('cards lift 0.6–0.8s, gather 0.8–1.2s, return 2.5–2.9s', () {
      expect(ElevenV2ResultTimeline.cardOpacity(600, round), 0);
      expect(ElevenV2ResultTimeline.cardOpacity(800, round), 1);
      expect(ElevenV2ResultTimeline.cardGather(800), 0);
      expect(ElevenV2ResultTimeline.cardGather(1000), 0.5);
      expect(ElevenV2ResultTimeline.cardGather(1200), 1);
      expect(ElevenV2ResultTimeline.cardGather(2500), 1);
      expect(ElevenV2ResultTimeline.cardGather(2900), 0);
      expect(ElevenV2ResultTimeline.cardOpacity(2950, round), 0);
    });

    test('word pops 1.2–1.4s and leaves 2.3–2.5s', () {
      expect(ElevenV2ResultTimeline.wordOpacity(1200, round), 0);
      expect(ElevenV2ResultTimeline.wordScale(1200), 0.94);
      expect(ElevenV2ResultTimeline.wordScale(1330), 1.04);
      expect(ElevenV2ResultTimeline.wordScale(1400), 1);
      expect(ElevenV2ResultTimeline.wordOpacity(2300, round), 1);
      expect(ElevenV2ResultTimeline.wordOpacity(2500, round), 0);
      expect(ElevenV2ResultTimeline.wordScale(2500), 0.97);
      expect(ElevenV2ResultTimeline.bannerOpacity(3400, round), 0);
    });

    test('end: dim dips to 0.4, banner 3.3–4.6s, settles at 4.8s', () {
      expect(ElevenV2ResultTimeline.total(end).inMilliseconds, 5600);
      expect(ElevenV2ResultTimeline.dim(2900, end), 0.4);
      expect(ElevenV2ResultTimeline.dim(3100, end), 0.4);
      expect(ElevenV2ResultTimeline.dim(3300, end), 0.86);
      expect(ElevenV2ResultTimeline.dim(4800, end), 0);
      expect(ElevenV2ResultTimeline.bannerOpacity(3300, end), 0);
      expect(ElevenV2ResultTimeline.bannerScale(3430), 1.04);
      expect(ElevenV2ResultTimeline.bannerOpacity(4400, end), 1);
      expect(ElevenV2ResultTimeline.bannerOpacity(4600, end), 0);
      expect(ElevenV2ResultTimeline.endSettled.inMilliseconds, 4800);
    });

    test('tail starts at 2.7s with no cards or round word', () {
      expect(ElevenV2ResultTimeline.startFraction(tail), 2700 / 5600);
      expect(ElevenV2ResultTimeline.dim(2700, tail), 0);
      expect(ElevenV2ResultTimeline.dim(2900, tail), 0.4);
      expect(ElevenV2ResultTimeline.cardOpacity(2800, tail), 0);
      expect(ElevenV2ResultTimeline.wordOpacity(2400, tail), 0);
      expect(ElevenV2ResultTimeline.bannerOpacity(4000, tail), 1);
    });
  });

  group('tile', () {
    testWidgets('faces: numbers only on revealed black/white', (tester) async {
      await tester.pumpWidget(
        _stage(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phoneHand,
                value: 6,
              ),
              ElevenNoirTile(
                face: ElevenTileFace.back,
                spec: ElevenTileSpec.drawCard,
                value: 7,
              ),
              ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.tabletSlot,
              ),
            ],
          ),
          size: const Size(400, 220),
        ),
      );
      // 숫자는 가운데에 하나만 그린다(모서리 숫자 없음, #290).
      expect(find.text('6'), findsOneWidget);
      // 뒷면은 값을 받아도 그리지 않는다.
      expect(find.text('7'), findsNothing);
      expect(
        tester.getSize(find.byType(ElevenNoirTile).first),
        ElevenTileSpec.phoneHand.size,
      );
    });

    testWidgets('states map to screens.md opacity', (tester) async {
      Future<double?> opacityOf(ElevenTileState state) async {
        await tester.pumpWidget(
          _stage(
            ElevenNoirTile(
              face: ElevenTileFace.white,
              spec: ElevenTileSpec.phoneHand,
              value: 3,
              state: state,
            ),
          ),
        );
        final opacity = find.descendant(
          of: find.byType(ElevenNoirTile),
          matching: find.byType(Opacity),
        );
        return opacity.evaluate().isEmpty
            ? null
            : tester.widget<Opacity>(opacity.first).opacity;
      }

      expect(await opacityOf(ElevenTileState.normal), isNull);
      expect(await opacityOf(ElevenTileState.used), 0.28);
      expect(await opacityOf(ElevenTileState.locked), 0.6);
      expect(await opacityOf(ElevenTileState.dim), 0.35);
      expect(await opacityOf(ElevenTileState.lose), 0.38);
      expect(await opacityOf(ElevenTileState.guideLose), 0.45);
      expect(await opacityOf(ElevenTileState.guideWin), isNull);
    });

    testWidgets('placeholder is a dashed cream slot without a mark', (
      tester,
    ) async {
      await tester.pumpWidget(
        _stage(
          const ElevenNoirTile(
            face: ElevenTileFace.placeholder,
            spec: ElevenTileSpec.phonePanel,
            value: 5,
          ),
        ),
      );
      expect(find.text('?'), findsNothing);
      expect(find.text('5'), findsNothing);
    });

    testWidgets(
      'guide tile shows one centered number, summary mini tile none',
      (tester) async {
        await tester.pumpWidget(
          _stage(
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevenNoirTile(
                  face: ElevenTileFace.white,
                  spec: ElevenTileSpec.phoneGuide,
                  value: 7,
                  state: ElevenTileState.guideWin,
                ),
                ElevenNoirTile(
                  face: ElevenTileFace.black,
                  spec: ElevenTileSpec.phoneSummaryMini,
                ),
              ],
            ),
          ),
        );
        expect(find.text('7'), findsOneWidget);
        expect(
          tester.getSize(find.byType(ElevenNoirTile).last),
          const Size(22, 30),
        );
      },
    );

    testWidgets('selected tile shows the badge label', (tester) async {
      await tester.pumpWidget(
        _stage(
          ElevenNoirTile(
            face: ElevenTileFace.black,
            spec: ElevenTileSpec.phoneHand,
            value: 6,
            state: ElevenTileState.selected,
            badgeLabel: ElevenScreenCopy.selectedBadge,
          ),
        ),
      );
      expect(find.text(ElevenScreenCopy.selectedBadge), findsOneWidget);
    });

    testWidgets('long selected badge stays on one line', (tester) async {
      // 실기기 영어 화면에서 “Selected”가 타일 폭에 묶여 “Selecte / d”로 줄바꿈됐다.
      await tester.pumpWidget(
        _stage(
          ElevenNoirTile(
            face: ElevenTileFace.black,
            spec: ElevenTileSpec.phoneHand,
            value: 2,
            state: ElevenTileState.selected,
            badgeLabel: 'Selected',
          ),
        ),
      );
      final text = tester.getSize(find.text('Selected'));
      final style = ElevenNoirText.badge();
      expect(text.height, lessThan(style.fontSize! * 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty slot shows a question mark', (tester) async {
      await tester.pumpWidget(
        _stage(
          const ElevenNoirTile(
            face: ElevenTileFace.empty,
            spec: ElevenTileSpec.tabletSlot,
          ),
        ),
      );
      expect(find.text('?'), findsOneWidget);
    });
  });

  group('shared parts added in lane A review', () {
    testWidgets('dashed box shows its label in a 56px box', (tester) async {
      await tester.pumpWidget(
        _stage(
          SizedBox(
            width: 232,
            child: ElevenNoirDashedBox(label: ElevenScreenCopy.resultOnTablet),
          ),
        ),
      );
      expect(find.text(ElevenScreenCopy.resultOnTablet), findsOneWidget);
      expect(tester.getSize(find.byType(ElevenNoirDashedBox)).height, 56);
    });

    testWidgets('icons draw at the design sizes', (tester) async {
      await tester.pumpWidget(
        _stage(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevenNoirIcon(ElevenNoirIconKind.exit),
              ElevenNoirIcon.tablet(ElevenNoirIconKind.rules),
            ],
          ),
        ),
      );
      final sizes = tester
          .widgetList<ElevenNoirIcon>(find.byType(ElevenNoirIcon))
          .map((icon) => (icon.size, icon.strokeWidth))
          .toList();
      expect(sizes, [(22.0, 2.6), (34.0, 2.4)]);
    });

    testWidgets('tilted badge sits at the .auto position', (tester) async {
      await tester.pumpWidget(
        _stage(
          Stack(
            clipBehavior: Clip.none,
            children: [
              const ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phonePanel,
                value: 0,
              ),
              ElevenNoirTiltedBadge(label: ElevenScreenCopy.autoSubmittedBadge),
            ],
          ),
        ),
      );
      final positioned = tester.widget<Positioned>(
        find.ancestor(
          of: find.text(ElevenScreenCopy.autoSubmittedBadge),
          matching: find.byType(Positioned),
        ),
      );
      expect((positioned.top, positioned.left), (-12.0, 22.0));
    });

    test('phone game end follows prototype 6 phone layer', () {
      expect(ElevenPhoneEndMotion.crossFade, const Duration(milliseconds: 250));
      expect(
        ElevenPhoneEndMotion.crownDelay +
            ElevenPhoneEndMotion.crownAppear +
            ElevenPhoneEndMotion.crownFall,
        const Duration(milliseconds: 400),
        reason: 'kEPcrown 3800 시작 → 4100 착지(전환 시작 3700 기준)',
      );
      expect(ElevenPhoneEndMotion.total, const Duration(milliseconds: 750));
    });

    test('panel prompts and rulebook exist', () {
      expect(ElevenScreenCopy.pickTilePrompt, '타일을 골라 주세요');
      expect(ElevenScreenCopy.emptyValue, '—');
      final titles = RegExp(
        r'^# (.+)$',
        multiLine: true,
      ).allMatches(ElevenScreenCopy.rulebookMarkdown).map((m) => m.group(1));
      expect(titles, ['게임 방법', '카드 구성', '승패 판정', '선공 뽑기', '게임 종료']);
    });
  });

  group('shared parts added in lane B review', () {
    testWidgets('crown and sparks use design sizes and colors', (tester) async {
      await tester.pumpWidget(
        _stage(
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevenNoirCrown(),
              ElevenNoirCrown(size: ElevenNoirCrown.phoneSize),
              ElevenNoirSpark(index: 0),
              ElevenNoirSpark(index: 1),
            ],
          ),
        ),
      );
      final crowns = find.byType(ElevenNoirCrown);
      expect(tester.getSize(crowns.first), const Size(54, 34));
      expect(tester.getSize(crowns.last), const Size(76, 44));
      Color colorOf(int i) =>
          ((tester
                      .widget<Container>(
                        find.descendant(
                          of: find.byType(ElevenNoirSpark).at(i),
                          matching: find.byType(Container),
                        ),
                      )
                      .decoration!
                  as BoxDecoration)
              .color!);
      expect(colorOf(0), ElevenNoirColors.cream);
      expect(colorOf(1), ElevenNoirColors.warnRed);
      expect(
        tester.getSize(find.byType(ElevenNoirSpark).first),
        const Size(10, 10),
      );
    });

    testWidgets('spark burst ends invisible at the target offsets', (
      tester,
    ) async {
      Future<List<double>> opacities(double progress) async {
        await tester.pumpWidget(
          _stage(ElevenNoirSparkBurst(progress: progress)),
        );
        return tester
            .widgetList<Opacity>(
              find.descendant(
                of: find.byType(ElevenNoirSparkBurst),
                matching: find.byType(Opacity),
              ),
            )
            .map((o) => o.opacity)
            .toList();
      }

      expect(await opacities(0), everyElement(0));
      expect(await opacities(140 / 980), everyElement(closeTo(1, 1e-9)));
      expect(await opacities(1), everyElement(0));
    });

    test('history cell has corner dots', () {
      expect(ElevenTileSpec.historyCell.dotRadius, 1.2);
    });
  });

  group('goldens', () {
    testWidgets('phone hand row: normal, selected, used, locked', (
      tester,
    ) async {
      await tester.pumpWidget(
        _stage(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ElevenNoirSpacing.handTileGap,
            children: [
              const ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phoneHand,
                value: 0,
              ),
              ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phoneHand,
                value: 6,
                state: ElevenTileState.selected,
                badgeLabel: ElevenScreenCopy.selectedBadge,
              ),
              const ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phoneHand,
                value: 8,
                state: ElevenTileState.used,
              ),
              const ElevenNoirTile(
                face: ElevenTileFace.white,
                spec: ElevenTileSpec.phoneHand,
                value: 7,
              ),
              const ElevenNoirTile(
                face: ElevenTileFace.white,
                spec: ElevenTileSpec.phoneHand,
                value: 9,
                state: ElevenTileState.locked,
              ),
              const ElevenNoirTile(
                face: ElevenTileFace.black,
                spec: ElevenTileSpec.phonePanel,
                value: 11,
              ),
            ],
          ),
          size: const Size(520, 180),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('golden')),
        matchesGoldenFile('goldens/phone_hand.png'),
      );
    });

    testWidgets('phone panel parts: guide tiles, placeholder, badges, box', (
      tester,
    ) async {
      await tester.pumpWidget(
        _stage(
          Container(
            color: ElevenNoirColors.cream,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 18,
                  children: [
                    const ElevenNoirTile(
                      face: ElevenTileFace.white,
                      spec: ElevenTileSpec.phoneGuide,
                      value: 7,
                      state: ElevenTileState.guideWin,
                    ),
                    const ElevenNoirTile(
                      face: ElevenTileFace.white,
                      spec: ElevenTileSpec.phoneGuide,
                      value: 3,
                      state: ElevenTileState.guideLose,
                    ),
                    const ElevenNoirTile(
                      face: ElevenTileFace.placeholder,
                      spec: ElevenTileSpec.phonePanel,
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const ElevenNoirTile(
                          face: ElevenTileFace.black,
                          spec: ElevenTileSpec.phonePanel,
                          value: 0,
                        ),
                        ElevenNoirTiltedBadge(
                          label: ElevenScreenCopy.autoSubmittedBadge,
                        ),
                      ],
                    ),
                    const ElevenNoirTile(
                      face: ElevenTileFace.black,
                      spec: ElevenTileSpec.phoneSummaryMini,
                    ),
                    const ElevenNoirIcon(ElevenNoirIconKind.exit),
                    const ElevenNoirIcon.tablet(ElevenNoirIconKind.rules),
                    const ElevenNoirIcon.tablet(ElevenNoirIconKind.settings),
                  ],
                ),
                SizedBox(
                  width: 232,
                  child: ElevenNoirDashedBox(
                    label: ElevenScreenCopy.resultOnTablet,
                  ),
                ),
              ],
            ),
          ),
          size: const Size(720, 300),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('golden')),
        matchesGoldenFile('goldens/phone_parts.png'),
      );
    });

    testWidgets('tablet stage, crown, sparks and history cells', (
      tester,
    ) async {
      await tester.pumpWidget(
        _stage(
          ElevenNoirStage(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 30,
                children: [
                  const ElevenNoirCrown(),
                  const SizedBox(
                    width: 120,
                    height: 120,
                    child: ElevenNoirSparkBurst(progress: 0.5),
                  ),
                  const ElevenNoirTile(
                    face: ElevenTileFace.black,
                    spec: ElevenTileSpec.historyCell,
                    state: ElevenTileState.win,
                  ),
                  const ElevenNoirTile(
                    face: ElevenTileFace.white,
                    spec: ElevenTileSpec.historyCell,
                  ),
                ],
              ),
            ),
          ),
          size: const Size(720, 200),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('golden')),
        matchesGoldenFile('goldens/tablet_parts.png'),
      );
    });

    testWidgets('tablet slots and draw cards', (tester) async {
      await tester.pumpWidget(
        _stage(
          const Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 28,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  ElevenNoirTile(
                    face: ElevenTileFace.black,
                    spec: ElevenTileSpec.tabletSlot,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.white,
                    spec: ElevenTileSpec.tabletSlot,
                    state: ElevenTileState.win,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.back,
                    spec: ElevenTileSpec.tabletDrawSlot,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.empty,
                    spec: ElevenTileSpec.tabletSlot,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  ElevenNoirTile(
                    face: ElevenTileFace.back,
                    spec: ElevenTileSpec.drawCard,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.back,
                    spec: ElevenTileSpec.drawCard,
                    state: ElevenTileState.picked,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.white,
                    spec: ElevenTileSpec.drawCard,
                    value: 7,
                    numberQuarterTurns: 1,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.black,
                    spec: ElevenTileSpec.drawCard,
                    value: 4,
                    numberQuarterTurns: 3,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.back,
                    spec: ElevenTileSpec.drawCard,
                    state: ElevenTileState.dim,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  ElevenNoirTile(
                    face: ElevenTileFace.black,
                    spec: ElevenTileSpec.historyCell,
                    state: ElevenTileState.win,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.white,
                    spec: ElevenTileSpec.historyCell,
                    state: ElevenTileState.lose,
                  ),
                  ElevenNoirTile(
                    face: ElevenTileFace.empty,
                    spec: ElevenTileSpec.historyCell,
                  ),
                ],
              ),
            ],
          ),
          size: const Size(720, 440),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('golden')),
        matchesGoldenFile('goldens/tablet_tiles.png'),
      );
    });
  }, skip: elevenGoldenSkip);
}
