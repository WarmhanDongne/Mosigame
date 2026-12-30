import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/src/draw_to_game_clock.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';

import 'screen_fixtures.dart';

/// screen_fixtures의 뽑기 픽스처: a가 4번, b가 10번 자리를 뽑았고 b가 선공이다.
const _taken = {4, 10};

Future<void> _pumpTransition(
  WidgetTester tester,
  ElevenDrawToGameClock clock,
) async {
  tester.view.physicalSize = const Size(1194, 834);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ElevenTabletBoardView(
        game: tabletFixture(ElevenTabletScreen.t04FirstChoosing),
        screen: ElevenTabletScreen.t04FirstChoosing,
        animate: false,
        showRing: !clock.active,
        drawTransitionStep: clock.step,
        drawTransition: tabletFixture(
          ElevenTabletScreen.t03DrawReveal,
        ).public.draw,
        transitionReturned: clock.returned,
        flownSlots: clock.flownSlots,
        flattenedSlots: clock.flattenedSlots,
        boardOpen: clock.boardOpen,
        introFade: clock.introFade,
        onPick: (_) {},
        rules: (_) => const SizedBox(),
        settings: (_) => const SizedBox(),
        onRestart: () {},
        onHome: () {},
      ),
    ),
  );
}

double _gapOpacity(WidgetTester tester, int slot) => tester
    .widget<AnimatedOpacity>(
      find.descendant(
        of: find.byKey(ValueKey('eleven-transition-gap-$slot')),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

/// 덱 카드 뒷면의 돌아옴 정도(scaleX와 같은 값의 불투명도).
double _cardShown(WidgetTester tester, int slot) => tester
    .widget<Opacity>(
      find.descendant(
        of: find.byKey(ValueKey('eleven-flying-card-$slot')),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  group('ElevenDrawToGameClock', () {
    testWidgets('DrawToGameV2 시간표대로 진행한다', (tester) async {
      final clock = ElevenDrawToGameClock();
      addTearDown(clock.dispose);
      clock.start(_taken);
      expect(clock.step, 0);
      expect(clock.returned, isFalse);
      expect(clock.boardOpen, isFalse);

      Future<void> at(int ms) async {
        await tester.pump(Duration(milliseconds: ms) - _elapsed);
        _elapsed = Duration(milliseconds: ms);
      }

      _elapsed = Duration.zero;
      await at(1439);
      expect(clock.step, 0);
      await at(1440);
      expect(clock.step, 1);
      expect(clock.returned, isFalse);
      await at(1920);
      expect(clock.returned, isTrue);
      await at(2640);
      expect(clock.step, 2);
      expect(clock.flownSlots, {0});
      // 뽑힌 자리는 2.88초 + 40ms·slot에 출발한다.
      await at(2880 + 40 * 4 - 1);
      expect(clock.flownSlots.contains(4), isFalse);
      await at(2880 + 40 * 4);
      expect(clock.flownSlots.contains(4), isTrue);
      await at(4560);
      expect(clock.step, 3);
      expect(clock.flattenedSlots, {0});
      await at(4799);
      expect(clock.boardOpen, isFalse);
      await at(4800);
      expect(clock.boardOpen, isTrue);
      // 마지막 카드(10번)는 4.56초 + 40ms·10에 도착해 납작해지기 시작한다.
      await at(4560 + 40 * 10);
      expect(clock.flattenedSlots.length, 11);
      await at(6240);
      expect(clock.step, -1);
      expect(clock.introFade, isTrue);
      await at(7200);
      expect(clock.introFade, isFalse);
    });

    testWidgets('reset은 남은 타이머를 멈추고 본 게임 상태로 둔다', (tester) async {
      final clock = ElevenDrawToGameClock();
      addTearDown(clock.dispose);
      clock.start(_taken);
      clock.reset();
      await tester.pump(const Duration(seconds: 8));
      expect(clock.step, -1);
      expect(clock.boardOpen, isTrue);
      expect(clock.returned, isTrue);
      expect(clock.introFade, isFalse);
    });

    test('seek은 정지 프레임 장면을 만든다', () {
      final clock = ElevenDrawToGameClock();
      addTearDown(clock.dispose);
      clock.seek(_taken, const Duration(milliseconds: 2520));
      expect(clock.step, 1);
      expect(clock.returned, isTrue);
      expect(clock.flownSlots, isEmpty);
      // 뽑힌 4번 자리는 2.88초 + 40ms·4에 출발한다.
      clock.seek(_taken, const Duration(milliseconds: 2880 + 40 * 4));
      expect(clock.step, 2);
      expect(clock.flownSlots.contains(4), isTrue);
      expect(clock.flownSlots.contains(10), isFalse);
      clock.seek(_taken, ElevenDrawToGameClock.total);
      expect(clock.active, isFalse);
      expect(clock.introFade, isFalse);
    });
  });

  group('연결 장면', () {
    testWidgets('시작 장면에서 뽑힌 덱 자리는 점선이고 카드가 없다', (tester) async {
      final clock = ElevenDrawToGameClock()..seek(_taken, Duration.zero);
      addTearDown(clock.dispose);
      await _pumpTransition(tester, clock);

      for (final slot in _taken) {
        expect(_gapOpacity(tester, slot), 1);
        expect(_cardShown(tester, slot), 0);
      }
      expect(_cardShown(tester, 0), 1);
      expect(
        find.byKey(const ValueKey('eleven-transition-gap-0')),
        findsNothing,
      );
    });

    testWidgets('1.92초 뒤 뽑은 카드가 돌아와 덱이 11장이 된다', (tester) async {
      final clock = ElevenDrawToGameClock()
        ..seek(_taken, const Duration(milliseconds: 2520));
      addTearDown(clock.dispose);
      await _pumpTransition(tester, clock);

      for (final slot in _taken) {
        expect(_gapOpacity(tester, slot), 0);
      }
      for (var slot = 0; slot < 11; slot++) {
        expect(_cardShown(tester, slot), 1, reason: 'slot $slot');
      }
    });

    testWidgets('11장은 94px 간격 한 줄로 내려앉는다(1라운드 카드도 떨어지지 않음)', (tester) async {
      // 4.40초: 11장 모두 출발했고 아직 아무도 납작해지지 않았다.
      final clock = ElevenDrawToGameClock()
        ..seek(_taken, const Duration(milliseconds: 4400));
      addTearDown(clock.dispose);
      await _pumpTransition(tester, clock);

      for (var slot = 0; slot < 11; slot++) {
        final center = tester.getCenter(
          find.byKey(ValueKey('eleven-flying-card-$slot')),
        );
        // DrawToGameV2 `.fly`: 177, 271, 365 … 1117, 가운데 선 y 417.
        expect(center.dx, closeTo(177 + 94.0 * slot, 0.01), reason: '$slot');
        expect(center.dy, closeTo(417, 0.01), reason: '$slot');
      }
    });

    testWidgets('이긴 쪽 자리 카드는 빨간 외곽선과 함께 접힌다', (tester) async {
      final clock = ElevenDrawToGameClock()..seek(_taken, Duration.zero);
      addTearDown(clock.dispose);
      await _pumpTransition(tester, clock);

      bool outlined(int seat) => tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byKey(ValueKey('eleven-transition-seat-$seat')),
              matching: find.byType(DecoratedBox),
            ),
          )
          .any(
            (box) =>
                box.decoration is BoxDecoration &&
                (box.decoration as BoxDecoration).border?.top.color ==
                    ElevenNoirColors.accentRed,
          );
      // 픽스처의 선공은 b(위 자리).
      expect(outlined(1), isTrue);
      expect(outlined(0), isFalse);
    });

    testWidgets('연결이 끝나면 연결 레이어가 남지 않는다', (tester) async {
      final clock = ElevenDrawToGameClock()
        ..seek(_taken, ElevenDrawToGameClock.total);
      addTearDown(clock.dispose);
      await _pumpTransition(tester, clock);

      expect(find.byKey(const ValueKey('eleven-flying-card-0')), findsNothing);
      expect(find.byKey(const ValueKey('eleven-history-1')), findsOneWidget);
    });
  });

  testWidgets('T03-F4-D: 머문 뒤 딤과 선공 문구가 사라진다(언딤)', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<double> overlayOpacity({required bool out}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ElevenTabletBoardView(
            game: tabletFixture(ElevenTabletScreen.t03DrawFirst),
            screen: ElevenTabletScreen.t03DrawFirst,
            animate: false,
            drawFirstScale: 1,
            drawFirstOut: out,
            onPick: (_) {},
            rules: (_) => const SizedBox(),
            settings: (_) => const SizedBox(),
            onRestart: () {},
            onHome: () {},
          ),
        ),
      );
      return tester
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.byKey(const ValueKey('eleven-draw-first')),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity;
    }

    expect(await overlayOpacity(out: false), 1);
    expect(await overlayOpacity(out: true), 0);
  });
}

Duration _elapsed = Duration.zero;
