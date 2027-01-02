// ELEVEN 튜토리얼 두 개(1분 요약·첫 플레이)가 모든 단계·장면을 넘침 없이 그리는지,
// 그리고 진행 규칙(단계 수·자동 시간·연습 단계·완료 키)이 시안과 같은지 확인합니다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_eleven/game_eleven.dart';
import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_eleven/tutorial/tutorial.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';

import '../support/eleven_test_support.dart';

const _players = [
  TutorialPlayer(uid: 'a', nickname: '양동이', characterId: 'bear', seatIndex: 0),
  TutorialPlayer(uid: 'b', nickname: '팝콘', characterId: 'cat', seatIndex: 1),
];

const _locales = [
  Locale('ko'),
  Locale('en'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

TutorialTabletView _tablet(
  GameTutorial tutorial,
  int step,
  int phase, {
  Set<String> done = const {},
  VoidCallback? advance,
}) => TutorialTabletView(
  size: tutorial.tabletDesignSize,
  players: _players,
  step: step,
  phase: phase,
  round: 0,
  entries: {
    for (final uid in done)
      uid: TutorialEntry(
        uid: uid,
        sid: 's',
        step: step,
        phase: phase,
        done: true,
      ),
  },
  ended: false,
  advance: advance,
);

TutorialPhoneView _phone(
  int step,
  int phase, {
  required int me,
  bool done = false,
  void Function(String value)? onComplete,
}) => TutorialPhoneView(
  me: _players[me],
  players: _players,
  step: step,
  phase: phase,
  round: 0,
  done: done,
  value: '',
  memo: '',
  doneCount: 0,
  ended: false,
  complete: (value, {memo}) => onComplete?.call(value),
  skipOn: false,
  toggleSkip: () {},
);

Future<void> _pump(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Material(
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  );
  // 문구가 들어오고 보드 구간이 조금 재생되도록 시간을 보냅니다.
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  setUpAll(loadElevenTestFonts);
  tearDown(() => GameLocale.current = const Locale('ko'));

  test('게임 등록: 로비·게임 안 다시 보기는 1분 요약, 시작 전은 첫 플레이', () {
    const game = ElevenGame();
    expect(game.tutorial, isA<ElevenQuickTutorial>());
    // 게임 안 태블릿 룰북 '게임 설명 다시 보기'도 '게임 설명 전체 보기'와 같은 1분 요약입니다.
    expect(elevenRoomReplayTutorial, isA<ElevenQuickTutorial>());
    expect(elevenRoomReplayTutorial.progressId, game.tutorial.progressId);
    expect(game.firstPlayTutorial, isA<ElevenFirstPlayTutorial>());
    expect(game.runsTutorialBeforeGameStart, isTrue);
    // 휴대폰이 두 튜토리얼을 구분하고 완료 기록도 따로 남깁니다(Rules: 40자 이하).
    expect(game.tutorial.progressId, 'eleven');
    expect(game.firstPlayTutorial.progressId, 'eleven_first_play');
    expect(game.firstPlayTutorial.progressId.length, lessThanOrEqualTo(40));
  });

  test('1분 요약은 시안 단계 길이대로 자동 진행한다', () {
    const quick = ElevenQuickTutorial();
    expect(quick.autoPlay, isTrue);
    expect(quick.phoneLandscape, isTrue);
    expect(quick.stepCount, 10);
    const seconds = [2.5, 3.0, 3.0, 9.4, 7.8, 5.7, 5.0, 5.5, 8.5];
    for (var i = 0; i < seconds.length; i++) {
      expect(
        quick.autoDuration(i),
        Duration(milliseconds: (seconds[i] * 1000).round()),
        reason: '$i단계',
      );
    }
  });

  testWidgets('1분 요약 끝 문구는 시안대로 게임 설명 끝이다', (tester) async {
    GameLocale.current = const Locale('ko');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              const ElevenQuickTutorial().buildAutoEndSlogan(context),
        ),
      ),
    );
    expect(find.text('게임 설명 끝'), findsOneWidget);
    expect(find.textContaining('1분'), findsNothing);
  });

  test('첫 플레이는 11단계, 선공 뽑기·타일 내기만 두 장면 연습이다', () {
    const full = ElevenFirstPlayTutorial();
    expect(full.autoPlay, isFalse);
    expect(full.stepCount, 11);
    for (var step = 0; step < full.endStep; step++) {
      final practice = step == 2 || step == 4;
      expect(full.isInfo(step, 0), !practice, reason: '$step단계');
      expect(full.phaseCount(step), practice ? 2 : 1, reason: '$step단계');
    }
  });

  testWidgets('1분 요약 모든 단계를 네 언어로 넘침 없이 그린다', (tester) async {
    addTearDown(tester.view.reset);
    const quick = ElevenQuickTutorial();
    for (final locale in _locales) {
      GameLocale.current = locale;
      for (var step = 0; step < quick.stepCount; step++) {
        await _pump(
          tester,
          quick.tabletDesignSize,
          Builder(
            builder: (c) => quick.buildTablet(c, _tablet(quick, step, 0)),
          ),
        );
        expect(tester.takeException(), isNull, reason: '태블릿 $locale $step');
        for (final me in [0, 1]) {
          await _pump(
            tester,
            quick.phoneDesignSize,
            Builder(
              builder: (c) => quick.buildPhone(c, _phone(step, 0, me: me)),
            ),
          );
          expect(tester.takeException(), isNull, reason: '휴대폰 $locale $step');
        }
      }
    }
  });

  testWidgets('첫 플레이 모든 단계·장면을 네 언어로 넘침 없이 그린다', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    for (final locale in _locales) {
      GameLocale.current = locale;
      for (var step = 0; step < full.stepCount; step++) {
        for (var phase = 0; phase < full.phaseCount(step); phase++) {
          for (final done in [
            <String>{},
            {'a', 'b'},
          ]) {
            await _pump(
              tester,
              full.tabletDesignSize,
              Builder(
                builder: (c) =>
                    full.buildTablet(c, _tablet(full, step, phase, done: done)),
              ),
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '태블릿 $locale $step-$phase',
            );
          }
          for (final me in [0, 1]) {
            await _pump(
              tester,
              full.phoneDesignSize,
              Builder(
                builder: (c) => full.buildPhone(c, _phone(step, phase, me: me)),
              ),
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '휴대폰 $locale $step-$phase',
            );
          }
        }
      }
    }
  });

  testWidgets('선공 뽑기 연습은 태블릿 카드를 눌러 뽑고, 휴대폰은 안내만 보인다', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    // 휴대폰은 두 사람 모두 아무것도 보내지 않습니다(태블릿이 진행).
    final reports = <String, String>{};
    for (final phase in [0, 1]) {
      for (final me in [0, 1]) {
        await _pump(
          tester,
          full.phoneDesignSize,
          Builder(
            builder: (c) => full.buildPhone(
              c,
              _phone(2, phase, me: me, onComplete: (v) => reports['$me'] = v),
            ),
          ),
        );
      }
    }
    expect(reports, isEmpty);

    // 태블릿: A 차례에 카드를 누르면 뽑기 연출 뒤 한 번만 다음 장면으로 넘깁니다.
    for (final phase in [0, 1]) {
      var advanced = 0;
      await _pump(
        tester,
        full.tabletDesignSize,
        Builder(
          builder: (c) => full.buildTablet(
            c,
            _tablet(full, 2, phase, advance: () => advanced++),
          ),
        ),
      );
      final card = find.byKey(const ValueKey('eleven-tutorial-draw-card'));
      expect(card, findsOneWidget, reason: '$phase 장면');
      await tester.tap(card);
      await tester.tap(card, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(advanced, 0, reason: '연출이 끝나기 전에는 넘기지 않습니다');
      await tester.pump(const Duration(seconds: 2));
      expect(advanced, 1, reason: '$phase 장면');
      expect(card, findsNothing, reason: '뽑은 뒤에는 누름 표시가 사라집니다');
    }
  });

  testWidgets('타일 내기 연습: 차례인 휴대폰만 제출하고 기다리는 휴대폰은 바로 마친다', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    final reports = <String, String>{};
    // A 차례: B는 그리자마자 마칩니다.
    await _pump(
      tester,
      full.phoneDesignSize,
      Builder(
        builder: (c) => full.buildPhone(
          c,
          _phone(4, 0, me: 1, onComplete: (v) => reports['b-wait'] = v),
        ),
      ),
    );
    expect(reports['b-wait'], 'wait');

    // B 차례: B가 제출하기를 누릅니다.
    await _pump(
      tester,
      full.phoneDesignSize,
      Builder(
        builder: (c) => full.buildPhone(
          c,
          _phone(4, 1, me: 1, onComplete: (v) => reports['b-submit'] = v),
        ),
      ),
    );
    await tester.tapAt(const Offset(689, 296));
    expect(reports['b-submit'], 'submit');
  });

  testWidgets('선공 뽑기 연습의 카드는 리모컨의 확인으로도 뽑는다', (tester) async {
    addTearDown(tester.view.reset);
    const full = ElevenFirstPlayTutorial();
    var advanced = 0;
    await _pump(
      tester,
      full.tabletDesignSize,
      Builder(
        builder: (c) =>
            full.buildTablet(c, _tablet(full, 2, 0, advance: () => advanced++)),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('eleven-tutorial-draw-card')),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 2));
    expect(advanced, 1);
  });
}
