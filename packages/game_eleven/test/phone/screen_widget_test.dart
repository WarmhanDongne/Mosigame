import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/noir_view.dart';
import 'package:game_eleven/phone/widgets/tile_rack.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/widgets/noir_crown.dart';
import 'package:game_eleven/shared/widgets/noir_stage.dart';
import 'package:game_eleven/shared/widgets/noir_tile.dart';

import '../support/eleven_test_support.dart';
import 'screen_fixtures.dart';

void main() {
  setUpAll(loadElevenTestFonts);

  Future<void> render(
    WidgetTester tester,
    PhoneCase fixture, {
    Size size = const Size(844, 390),
    void Function()? onSubmit,
    double turnProgress = 1,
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
            submitting: false,
            onSelect: (_) {},
            onSubmit: onSubmit ?? () {},
            onExit: () {},
            onRules: () {},
            turnProgress: turnProgress,
          ),
        ),
      ),
    );
  }

  for (final fixture in phoneCases) {
    testWidgets('${fixture.id} renders from server snapshots', (tester) async {
      expect(fixture.screen.id, fixture.id);
      await render(tester, fixture);
      expect(tester.takeException(), isNull);
      expect(find.byType(ElevenNoirStage), findsOneWidget);
      expect(find.text(fixture.text), findsWidgets);
      if (fixture.id == 'P08' || fixture.id == 'P09') {
        expect(find.byType(ElevenNoirCrown), findsOneWidget);
      }
      if (fixture.id == 'P10') {
        expect(find.byType(ElevenNoirCrown), findsNWidgets(2));
        // 상단 점수 칩이 없으므로 최종 점수는 무승부 안내의 접근성 문구로 전달한다.
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == ElevenScreenCopy.drawSemantics(5, 5),
          ),
          findsOneWidget,
        );
      }
      final isEnd = const {'P08', 'P09', 'P10'}.contains(fixture.id);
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
      if (isEnd) expect(find.byType(ElevenPhoneStatusChip), findsNothing);
      if (fixture.id == 'G6') {
        final tiles = tester
            .widgetList<ElevenNoirTile>(find.byType(ElevenNoirTile))
            .where((tile) => tile.spec == ElevenTileSpec.phoneGuideColor)
            .toList();
        expect(tiles.map((tile) => (tile.face, tile.value)), [
          (ElevenTileFace.black, null),
          (ElevenTileFace.white, null),
        ]);
      }
    });
  }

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

  testWidgets('top bar follows P05-W: score, status flex, ?, exit, gap 14', (
    tester,
  ) async {
    await render(tester, phoneCases.firstWhere((item) => item.id == 'P05'));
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
    expect(score.height, 52);
    expect(status.height, 52);
    expect(rules.size, const Size(52, 52));
    expect(exit.size, const Size(52, 52));
    expect(exit.right, 844 - 20);
    expect(status.left - score.right, 14);
    expect(rules.left - status.right, 14);
    expect(exit.left - rules.right, 14);
    expect(score.center.dy, 16 + 28);
  });

  testWidgets('P03 empty panel has no pre-select prompt or dash', (
    tester,
  ) async {
    PhoneCase unselected(String id) {
      final base = phoneCases.firstWhere((fixture) => fixture.id == id);
      return PhoneCase(
        base.id,
        base.public,
        uid: base.uid,
        private: base.private,
        countdownSeconds: base.countdownSeconds,
        text: base.text,
        canSubmit: base.canSubmit,
      );
    }

    // 2026-11-29 하준 요청: 후공 미리 선택 전 빈 패널에 안내 문구·“—”를 쓰지 않는다.
    await render(tester, unselected('P03'));
    expect(find.text('미리 골라 둘 수 있어요'), findsNothing);
    expect(find.text('—'), findsNothing);

    // 선공 고르는 중(P02)의 빈 패널 안내는 그대로다.
    await render(tester, unselected('P02'));
    expect(find.text('타일을 골라 주세요'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('P02 selection submits one command; P03 is locked', (
    tester,
  ) async {
    var submitted = 0;
    final p02 = phoneCases.firstWhere((fixture) => fixture.id == 'P02');
    await render(tester, p02, onSubmit: () => submitted++);
    await tester.tap(find.byKey(const ValueKey('eleven-phone-submit')));
    expect(submitted, 1);
    final p03 = phoneCases.firstWhere((fixture) => fixture.id == 'P03');
    await render(tester, p03, onSubmit: () => submitted++);
    await tester.tap(find.byKey(const ValueKey('eleven-phone-submit')));
    expect(submitted, 1);
  });

  testWidgets('P07 last tile can be submitted', (tester) async {
    var submitted = 0;
    final fixture = phoneCases.firstWhere((item) => item.id == 'P07');
    await render(tester, fixture, onSubmit: () => submitted++);
    expect(find.text('마지막 타일이에요 · 제출 버튼을 눌러 주세요'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('eleven-phone-submit')));
    expect(submitted, 1);
  });

  testWidgets('P02 cannot submit until a tile is selected', (tester) async {
    final base = phoneCases.firstWhere((item) => item.id == 'P02');
    final fixture = PhoneCase(
      base.id,
      base.public,
      private: base.private,
      countdownSeconds: base.countdownSeconds,
      text: base.text,
    );
    var submitted = 0;
    await render(tester, fixture, onSubmit: () => submitted++);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ElevenNoirTile &&
            widget.face == ElevenTileFace.placeholder,
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('eleven-phone-submit')));
    expect(submitted, 0);
  });

  testWidgets('P06 shows the actual automatically submitted tile', (
    tester,
  ) async {
    final fixture = phoneCases.firstWhere((item) => item.id == 'P06');
    await render(tester, fixture);
    expect(fixture.game.private.tiles, isNot(contains(0)));
    final tiles = tester.widgetList<ElevenNoirTile>(
      find.byType(ElevenNoirTile),
    );
    expect(
      tiles.any(
        (tile) =>
            tile.value == 0 &&
            tile.spec == ElevenTileSpec.phoneHand &&
            tile.state == ElevenTileState.used,
      ),
      isTrue,
    );
    expect(
      tiles.any(
        (tile) => tile.value == 0 && tile.spec != ElevenTileSpec.phoneHand,
      ),
      isTrue,
    );
  });

  testWidgets('turn backgrounds follow turnUid', (tester) async {
    for (final (id, color) in [
      ('P03', ElevenV2Colors.turnInk),
      ('P05', ElevenV2Colors.turnCream),
    ]) {
      await render(tester, phoneCases.firstWhere((item) => item.id == id));
      final fill = tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .where((box) => box.color == color);
      expect(fill, isNotEmpty, reason: id);
    }
  });

  testWidgets('turn color fills the full 667×375 phone, including letterbox', (
    tester,
  ) async {
    for (final (id, color) in [
      ('P02', ElevenV2Colors.turnCream),
      ('P05', ElevenV2Colors.turnCream),
      ('P03', ElevenV2Colors.turnInk),
    ]) {
      await render(
        tester,
        phoneCases.firstWhere((item) => item.id == id),
        size: const Size(667, 375),
      );
      final outer = find
          .ancestor(
            of: find.byType(FittedBox),
            matching: find.byType(ColoredBox),
          )
          .first;
      expect(tester.widget<ColoredBox>(outer).color, color, reason: id);
      expect(tester.getSize(outer), const Size(667, 375), reason: id);
    }
  });

  testWidgets('P-Turn interpolates the stage and pops the submit button', (
    tester,
  ) async {
    final fixture = phoneCases.firstWhere((item) => item.id == 'P05');
    await render(tester, fixture, turnProgress: 0);
    expect(
      tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .any((box) => box.color == ElevenV2Colors.turnInk),
      isTrue,
    );
    await render(tester, fixture, turnProgress: .5);
    final button = find.byKey(const ValueKey('eleven-phone-submit'));
    final transform = tester.widget<Transform>(
      find.ancestor(of: button, matching: find.byType(Transform)).first,
    );
    expect(transform.transform.storage[0], closeTo(1.04, .001));
    await render(tester, fixture, turnProgress: 1);
    expect(
      tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .any((box) => box.color == ElevenV2Colors.turnCream),
      isTrue,
    );
  });

  testWidgets('played order badges come only from private.played', (
    tester,
  ) async {
    final base = phoneCases.firstWhere((item) => item.id == 'P05');
    final fixture = PhoneCase(
      base.id,
      base.public,
      uid: base.uid,
      private: {
        ...base.private,
        'played': [9, 5, 1, 2],
      },
      selected: base.selected,
      countdownSeconds: base.countdownSeconds,
      text: base.text,
    );
    await render(tester, fixture);
    final rack = tester.widget<ElevenTileRack>(find.byType(ElevenTileRack));
    expect(rack.playOrderOf!(9), 1);
    expect(rack.playOrderOf!(2), 4);
    expect(find.text('4'), findsWidgets);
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
      if (fixture.id == 'P08') {
        expect(find.text('내닉네임'), findsOneWidget);
      }
      if (fixture.id == 'P09' || fixture.id == 'P10') {
        expect(find.text('상대방'), findsOneWidget);
      }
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
