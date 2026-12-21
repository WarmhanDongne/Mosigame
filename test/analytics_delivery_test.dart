import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/analytics/usage_telemetry.dart' show UsageTelemetry;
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
}
