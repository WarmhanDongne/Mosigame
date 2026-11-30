import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_final_call/game_final_call.dart';
import 'package:game_final_call/game_sounds.dart';
import 'package:game_final_call/tutorial/final_call_tutorial.dart';
import 'package:game_liars_poker/game_liars_poker.dart';
import 'package:game_liars_poker/game_sounds.dart';
import 'package:game_liars_poker/phone/phone_board.dart';
import 'package:game_liars_poker/phone/screens/game_screen.dart';
import 'package:game_liars_poker/shared/widgets/card_face_view.dart';
import 'package:game_liars_poker/tutorial/liars_tutorial.dart';
import 'package:game_russian_roulette/game_russian_roulette.dart';
import 'package:game_russian_roulette/game_sounds.dart';
import 'package:game_russian_roulette/src/tutorial.dart';
import 'package:game_kit/phone/widgets/game_action_tour.dart';
import 'package:game_kit/sound/providers/sound_provider.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('주요 세 게임은 자동 튜토리얼을 등록한다', () {
    final finalCall = const FinalCallGame().tutorial;
    final liars = const LiarsPokerGame().tutorial;
    final roulette = const RussianRouletteGame().tutorial;

    expect(finalCall, isA<FinalCallTutorial>());
    expect(liars, isA<LiarsPokerQuickTutorial>());
    expect(roulette, isA<RussianRouletteTutorial>());
    expect(finalCall.autoPlay, isTrue);
    expect(liars.autoPlay, isTrue);
    expect(roulette.autoPlay, isTrue);
  });

  test('주요 세 게임 튜토리얼은 실제 게임과 같은 BGM을 사용한다', () {
    expect(
      const FinalCallTutorial().backgroundMusicAsset,
      FinalCallSounds.background,
    );
    expect(
      const LiarsPokerQuickTutorial().backgroundMusicAsset,
      LiarsPokerSounds.background,
    );
    expect(
      const RussianRouletteTutorial().backgroundMusicAsset,
      RussianRouletteSounds.background,
    );
  });

  test('라이어스만 게임 시작 전 전체 화면 튜토리얼을 자동 실행하지 않는다', () {
    expect(const LiarsPokerGame().runsTutorialBeforeGameStart, isFalse);
    expect(const FinalCallGame().runsTutorialBeforeGameStart, isTrue);
    expect(const RussianRouletteGame().runsTutorialBeforeGameStart, isTrue);
  });

  test('라이어스 손패 조작 안내는 한 장면을 3초 동안 유지한다', () {
    expect(LiarsPokerPhoneTiming.actionTourStartDelay, Duration.zero);
    expect(
      LiarsPokerPhoneTiming.actionTourHold,
      const Duration(milliseconds: 3000),
    );
  });

  test('라이어스 조작 안내는 카드 공개가 끝난 첫 자기 턴에만 시작한다', () {
    bool eligible({
      bool checked = false,
      bool running = false,
      bool spectator = false,
      bool revealing = false,
      bool revealed = true,
      bool myTurn = true,
      bool hasCards = true,
      String phase = 'playing',
    }) => shouldStartLiarsActionTour(
      alreadyChecked: checked,
      running: running,
      isSpectator: spectator,
      revealInProgress: revealing,
      hasRevealedHand: revealed,
      isMyTurn: myTurn,
      hasHandCards: hasCards,
      phase: phase,
    );

    expect(eligible(), isTrue);
    expect(eligible(myTurn: false), isFalse);
    expect(eligible(revealing: true), isFalse);
    expect(eligible(revealed: false), isFalse);
    expect(eligible(checked: true), isFalse);
    expect(eligible(spectator: true), isFalse);
    expect(eligible(phase: 'dealing'), isFalse);
  });

  testWidgets('조작 안내 첫 프레임은 별도 합성 레이어 없이 투명 구멍을 그린다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              const ColoredBox(color: Colors.black),
              GameActionTour(
                startDelay: const Duration(milliseconds: 1),
                steps: const [
                  GameTourStep(
                    rect: Rect.fromLTWH(20, 20, 120, 80),
                    caption: '손패를 확인하세요',
                  ),
                ],
                onFinished: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(GameActionTour), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GameActionTour),
        matching: find.byType(CustomPaint),
      ),
      paints..path(),
    );
  });

  test('자동 튜토리얼은 끝 화면 전까지 양수인 재생 시간을 제공한다', () {
    final tutorials = [
      const FinalCallTutorial(),
      const LiarsPokerQuickTutorial(),
      const RussianRouletteTutorial(),
    ];

    for (final tutorial in tutorials) {
      expect(tutorial.stepCount, greaterThan(1), reason: tutorial.gameId);
      for (var step = 0; step < tutorial.endStep; step++) {
        expect(
          tutorial.autoDuration(step),
          greaterThan(Duration.zero),
          reason: '${tutorial.gameId} step $step',
        );
      }
    }
    expect(const FinalCallTutorial().phoneLandscape, isTrue);
    expect(const LiarsPokerQuickTutorial().phoneLandscape, isFalse);
    expect(const RussianRouletteTutorial().phoneLandscape, isFalse);
  });

  testWidgets('세 게임의 모든 자동 튜토리얼 단계가 양쪽 기기에서 그려진다', (tester) async {
    final players = [
      for (var i = 0; i < 6; i++)
        TutorialPlayer(
          uid: 'u$i',
          nickname: '참가자 ${i + 1}',
          characterId: 'character_$i',
          seatIndex: i,
        ),
    ];
    final tutorials = <GameTutorial>[
      const FinalCallTutorial(),
      const LiarsPokerQuickTutorial(),
      const RussianRouletteTutorial(),
    ];

    for (final tutorial in tutorials) {
      for (var step = 0; step < tutorial.stepCount; step++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox.fromSize(
                  size: tutorial.tabletDesignSize,
                  child: Builder(
                    builder: (context) => tutorial.buildTablet(
                      context,
                      TutorialTabletView(
                        size: tutorial.tabletDesignSize,
                        players: players,
                        step: step,
                        phase: 0,
                        round: 1,
                        entries: const {},
                        ended: step == tutorial.endStep,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          tester.takeException(),
          isNull,
          reason: '${tutorial.gameId} tablet step $step',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: FittedBox(
                child: SizedBox.fromSize(
                  size: tutorial.phoneDesignSize,
                  child: Builder(
                    builder: (context) => tutorial.buildPhone(
                      context,
                      TutorialPhoneView(
                        me: players.first,
                        players: players,
                        step: step,
                        phase: 0,
                        round: 1,
                        done: false,
                        value: '',
                        memo: '',
                        doneCount: 0,
                        ended: step == tutorial.endStep,
                        complete: (_, {memo}) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 20));
        expect(
          tester.takeException(),
          isNull,
          reason: '${tutorial.gameId} phone step $step',
        );
      }
    }
  });

  testWidgets('라이어스 뒤집기 예시 카드는 하단까지 잘리지 않는다', (tester) async {
    const tutorial = LiarsPokerQuickTutorial();
    final players = [
      for (var i = 0; i < 4; i++)
        TutorialPlayer(
          uid: 'u$i',
          nickname: '참가자 ${i + 1}',
          characterId: 'character_$i',
          seatIndex: i,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox.fromSize(
            size: tutorial.tabletDesignSize,
            child: Builder(
              builder: (context) => tutorial.buildTablet(
                context,
                TutorialTabletView(
                  size: tutorial.tabletDesignSize,
                  players: players,
                  step: 3,
                  phase: 0,
                  round: 1,
                  entries: const {},
                  ended: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 20));

    for (final faces in const ['t', 'tl', 'ttt', 'ltl']) {
      final caseFinder = find.byKey(
        ValueKey('liars-tutorial-case-$faces-cards'),
      );
      final caseRect = tester.getRect(caseFinder);
      expect(caseRect.height, liarsCardDesignSize.height * 70 / 200 + 4);

      final cards = find.descendant(
        of: caseFinder,
        matching: find.byType(LiarsPokerCardView),
      );
      expect(cards, findsWidgets);
      for (final card in cards.evaluate()) {
        final cardRect = tester.getRect(
          find.byElementPredicate((e) => e == card),
        );
        expect(
          cardRect.bottom,
          lessThanOrEqualTo(caseRect.bottom),
          reason: '$faces 카드 하단이 예시 영역을 벗어남',
        );
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('파이널콜 튜토리얼의 팀 강조는 프로필 얼굴을 색으로 덮지 않는다', (tester) async {
    const tutorial = FinalCallTutorial();
    final players = [
      for (var i = 0; i < 4; i++)
        TutorialPlayer(
          uid: 'u$i',
          nickname: '참가자 ${i + 1}',
          characterId: 'character_$i',
          seatIndex: i,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox.fromSize(
            size: tutorial.tabletDesignSize,
            child: Builder(
              builder: (context) => tutorial.buildTablet(
                context,
                TutorialTabletView(
                  size: tutorial.tabletDesignSize,
                  players: players,
                  step: 1,
                  phase: 0,
                  round: 1,
                  entries: const {},
                  ended: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    for (final seat in [0, 2]) {
      final profile = find.byKey(ValueKey('final-call-tutorial-profile-$seat'));
      final focus = find.byKey(ValueKey('final-call-tutorial-focus-$seat'));
      expect(profile, findsOneWidget);
      expect(focus, findsOneWidget);

      final decoration = tester.widget<Container>(focus).decoration;
      expect(decoration, isA<BoxDecoration>());
      final box = decoration! as BoxDecoration;
      expect(box.color, isNull, reason: '강조 링 중심은 투명해야 함');
      expect(box.boxShadow, isNull, reason: '색 그림자가 얼굴 안쪽을 덮지 않아야 함');
      expect(box.border, isNotNull);

      final profileRect = tester.getRect(profile);
      final focusRect = tester.getRect(focus);
      expect((focusRect.center - profileRect.center).distance, lessThan(1));
      expect(focusRect.width - profileRect.width, greaterThanOrEqualTo(20));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('라이어스 튜토리얼의 좌석 강조는 프로필 얼굴을 색으로 덮지 않는다', (tester) async {
    const tutorial = LiarsPokerQuickTutorial();
    final players = [
      for (var i = 0; i < 4; i++)
        TutorialPlayer(
          uid: 'u$i',
          nickname: '참가자 ${i + 1}',
          characterId: 'character_$i',
          seatIndex: i,
        ),
    ];

    Future<void> pumpStep(int step) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.fromSize(
              size: tutorial.tabletDesignSize,
              child: Builder(
                builder: (context) => tutorial.buildTablet(
                  context,
                  TutorialTabletView(
                    size: tutorial.tabletDesignSize,
                    players: players,
                    step: step,
                    phase: 0,
                    round: 1,
                    entries: const {},
                    ended: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }

    Future<void> expectTransparentRing(int seat) async {
      final ring = find.byKey(ValueKey('liars-tutorial-seat-ring-$seat'));
      expect(ring, findsOneWidget);
      final decoration = tester.widget<DecoratedBox>(ring).decoration;
      expect(decoration, isA<BoxDecoration>());
      final box = decoration as BoxDecoration;
      expect(box.color, isNull, reason: '강조 고리 중심은 투명해야 함');
      expect(box.boxShadow, isNull, reason: '색 그림자가 프로필을 덮지 않아야 함');
      expect(box.border, isNotNull);
    }

    await pumpStep(2);
    await expectTransparentRing(0);

    await pumpStep(6);
    await expectTransparentRing(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('상세 튜토리얼은 끝까지 본 뒤 한 번만 완료 처리한다', (tester) async {
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: GameTutorialStandalonePage(
          tutorial: const _FastTutorial(),
          device: GameTutorialStandaloneDevice.phone,
          onCompleted: () async => completions++,
        ),
      ),
    );

    expect(find.text('phone 0'), findsOneWidget);
    expect(completions, 0);

    await tester.pump(const Duration(milliseconds: 11));
    expect(
      find.byKey(const ValueKey('standalone-tutorial-done')),
      findsOneWidget,
    );
    expect(completions, 1);

    await tester.tap(find.byKey(const ValueKey('standalone-tutorial-replay')));
    await tester.pump();
    expect(find.text('phone 0'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('standalone-tutorial-done')),
      findsNothing,
    );

    await tester.pump(const Duration(milliseconds: 11));
    expect(completions, 1);
  });

  testWidgets('상세 튜토리얼은 진입 시 BGM을 재생하고 이탈 시 정지한다', (tester) async {
    final sound = _TutorialSound();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: GameTutorialStandalonePage(
            tutorial: const _FastTutorial(),
            device: GameTutorialStandaloneDevice.tablet,
            onCompleted: () async {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(sound.calls, ['play tutorial.mp3']);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(sound.calls, ['play tutorial.mp3', 'stop']);
  });

  testWidgets('로비를 가린 뒤 정리된 BGM 채널에서 튜토리얼 음악을 시작한다', (tester) async {
    final sound = _TutorialSound();
    await tester.pumpWidget(
      ChangeNotifierProvider<SoundProvider>.value(
        value: sound,
        child: MaterialApp(
          home: LobbyMusic(
            track: 'lobby.mp3',
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  PageRouteBuilder<void>(
                    transitionDuration: const Duration(milliseconds: 120),
                    pageBuilder: (_, _, _) => GameTutorialStandalonePage(
                      tutorial: const _FastTutorial(),
                      device: GameTutorialStandaloneDevice.tablet,
                      onCompleted: () async {},
                    ),
                  ),
                ),
                child: const Text('튜토리얼 열기'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(sound.calls, ['play lobby.mp3']);

    await tester.tap(find.text('튜토리얼 열기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();

    expect(sound.calls, ['play lobby.mp3', 'play tutorial.mp3']);
  });
}

class _FastTutorial extends GameTutorial {
  const _FastTutorial();

  @override
  String get gameId => 'fast';

  @override
  String get backgroundMusicAsset => 'tutorial.mp3';

  @override
  String get title => 'Fast';

  @override
  int get stepCount => 2;

  @override
  bool get autoPlay => true;

  @override
  Duration autoDuration(int step) => const Duration(milliseconds: 10);

  @override
  bool isInfo(int step, int phase) => true;

  @override
  Widget buildTablet(BuildContext context, TutorialTabletView view) =>
      Center(child: Text('tablet ${view.step}'));

  @override
  Widget buildPhone(BuildContext context, TutorialPhoneView view) =>
      Center(child: Text('phone ${view.step}'));
}

class _TutorialSound extends SoundProvider {
  _TutorialSound() : super(preferences: _TutorialPreferences());

  final calls = <String>[];
  String? _currentBgmAsset;

  @override
  Future<void> playBgm(String assetPath) async {
    _currentBgmAsset = assetPath;
    calls.add('play $assetPath');
  }

  @override
  Future<void> stopBgm() async {
    _currentBgmAsset = null;
    calls.add('stop');
  }

  @override
  Future<void> stopBgmIfCurrent(String assetPath) async {
    if (_currentBgmAsset == assetPath) await stopBgm();
  }
}

class _TutorialPreferences implements SharedPreferencesAsync {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
