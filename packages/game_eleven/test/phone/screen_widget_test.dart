import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/animations/room_painter.dart';
import 'package:game_eleven/phone/animations/room_show.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/providers/game_stage.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/phone/widgets/cork_note.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/phone/widgets/turn_timer_chip.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

void main() {
  setUpAll(loadElevenTestFonts);

  final submit = find.byKey(const ValueKey('eleven-phone-submit'));

  Future<void> render(
    WidgetTester tester,
    PhoneCase fixture, {
    Size size = const Size(844, 390),
    void Function()? onSubmit,
    bool submitting = false,
    ElevenRoomShow? show,
    ValueChanged<int?>? onSelect,
  }) async {
    tester.view.physicalSize = size;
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
            submitting: submitting,
            show: show,
            onSelect: onSelect ?? (_) {},
            onSubmit: onSubmit ?? () {},
            onExit: () {},
            onRules: () {},
          ),
        ),
      ),
    );
  }

  PhoneCase caseOf(String id) => phoneCases.firstWhere((item) => item.id == id);

  PhoneCase altered(
    PhoneCase base, {
    Map<String, Object?> public = const {},
    Map<String, Object?> private = const {},
    bool keepSelection = true,
  }) => PhoneCase(
    base.id,
    {...base.public, ...public},
    uid: base.uid,
    private: {...base.private, ...private},
    selected: keepSelection ? base.selected : null,
    countdownSeconds: base.countdownSeconds,
    autoHoldElapsed: base.autoHoldElapsed,
    endRevealed: base.endRevealed,
    text: base.text,
    canSubmit: base.canSubmit,
  );

  ElevenRoomShow actorOf(WidgetTester tester) =>
      (tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('eleven-room-actor')),
                  )
                  .painter!
              as ElevenRoomActorPainter)
          .show;

  for (final fixture in phoneCases) {
    testWidgets('${fixture.id} renders from server snapshots', (tester) async {
      final semantics = tester.ensureSemantics();
      expect(fixture.screen.id, fixture.id);
      await render(tester, fixture);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('eleven-room')), findsOneWidget);
      final isEnd = const {'P08', 'P09', 'P10'}.contains(fixture.id);
      // 끝난 화면의 점수와 승패는 그림이라 읽어 주는 문구로 확인한다.
      expect(
        isEnd ? find.bySemanticsLabel(fixture.text) : find.text(fixture.text),
        findsOneWidget,
      );
      // #365: 게임 종료 화면에는 시안대로 상단 줄(점수 칩·?·나가기)이 없다.
      for (final key in const [
        'eleven-phone-score-chip',
        'eleven-phone-rules',
        'eleven-phone-exit',
      ]) {
        expect(
          find.byKey(ValueKey(key)),
          isEnd ? findsNothing : findsOneWidget,
          reason: '${fixture.id} $key',
        );
      }
      expect(
        find.byKey(const ValueKey('eleven-phone-waiting')),
        isEnd ? findsOneWidget : findsNothing,
      );
      if (isEnd) {
        expect(find.byType(ElevenPhoneStatusChip), findsNothing);
        expect(find.byType(ElevenTileRack), findsNothing);
      }
      semantics.dispose();
    });
  }

  testWidgets('끝난 화면은 승·패·무승부를 서로 다르게 그린다', (tester) async {
    for (final (id, outcome, mine, theirs) in [
      ('P08', ElevenRoomOutcome.win, 6, 2),
      ('P09', ElevenRoomOutcome.lose, 2, 6),
      ('P10', ElevenRoomOutcome.draw, 5, 5),
    ]) {
      await render(tester, caseOf(id));
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('eleven-room-verdict')),
                  )
                  .painter!
              as ElevenRoomVerdictPainter;
      expect(
        (painter.outcome, painter.mine, painter.theirs),
        (outcome, mine, theirs),
      );
    }
  });

  testWidgets('태블릿보다 먼저 승패를 말하지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    final show = ElevenRoomShow()..startEnd(animate: true);
    await render(tester, caseOf('P08'), show: show);
    expect(find.bySemanticsLabel(caseOf('P08').text), findsNothing);
    show.advance(2);
    await tester.pump();
    expect(find.bySemanticsLabel(caseOf('P08').text), findsOneWidget);
    semantics.dispose();

    // 라운드 결과: 태블릿이 공개하는 동안 휴대폰 점수는 이전 그대로다.
    await render(tester, caseOf('G6'));
    expect(find.text('2 : 1'), findsOneWidget);
    expect(find.text('3 : 1'), findsNothing);
  });

  testWidgets('score chip shows both chosen character faces', (tester) async {
    final p02 = phoneCases.firstWhere((fixture) => fixture.id == 'P02');
    await render(tester, p02);
    // 픽스처의 내 캐릭터는 'bear', 상대는 'bee'다. 좌석 글자 대신 두 얼굴을 그린다.
    MosiFace faceIn(String key) => tester.widget<MosiFace>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(MosiFace),
      ),
    );
    expect(find.byType(MosiFace), findsNWidgets(2));
    expect(faceIn('eleven-phone-avatar-me').characterId, 'bear');
    expect(faceIn('eleven-phone-avatar-opponent').characterId, 'bee');
    // “나” 글자는 빼고 [내 아바타] [2 : 1] [상대 아바타] 순서다.
    expect(find.text('나'), findsNothing);
    final me = tester.getCenter(
      find.byKey(const ValueKey('eleven-phone-avatar-me')),
    );
    final score = tester.getCenter(find.text('2 : 1'));
    final opponent = tester.getCenter(
      find.byKey(const ValueKey('eleven-phone-avatar-opponent')),
    );
    expect(me.dx < score.dx && score.dx < opponent.dx, isTrue);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('점수 나 2, 상대 1'), findsOneWidget);
    semantics.dispose();

    final noCharacter = PhoneCase(
      'P02',
      {
        ...p02.public,
        'players': {
          'a': {'uid': 'a', 'nickname': 'A', 'seatIndex': 0},
          'b': {'uid': 'b', 'nickname': 'B', 'seatIndex': 1},
        },
      },
      private: p02.private,
      countdownSeconds: p02.countdownSeconds,
      text: p02.text,
      canSubmit: p02.canSubmit,
    );
    await render(tester, noCharacter);
    // 캐릭터 값이 없으면 좌석 글자로 돌아간다(내 좌석 A, 상대 좌석 B).
    expect(find.byType(MosiFace), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-phone-avatar-me')),
        matching: find.text('A'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('eleven-phone-avatar-opponent')),
        matching: find.text('B'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('top bar follows P05-W: score, status flex, ?, exit, gap 12', (
    tester,
  ) async {
    await render(tester, caseOf('P05'));
    final score = tester.getRect(
      find.byKey(const ValueKey('eleven-phone-score-chip')),
    );
    final status = tester.getRect(find.byType(ElevenPhoneStatusChip));
    final rules = tester.getRect(
      find.byKey(const ValueKey('eleven-phone-rules')),
    );
    final exit = tester.getRect(
      find.byKey(const ValueKey('eleven-phone-exit')),
    );
    expect(score.left, 20);
    expect(score.top, 14);
    expect(score.height, 52);
    expect(status.height, 52);
    expect(rules.size, const Size(52, 52));
    expect(exit.size, const Size(52, 52));
    expect(exit.right, 844 - 20);
    for (final (left, right) in [
      (score, status),
      (status, rules),
      (rules, exit),
    ]) {
      expect(right.left - left.right, ElevenRoomLayout.topBarGap);
    }
  });

  testWidgets('안내 칸은 내가 할 일이 있을 때만 빨갛다', (tester) async {
    for (final (id, hot) in [
      ('P02', true),
      ('P05', true),
      ('P07', true),
      ('G1', true),
      ('P03', false),
      ('P04', false),
      ('G2', false),
      ('G6', false),
    ]) {
      await render(tester, caseOf(id));
      final chip = tester.widget<ElevenPhoneStatusChip>(
        find.byType(ElevenPhoneStatusChip),
      );
      expect(chip.hot, hot, reason: id);
    }
  });

  testWidgets('P02 submits one command with one tap; P03 has no button', (
    tester,
  ) async {
    var submitted = 0;
    await render(tester, caseOf('P02'), onSubmit: () => submitted++);
    expect(find.text('제출하기'), findsOneWidget);
    // 화면이 다시 그려지기 전에 연달아 눌러도 한 번만 낸다.
    final at = tester.getCenter(submit);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pump();
    expect(submitted, 1);
    // 카드를 미는 동안에는 버튼이 사라져 두 번 낼 수 없다.
    expect(submit, findsNothing);
    await tester.pump(const Duration(seconds: 3));

    await tester.pumpWidget(const SizedBox.shrink());
    await render(tester, caseOf('P03'), onSubmit: () => submitted++);
    expect(submit, findsNothing);
    expect(submitted, 1);
  });

  testWidgets('P07 last tile can be submitted without selecting', (
    tester,
  ) async {
    var submitted = 0;
    await render(
      tester,
      altered(caseOf('P07'), keepSelection: false),
      onSubmit: () => submitted++,
    );
    expect(find.bySemanticsLabel('흑 11 제출하기'), findsOneWidget);
    await tester.tap(submit);
    await tester.pump();
    expect(submitted, 1);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('제출하기 버튼은 시안 크기로 그리고, 밀거나 벗어나면 내지 않는다', (tester) async {
    var submitted = 0;
    await render(tester, caseOf('P02'), onSubmit: () => submitted++);
    // 아래 5px은 버튼 그림자다.
    expect(tester.getSize(submit), const Size(180, 57));
    final style = tester.widget<Text>(find.text('제출하기')).style!;
    expect(style.fontSize, 25);
    expect(style.fontWeight, FontWeight.w700);
    await tester.drag(submit, const Offset(0, -120));
    await tester.pump();
    expect(submitted, 0);
    expect(submit, findsOneWidget);
  });

  testWidgets('P02 cannot submit until a tile is selected', (tester) async {
    await render(tester, altered(caseOf('P02'), keepSelection: false));
    expect(submit, findsNothing);
  });

  testWidgets('제출하면 응답을 기다리지 않고 밀고, 거절되면 돌아온다', (tester) async {
    final p02 = caseOf('P02');
    await render(tester, p02);
    expect(actorOf(tester).actor, ElevenRoomActor.here);
    await tester.tap(submit);
    await tester.pump();
    expect(actorOf(tester).pushing, isTrue);
    expect(
      tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).remaining,
      isNot(contains(6)),
    );
    await render(tester, p02, submitting: true);
    await tester.pump(const Duration(milliseconds: 200));
    await render(tester, p02);
    expect(actorOf(tester).actor, ElevenRoomActor.arriving);
    expect(
      tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).remaining,
      contains(6),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(actorOf(tester).actor, ElevenRoomActor.here);
    expect(submit, findsOneWidget);
  });

  testWidgets('1라운드에서 새 판이 시작돼도 다시 고르고 낼 수 있다', (tester) async {
    PhoneCase game(int startedAt, String phase) => altered(
      caseOf('P02'),
      public: {'round': 1, 'startedAt': startedAt, 'phase': phase},
      private: {'tiles': ElevenHandOrder.byColor, 'played': <int>[]},
    );
    await render(tester, game(1, 'firstSubmit'));
    await tester.tap(submit);
    await tester.pump(const Duration(seconds: 3));
    expect(submit, findsNothing);
    await render(tester, game(2, 'drawPick'));
    await render(tester, game(2, 'firstSubmit'));
    await tester.pump();
    expect(
      tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).remaining,
      contains(6),
    );
    await tester.pump(const Duration(seconds: 9));
    expect(actorOf(tester).actor, ElevenRoomActor.here);
    expect(submit, findsOneWidget);
  });

  group('시작 인트로', () {
    final dark = find.byKey(const ValueKey('eleven-room-intro'));
    PhoneCase draw(int startedAt, {Map<String, int> picks = const {}}) =>
        altered(
          caseOf('G1'),
          public: {
            'startedAt': startedAt,
            'draw': {
              'purpose': 'firstPlayer',
              'order': ['a', 'b'],
              'picks': picks,
              'nextPickerUid': picks.isEmpty ? 'a' : 'b',
            },
          },
        );
    Future<void> open(WidgetTester tester, {bool still = false}) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget view(ElevenGameState game, ElevenPhoneScreen screen) =>
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(844, 390),
                disableAnimations: still,
              ),
              child: Scaffold(
                body: ElevenPhoneNoirView(
                  game: game,
                  uid: 'a',
                  screen: screen,
                  stage: resolveElevenPhoneStage(game, uid: 'a'),
                  selected: null,
                  submitting: false,
                  onSelect: (_) {},
                  onSubmit: () {},
                  onExit: () {},
                  onRules: () {},
                ),
              ),
            ),
          );
      await tester.pumpWidget(
        view(ElevenGameState.initial(), ElevenPhoneScreen.connecting),
      );
      await tester.pumpWidget(view(draw(1).game, draw(1).screen));
      await tester.pump();
    }

    final watch = find.descendant(
      of: find.byType(ElevenCorkNote),
      matching: find.text(ElevenScreenCopy.watchTablet),
    );
    final guide = find.descendant(
      of: find.byType(ElevenCorkNote),
      matching: find.text(ElevenScreenCopy.drawOnTablet),
    );

    testWidgets('새 판이 열리면 태블릿을 보라고 하고, 끝나면 뽑기 안내로 바뀐다', (tester) async {
      await open(tester);
      expect(dark, findsOneWidget);
      expect(watch, findsOneWidget);
      expect(guide, findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(dark, findsNothing);
      expect(watch, findsNothing);
      expect(guide, findsOneWidget);
    });

    testWidgets('동작 줄이기에서는 인트로 없이 뽑기 안내부터 보인다', (tester) async {
      await open(tester, still: true);
      expect(dark, findsNothing);
      expect(guide, findsOneWidget);
    });

    testWidgets('다시 하기에서 틀고, 도는 사이 뽑으면 바로 접는다', (tester) async {
      await render(tester, draw(1));
      // 화면이 처음부터 뽑기였으면(다시 들어옴) 틀지 않는다.
      expect(dark, findsNothing);
      await render(tester, draw(2));
      await tester.pump(const Duration(seconds: 1));
      expect(dark, findsOneWidget);
      await render(tester, draw(2, picks: {'a': 3}));
      await tester.pump();
      expect(dark, findsNothing);
      expect(watch, findsNothing);
    });
  });

  testWidgets('밀던 중 서버가 다른 타일을 냈으면 서버를 따른다', (tester) async {
    await render(tester, caseOf('P02'));
    await tester.tap(submit);
    await tester.pump();
    final tiles = [...caseOf('P02').game.private.tiles]..remove(7);
    await render(
      tester,
      altered(
        caseOf('P02'),
        public: {'phase': 'secondSubmit', 'turnUid': 'b'},
        private: {
          'tiles': tiles,
          'submission': {'round': 5, 'value': 7, 'auto': true},
        },
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    final rack = tester.widget<ElevenTileRack>(find.byType(ElevenTileRack));
    expect(rack.remaining, contains(6));
    expect(rack.remaining, isNot(contains(7)));
  });

  testWidgets('누르거나 끄는 중에 화면이 바뀌어도 오류가 나지 않는다', (tester) async {
    var submitted = 0;
    await render(tester, caseOf('P02'), onSubmit: () => submitted++);
    final onButton = await tester.startGesture(tester.getCenter(submit));
    await tester.pump(const Duration(milliseconds: 200));
    await render(tester, caseOf('P04'), onSubmit: () => submitted++);
    await tester.pump();
    await onButton.up();
    expect(tester.takeException(), isNull);
    expect(submitted, 0);

    final onTile = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('eleven-tile-2'))),
    );
    await onTile.moveBy(const Offset(30, 0));
    await tester.pump();
    await render(tester, caseOf('P08'));
    await tester.pump();
    await onTile.moveBy(const Offset(20, 0));
    await onTile.up();
    expect(tester.takeException(), isNull);
  });

  testWidgets('제출이 받아들여지면 다 민 뒤에 제출 완료 종이가 붙는다', (tester) async {
    await render(tester, caseOf('P02'));
    await tester.tap(submit);
    await tester.pump();
    await render(tester, caseOf('P02'), submitting: true);
    await render(tester, caseOf('P04'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ElevenCorkNote), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('제출 완료'), findsOneWidget);
    expect(actorOf(tester).actor, ElevenRoomActor.away);
  });

  testWidgets('후공은 바로 고를 수 있지만 캐릭터가 휴대폰에 도착한 뒤에만 낼 수 있다', (tester) async {
    ElevenPhoneStatusChip bar() =>
        tester.widget(find.byType(ElevenPhoneStatusChip));
    await render(tester, caseOf('P03'));
    expect(actorOf(tester).actor, ElevenRoomActor.away);
    await render(tester, caseOf('P05'));
    await tester.pump();
    // 선공이 태블릿에서 카드를 미는 동안: 타일만 고를 수 있다.
    expect(
      tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).enabled,
      isTrue,
    );
    expect(submit, findsNothing);
    expect(bar().hot, isFalse);
    expect(find.byType(ElevenPhoneTurnTimerChip), findsNothing);
    expect(actorOf(tester).time, -ElevenRoomMotion.arriveAfterPush);
    // 내려오기 시작하면 태블릿의 시간 선과 함께 남은 시간이 보인다.
    const step = Duration(milliseconds: 50);
    while (actorOf(tester).time < 0) {
      expect(submit, findsNothing);
      await tester.pump(step);
    }
    await tester.pump(step);
    expect(bar().hot, isTrue);
    expect(find.byType(ElevenPhoneTurnTimerChip), findsOneWidget);
    expect(submit, findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(actorOf(tester).actor, ElevenRoomActor.here);
    expect(submit, findsOneWidget);
  });

  testWidgets('남은 시간이 10초 안쪽이면 캐릭터를 기다리지 않고 낼 수 있다', (tester) async {
    await render(tester, caseOf('P03'));
    final base = caseOf('P05');
    await render(
      tester,
      PhoneCase(
        base.id,
        base.public,
        uid: base.uid,
        private: base.private,
        selected: base.selected,
        countdownSeconds: 5,
        text: base.text,
        canSubmit: base.canSubmit,
      ),
    );
    await tester.pump();
    expect(actorOf(tester).actor, ElevenRoomActor.arriving);
    expect(submit, findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
  });

  testWidgets('P06 shows the actual automatically submitted tile', (
    tester,
  ) async {
    final fixture = caseOf('P06');
    await render(tester, fixture);
    await tester.pump(const Duration(seconds: 1));
    expect(fixture.game.private.tiles, isNot(contains(0)));
    expect(tester.widget<ElevenCorkNote>(find.byType(ElevenCorkNote)).tile, 0);
    expect(
      tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).remaining,
      isNot(contains(0)),
    );
  });

  testWidgets('시간 초과면 캐릭터가 서둘러 민 뒤에 종이로 알려 준다', (tester) async {
    final p06 = caseOf('P06');
    await render(tester, caseOf('P05'));
    await render(tester, p06);
    await tester.pump();
    expect(actorOf(tester).push!.auto, isTrue);
    expect(actorOf(tester).push!.value, 0);
    expect(find.byType(ElevenCorkNote), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(p06.text), findsOneWidget);
  });

  testWidgets('내가 고르는 동안에만 캐릭터가 휴대폰에 있다', (tester) async {
    for (final fixture in phoneCases) {
      if (const {'P08', 'P09', 'P10'}.contains(fixture.id)) continue;
      await tester.pumpWidget(const SizedBox.shrink());
      await render(tester, fixture);
      expect(
        actorOf(tester).actor,
        const {'P02', 'P05', 'P07'}.contains(fixture.id)
            ? ElevenRoomActor.here
            : ElevenRoomActor.away,
        reason: fixture.id,
      );
    }
  });

  testWidgets('정렬을 누르면 세 가지가 펼쳐지고, 고르면 순서가 바뀌고 접힌다', (tester) async {
    final sort = find.byKey(const ValueKey('eleven-phone-sort'));
    final panel = find.byKey(const ValueKey('eleven-phone-sort-panel'));
    Finder option(String name) =>
        find.byKey(ValueKey('eleven-phone-sort-$name'));
    ElevenHandSort now() =>
        tester.widget<ElevenTileRack>(find.byType(ElevenTileRack)).order.sort;
    await render(tester, caseOf('G1'));
    expect(sort, findsNothing);

    await render(tester, caseOf('P03'));
    expect(find.text('정렬'), findsOneWidget);
    expect(panel, findsNothing);
    await tester.tap(sort);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(panel), ElevenRoomLayout.sortPanel);
    for (final name in ['숫자순', '색깔순', '내 순서']) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(option('number'));
    await tester.pump();
    expect(now(), ElevenHandSort.number);
    expect(panel, findsNothing);

    // 버튼을 다시 눌러도 접힌다.
    await tester.tap(sort);
    await tester.pump();
    expect(panel, findsOneWidget);
    await tester.tap(sort);
    await tester.pump();
    expect(panel, findsNothing);
    await tester.pump(const Duration(seconds: 1));

    // 화면이 바뀌어도 내가 고른 정렬은 남는다.
    await render(tester, caseOf('P05'));
    expect(now(), ElevenHandSort.number);
    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets('펼친 채 타일을 누르면 접히면서 그 타일이 바로 골라진다', (tester) async {
    final picks = <int?>[];
    await render(tester, caseOf('P02'), onSelect: picks.add);
    await tester.tap(find.byKey(const ValueKey('eleven-phone-sort')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const ValueKey('eleven-tile-0')));
    await tester.pump();
    expect(picks, [0]);
    expect(find.byKey(const ValueKey('eleven-phone-sort-panel')), findsNothing);
  });

  testWidgets('정렬 버튼은 펼침과 지금 고른 정렬을 읽어 준다', (tester) async {
    final semantics = tester.ensureSemantics();
    await render(tester, caseOf('P02'));
    final button = find.bySemanticsLabel('타일 정렬 바꾸기. 지금 색깔순');
    expect(
      tester.getSemantics(button),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
      ),
    );
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getSemantics(button), isSemantics(isExpanded: true));
    for (final (name, on) in [('숫자순', false), ('색깔순', true), ('내 순서', false)]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(name)),
        isSemantics(isButton: true, hasTapAction: true, isSelected: on),
        reason: name,
      );
    }
    semantics.dispose();
  });

  testWidgets('방이 667×375 휴대폰을 빈 띠 없이 채운다', (tester) async {
    for (final id in ['P02', 'P03', 'P08']) {
      await tester.pumpWidget(const SizedBox.shrink());
      await render(tester, caseOf(id), size: const Size(667, 375));
      expect(
        tester.getSize(find.byKey(const ValueKey('eleven-room'))),
        const Size(667, 375),
        reason: id,
      );
    }
  });

  testWidgets('정렬 버튼과 제출하기 버튼이 다이내믹 아일랜드에 가리지 않는다', (tester) async {
    tester.view.padding = const FakeViewPadding(left: 62, right: 62);
    addTearDown(tester.view.resetPadding);
    await render(tester, caseOf('P02'), size: const Size(874, 402));
    final sort = tester.getRect(
      find.byKey(const ValueKey('eleven-phone-sort')),
    );
    expect(sort.left, moreOrLessEquals(62));
    expect(tester.getRect(submit).right, moreOrLessEquals(874 - 62));
  });

  testWidgets('played order badges come only from private.played', (
    tester,
  ) async {
    await render(tester, caseOf('P05'));
    final rack = tester.widget<ElevenTileRack>(find.byType(ElevenTileRack));
    expect(rack.playOrderOf!(9), 1);
    expect(rack.playOrderOf!(2), 4);
    expect(rack.playOrderOf!(7), isNull);
  });

  // 휴대폰은 상대 플레이어를 닉네임 대신 “상대”·“상대방”으로 표시합니다.
  for (final fixture in phoneCases) {
    testWidgets('${fixture.id} never shows the opponent nickname', (
      tester,
    ) async {
      final opponentUid = fixture.uid == 'a' ? 'b' : 'a';
      final named = PhoneCase(
        fixture.id,
        {
          ...fixture.public,
          'players': {
            fixture.uid: {
              'uid': fixture.uid,
              'nickname': '내닉네임',
              'seatIndex': fixture.uid == 'a' ? 0 : 1,
            },
            opponentUid: {
              'uid': opponentUid,
              'nickname': '라이벌닉',
              'seatIndex': opponentUid == 'a' ? 0 : 1,
            },
          },
        },
        uid: fixture.uid,
        private: fixture.private,
        selected: fixture.selected,
        countdownSeconds: fixture.countdownSeconds,
        autoHoldElapsed: fixture.autoHoldElapsed,
        endRevealed: fixture.endRevealed,
        text: fixture.text,
        canSubmit: fixture.canSubmit,
      );
      await render(tester, named);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('라이벌닉'), findsNothing);
      expect(find.textContaining('내닉네임'), findsNothing);
    });
  }

  testWidgets('667×375 and long nicknames do not overflow', (tester) async {
    final base = phoneCases.firstWhere((item) => item.id == 'P03');
    final fixture = PhoneCase(
      base.id,
      {
        ...base.public,
        'players': {
          'a': {'uid': 'a', 'nickname': '아주길고긴닉네임열두글자이상', 'seatIndex': 0},
          'b': {'uid': 'b', 'nickname': '상대방닉네임도아주길게작성', 'seatIndex': 1},
        },
      },
      uid: base.uid,
      selected: base.selected,
      text: base.text,
    );
    await render(tester, fixture, size: const Size(667, 375));
    expect(tester.takeException(), isNull);
  });

  testWidgets('P05-W warning starts at 10 seconds only on my submit turn', (
    tester,
  ) async {
    PhoneCase nearDeadline(String id, int seconds) {
      final base = phoneCases.firstWhere((item) => item.id == id);
      return PhoneCase(
        base.id,
        base.public,
        uid: base.uid,
        private: base.private,
        selected: base.selected,
        countdownSeconds: seconds,
        text: base.text,
        canSubmit: base.canSubmit,
      );
    }

    final flash = find.byType(ElevenTimeWarningFlash);
    // P02: 내 차례 12초 전 → 아직 경고 없음.
    await render(tester, nearDeadline('P02', 12));
    await tester.pump();
    expect(flash, findsNothing);
    // P02: 9초 전 → 태블릿 링과 같은 10초 구간이라 P05-W 번쩍임이 깔립니다
    // (오버레이는 다음 프레임에 붙습니다).
    await render(tester, nearDeadline('P02', 9));
    await tester.pump();
    expect(flash, findsOneWidget);
    // P03: 상대 차례는 마감이 가까워도 깜빡이지 않습니다.
    await render(tester, nearDeadline('P03', 9));
    await tester.pump();
    expect(flash, findsNothing);
  });
}
