import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/sound/app_sounds.dart';
import 'package:game_kit/tablet/animations/card_deal_animation.dart';
import 'package:game_liars_poker/game_copy.dart';
import 'package:game_liars_poker/game_theme.dart';
import 'package:game_liars_poker/game_sounds.dart';
import 'package:game_liars_poker/shared/widgets/card_face_view.dart';
import 'package:game_liars_poker/tablet/animations/truth_lie_shuffle_animation.dart';
import 'package:game_liars_poker/tablet/providers/game_stage.dart';
import 'package:game_liars_poker/tablet/tablet_board.dart';

void main() {
  test('인원별 덱은 15장부터 늘고 홀수 덱은 진실이 한 장 더 많다', () {
    expect(liarsPokerDeckCounts(2), (truth: 8, lie: 7));
    expect(liarsPokerDeckCounts(3), (truth: 8, lie: 7));
    expect(liarsPokerDeckCounts(4), (truth: 10, lie: 10));
    expect(liarsPokerDeckCounts(5), (truth: 13, lie: 12));
    expect(liarsPokerDeckCounts(6), (truth: 15, lie: 15));
  });

  test('휴대폰·태블릿 규칙 문구는 새 덱 장수와 홀수 구성을 안내한다', () {
    final originalLocale = GameLocale.current;
    addTearDown(() => GameLocale.current = originalLocale);
    final cases = <(Locale, String, String)>[
      (const Locale('ko'), '15·20·25·30장', '홀수 덱은 진실 카드가'),
      (const Locale('en'), '15, 20, 25, or 30 cards', 'one extra Truth card'),
      (
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
        '15、20、25 或 30 张',
        '奇数张时真话牌',
      ),
      (
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        '15、20、25 或 30 張',
        '奇數張時真話牌',
      ),
    ];

    for (final (locale, deckText, oddText) in cases) {
      GameLocale.current = locale;
      expect(LiarsPokerCopy.phoneRules, contains(deckText));
      expect(LiarsPokerCopy.phoneRules, contains(oddText));
      expect(LiarsPokerCopy.tabletRules, contains(deckText));
      expect(LiarsPokerCopy.tabletRules, contains(oddText));
    }
  });

  test('카드 섞기는 전용 음원 대신 미리 준비된 공용 분배음을 사용한다', () {
    expect(LiarsPokerSounds.shufflePass, AppSounds.dealing);
    expect(AppSounds.preloadTargets, contains(AppSounds.dealing));
    expect(LiarsPokerSounds.preloadTargets, isNot(contains(AppSounds.dealing)));
  });

  testWidgets('공용 분배음 콜백은 마지막 섞기 패스에 맞춰 한 번 호출된다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final passes = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        home: TruthLieShuffleAnimation(
          truthCardCount: 8,
          lieCardCount: 12,
          cardWidth: 140,
          cardRadius: 9.8,
          onShufflePassStarted: passes.add,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(TruthLieShuffleAnimation.entryDuration);
    // 새 컨트롤러의 첫 틱에서 기준 시각을 잡은 뒤 실제 경과 시간을 보냅니다.
    await tester.pump(const Duration(milliseconds: 1));
    // 섞기는 전시(2.4배 빠르게, 약 1.01초) + 머무름 2초 뒤에 시작합니다.
    await tester.pump(const Duration(milliseconds: 2995));
    expect(passes, isEmpty);

    await tester.pump(const Duration(milliseconds: 30));
    expect(passes, [0]);
    // 섞기는 한 번뿐이라 더 울리지 않습니다.
    await tester.pump(const Duration(milliseconds: 500));
    expect(passes, [0]);
    await tester.pump(const Duration(milliseconds: 590));
    expect(passes, [0]);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('분배 전에는 진실 카드만 실제 장수만큼 앞면으로 깔고 장수 문구는 쓰지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiarsPokerTabletGameLayer(
            stage: LiarsPokerTabletStage.dealing,
            flowConfig: buildLiarsPokerTabletFlowConfig(roundNumber: 1),
            playerCount: 4,
            playerSeatIndexes: const [0, 1, 2, 3],
            dealPlayerSeatIndexes: const [0, 1, 2, 3],
            cardsPerPlayer: 5,
            truthCardCount: 8,
            lieCardCount: 12,
            unrevealedCardCount: 0,
            roundNumber: 1,
            cardPileVersion: 1,
            table: 'TRUTH',
            remainingCardCounts: const [5, 5, 5, 5],
            currentTurnPlayerIndex: 0,
            onDealCompleted: () {},
            onRoundRevealCompleted: () {},
            onRestartGame: () {},
            onExitToLobby: () {},
            winnerPlayer: null,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('이번 판 진실 카드'), findsOneWidget);
    // 거짓 카드도 덱에 뒷면으로 남아 함께 섞이므로 전체 장수만큼 그립니다.
    expect(find.byType(LiarsPokerCardView), findsNWidgets(20));
    expect(find.textContaining('×'), findsNothing);

    // 진실 카드를 다 뒤집은 뒤(덱 등장 + 전시)에는 진실 앞면만 보이고 거짓
    // 앞면은 한 장도 없습니다.
    await tester.pump(const Duration(milliseconds: 630));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    List<LiarsCardFace> faces() => [
      for (final view in tester.widgetList<LiarsPokerCardView>(
        find.byType(LiarsPokerCardView),
      ))
        view.face,
    ];
    expect(faces().where((face) => face == LiarsCardFace.truth), hasLength(8));
    expect(faces().where((face) => face == LiarsCardFace.lie), isEmpty);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('서버가 장수를 보내지 않아도 덱 규칙으로 진실·거짓 장수를 채운다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _dealingLayer(roundNumber: 1, truthCardCount: 0, lieCardCount: 0),
    );
    await tester.pump();

    final shuffle = tester.widget<TruthLieShuffleAnimation>(
      find.byType(TruthLieShuffleAnimation),
    );
    expect(shuffle.truthCardCount, 10);
    expect(shuffle.lieCardCount, 10);
    expect(find.byType(LiarsPokerCardView), findsNWidgets(20));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('첫 라운드 카드 분배는 태블릿 탭 없이 자동으로 끝난다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var completed = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiarsPokerTabletGameLayer(
            stage: LiarsPokerTabletStage.dealing,
            flowConfig: buildLiarsPokerTabletFlowConfig(roundNumber: 1),
            playerCount: 4,
            playerSeatIndexes: const [0, 1, 2, 3],
            dealPlayerSeatIndexes: const [0, 1, 2, 3],
            cardsPerPlayer: 5,
            truthCardCount: 8,
            lieCardCount: 12,
            unrevealedCardCount: 0,
            roundNumber: 1,
            cardPileVersion: 1,
            table: 'TRUTH',
            remainingCardCounts: const [5, 5, 5, 5],
            currentTurnPlayerIndex: 0,
            onDealCompleted: () => completed += 1,
            onRoundRevealCompleted: () {},
            onRestartGame: () {},
            onExitToLobby: () {},
            winnerPlayer: null,
          ),
        ),
      ),
    );

    // 덱 진입과 분배는 각각 별도 애니메이션 컨트롤러가 담당합니다. 두
    // 컨트롤러가 모두 안정화될 때까지 기다려 자동 완료 콜백을 확인합니다.
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(completed, 1);
    expect(find.bySemanticsLabel('카드 분배 시작'), findsNothing);
  });

  testWidgets('섞기가 끝나면 덱을 다시 떨어뜨리지 않고 분배로 이어진다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_dealingLayer(roundNumber: 1));
    await tester.pump();
    // 덱 등장 + 전시·섞기가 끝나기 직전까지는 분배가 시작되지 않습니다.
    await tester.pump(
      TruthLieShuffleAnimation.entryDuration + const Duration(milliseconds: 10),
    );
    await tester.pump();
    await tester.pump(
      TruthLieShuffleAnimation.shuffleDuration -
          const Duration(milliseconds: 100),
    );
    expect(find.byType(TruthLieShuffleAnimation), findsOneWidget);
    expect(find.byType(CardDealAnimation), findsNothing);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    final deal = tester.widget<CardDealAnimation>(
      find.byType(CardDealAnimation),
    );
    expect(deal.playDeckEntry, isFalse);
    expect(deal.reserveCardCount, 0);
    expect(find.byKey(const ValueKey('reserved-card-0')), findsNothing);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  });

  testWidgets('다음 라운드의 섞기는 ROUND 안내가 끝난 뒤에 시작한다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_dealingLayer(roundNumber: 2));
    await tester.pump(const Duration(milliseconds: 620));
    // 안내(1.9초)가 끝나기 전이므로 섞기 길이를 지나도 분배로 넘어가지 않습니다.
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byType(TruthLieShuffleAnimation), findsOneWidget);
    expect(find.byType(CardDealAnimation), findsNothing);

    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(TruthLieShuffleAnimation), findsNothing);
  });
}

Widget _dealingLayer({
  required int roundNumber,
  int truthCardCount = 8,
  int lieCardCount = 12,
}) => MaterialApp(
  home: Scaffold(
    body: LiarsPokerTabletGameLayer(
      stage: LiarsPokerTabletStage.dealing,
      flowConfig: buildLiarsPokerTabletFlowConfig(roundNumber: roundNumber),
      playerCount: 4,
      playerSeatIndexes: const [0, 1, 2, 3],
      dealPlayerSeatIndexes: const [0, 1, 2, 3],
      cardsPerPlayer: 5,
      truthCardCount: truthCardCount,
      lieCardCount: lieCardCount,
      unrevealedCardCount: 0,
      roundNumber: roundNumber,
      cardPileVersion: 1,
      table: 'TRUTH',
      remainingCardCounts: const [5, 5, 5, 5],
      currentTurnPlayerIndex: 0,
      onDealCompleted: () {},
      onRoundRevealCompleted: () {},
      onRestartGame: () {},
      onExitToLobby: () {},
      winnerPlayer: null,
    ),
  ),
);
