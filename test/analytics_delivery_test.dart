import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/analytics/usage_telemetry.dart'
    show UsageTelemetry, UsageTelemetryView;
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('no events before consent; revocation drops pending events', () async {
    final delivered = <String>[];
    final analytics = MosigameAnalytics(
      useFirebase: false,
      store: AnalyticsConsentStore(accountScope: () => 'test-account'),
      sendForTest: (name, params) async => delivered.add(name),
    );
    await analytics.initialize();
    await analytics.log(MosigameAnalyticsEvent.roomCreate);
    expect(delivered, isEmpty);
    await analytics.setConsent(AnalyticsConsent.granted);
    await analytics.log(MosigameAnalyticsEvent.roomCreate);
    expect(delivered, contains('room_create'));
    await analytics.setConsent(AnalyticsConsent.denied);
    await analytics.log(MosigameAnalyticsEvent.roomCreate);
    expect(delivered.where((name) => name == 'room_create'), hasLength(1));
    await analytics.setConsent(AnalyticsConsent.granted);
    expect(delivered.where((name) => name == 'app_launch'), hasLength(1));
  });

  test('same game event is sent once across tracker recreation', () async {
    final delivered = <String>[];
    Future<void> send(String name, Map<String, Object> params) async {
      delivered.add(name);
    }

    final store = AnalyticsConsentStore(accountScope: () => 'test-account');
    final first = MosigameAnalytics(
      useFirebase: false,
      store: store,
      sendForTest: send,
    );
    await first.initialize();
    await first.setConsent(AnalyticsConsent.granted);
    await first.log(
      MosigameAnalyticsEvent.gameFinish,
      parameters: {'game_id': 'final_call'},
      onceKey: 'private-instance/end',
    );
    final second = MosigameAnalytics(
      useFirebase: false,
      store: store,
      sendForTest: send,
    );
    await second.initialize();
    await second.log(
      MosigameAnalyticsEvent.gameFinish,
      parameters: {'game_id': 'final_call'},
      onceKey: 'private-instance/end',
    );
    expect(delivered.where((name) => name == 'game_finish'), hasLength(1));
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getStringList('analytics.delivered.v1')!.single,
      isNot(contains('private-instance')),
    );
  });

  test('only bounded, non-identifying parameters are transmitted', () {
    expect(
      sanitizeAnalyticsParameters({
        'game_id': 'liars_poker',
        'room_code': 'ABCDE',
        'nickname': 'Kim',
        'uid': 'secret',
        'reason': 'private error including room code ABCDE',
        'duration_seconds': 42,
        'player_count': 4,
        'source': 'qr',
        'custom': true,
      }),
      {
        'game_id': 'liars_poker',
        'reason': 'unknown',
        'duration_seconds': 42,
        'player_count': 4,
        'source': 'qr',
      },
    );
  });

  test('consent is isolated by account and signed-out state', () async {
    var account = 'account-a';
    final store = AnalyticsConsentStore(accountScope: () => account);
    await store.write(AnalyticsConsent.granted);
    account = 'account-b';
    expect(await store.read(), AnalyticsConsent.unknown);
    await store.write(AnalyticsConsent.denied);
    account = 'account-a';
    expect(await store.read(), AnalyticsConsent.granted);
    account = 'signed_out';
    expect(await store.read(), AnalyticsConsent.unknown);
    await store.write(AnalyticsConsent.granted);
    account = 'account-b';
    expect(await store.read(), AnalyticsConsent.denied);
  });

  test('old device-wide consent is not inherited by another account', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AnalyticsConsentStore.consentKey, 'granted');
    await prefs.setInt(
      AnalyticsConsentStore.decidedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    final store = AnalyticsConsentStore(accountScope: () => 'new-account');
    expect(await store.read(), AnalyticsConsent.unknown);
  });

  test(
    'controller game snapshots count one start and one final outcome',
    () async {
      final delivered = <String>[];
      final tracker = MosigameAnalytics(
        useFirebase: false,
        store: AnalyticsConsentStore(accountScope: () => 'test-account'),
        sendForTest: (name, params) async => delivered.add(name),
      );
      await tracker.initialize();
      await tracker.setConsent(AnalyticsConsent.granted);
      UsageTelemetry.sink = tracker.log;
      addTearDown(() => UsageTelemetry.sink = null);
      final playing = {
        'gameType': 'russian_roulette',
        'gameInstanceId': 'local-instance-2',
        'status': 'playing',
        'players': {'a': {}, 'b': {}},
      };
      UsageTelemetry.observeGame(playing);
      UsageTelemetry.observeGame(playing);
      UsageTelemetry.observeGame({
        ...playing,
        'status': 'finished',
        'finishReason': 'winner',
        'startedAt': 1000,
        'finishedAt': 61000,
      });
      UsageTelemetry.observeGame({
        ...playing,
        'status': 'finished',
        'finishReason': 'winner',
        'startedAt': 1000,
        'finishedAt': 61000,
      });
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(delivered.where((name) => name == 'game_start'), hasLength(1));
      expect(delivered.where((name) => name == 'game_finish'), hasLength(1));
      expect(delivered, isNot(contains('game_abandon')));
    },
  );

  group('모든 게임 통계', () {
    late List<(String, Map<String, Object?>, String?)> sent;

    setUp(() {
      sent = [];
      UsageTelemetry.sink = (event, {parameters = const {}, onceKey}) async =>
          sent.add((event.name, parameters, onceKey));
    });
    tearDown(() => UsageTelemetry.sink = null);

    test('등록한 게임은 모두 시작을 세고 게임 이름이 전송에서 빠지지 않는다', () {
      for (final game in UsageTelemetry.games) {
        sent.clear();
        UsageTelemetry.observeGame({
          'gameType': game,
          'gameInstanceId': 'instance-$game',
          'status': 'playing',
          'players': {'a': {}, 'b': {}, 'c': {}},
        });
        expect(sent.single.$1, 'game_start', reason: game);
        expect(sanitizeAnalyticsParameters(sent.single.$2), {
          'game_id': game,
          'player_count': 3,
        }, reason: game);
      }
    });

    test('마피아 진영 승리와 무승부는 끝까지 한 판으로 센다', () {
      for (final reason in UsageTelemetry.naturalReasons) {
        sent.clear();
        UsageTelemetry.observeGame({
          'gameType': 'mafia',
          'gameInstanceId': 'instance-$reason',
          'status': 'finished',
          'finishReason': reason,
          'startedAt': 1000,
          'finishedAt': 301000,
        });
        expect(sent.single.$1, 'game_finish', reason: reason);
        expect(sent.single.$2['reason'], 'natural', reason: reason);
        expect(sent.single.$2['duration_seconds'], 300, reason: reason);
      }
    });

    test('윷놀이는 마지막 갱신 시각으로 플레이 시간을 재고 중간 종료는 따로 센다', () {
      const yut = {
        'gameType': 'yut',
        'gameInstanceId': 'instance-yut',
        'status': 'finished',
        'startedAt': 1000,
        'updatedAt': 121000,
      };
      UsageTelemetry.observeGame({...yut, 'finishReason': 'winner'});
      UsageTelemetry.observeGame({...yut, 'finishReason': 'manual'});
      expect(sent.map((event) => event.$1), ['game_finish', 'game_abandon']);
      expect(sent.map((event) => event.$2['duration_seconds']), [120, 120]);
    });

    testWidgets('결과는 한 판에 한 번, 룰북은 열 때마다 센다', (tester) async {
      Future<void> show(Widget child) async {
        await tester.pumpWidget(child);
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
      }

      const result = UsageTelemetryView.result(
        gameId: 'holdem',
        instance: 'game-1',
        child: SizedBox.shrink(),
      );
      const rulebook = UsageTelemetryView.rulebook(
        gameId: 'mafia',
        device: 'phone',
        child: SizedBox.shrink(),
      );
      await show(result);
      await show(rulebook);
      expect(
        sent[0],
        (
          'game_result_view',
          {'game_id': 'holdem', 'device_role': 'tablet'},
          'holdem/game-1/result',
        ).matcher,
      );
      expect(
        sent[1],
        (
          'rulebook_open',
          {'game_id': 'mafia', 'device_role': 'phone'},
          null,
        ).matcher,
      );
    });
  });
}

extension on (String, Map<String, Object?>, String?) {
  /// 레코드 안의 Map은 내용이 같아도 다른 값이라 항목마다 비교합니다.
  Matcher get matcher => isA<(String, Map<String, Object?>, String?)>()
      .having((event) => event.$1, 'name', $1)
      .having((event) => event.$2, 'parameters', equals($2))
      .having((event) => event.$3, 'onceKey', $3);
}
