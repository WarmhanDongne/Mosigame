import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  AnalyticsConsentStore testStore({DateTime Function()? now}) =>
      AnalyticsConsentStore(
        accountScope: () => 'test-account',
        now: now ?? DateTime.now,
      );

  test('동의 상태는 14개월이 지나면 다시 선택 대기 상태가 된다', () async {
    var now = DateTime.utc(2026, 12, 5);
    final store = testStore(now: () => now);

    await store.write(AnalyticsConsent.granted);
    expect(await store.read(), AnalyticsConsent.granted);

    now = DateTime.utc(2028, 2, 4);
    expect(await store.read(), AnalyticsConsent.unknown);
  });

  testWidgets('최초 동의 모달에서 거부·동의를 선택할 수 있다', (tester) async {
    final store = testStore();
    final tracker = MosigameAnalytics(store: store);
    await tester.pumpWidget(
      MaterialApp(
        home: AnalyticsConsentGate(
          tracker: tracker,
          store: store,
          child: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('모시겜을 함께 개선해 주세요'), findsOneWidget);
    expect(find.byKey(const Key('analytics-consent-card')), findsOneWidget);
    expect(
      // 단어가 줄 중간에서 끊기지 않게 처리한 문구라 같은 함수를 거쳐 찾습니다.
      find.text(mosiKeepWords('동의하지 않아도 모든 게임을 똑같이 쓸 수 있어요 · 최대 14개월 보관')),
      findsOneWidget,
    );
    expect(find.text('동의하지 않기'), findsOneWidget);

    // 개인정보처리방침은 같은 카드 안에서 열리고 돌아가기로 닫힌다.
    await tester.tap(find.byKey(const ValueKey('analytics-open-policy')));
    await tester.pumpAndSettle();
    expect(find.text('개인정보처리방침'), findsOneWidget);
    expect(find.text('5. 동의 철회'), findsOneWidget);
    expect(find.text('동의'), findsNothing);
    await tester.tap(find.text('← 돌아가기'));
    await tester.pumpAndSettle();
    expect(find.text('모시겜을 함께 개선해 주세요'), findsOneWidget);
    await tester.tap(find.text('동의'));
    await tester.pumpAndSettle();
    expect(await store.read(), AnalyticsConsent.granted);
  });

  testWidgets('프로필 통계 토글이 동의 상태를 바꾼다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = testStore();
    final tracker = MosigameAnalytics(store: store);
    await store.write(AnalyticsConsent.denied);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalyticsConsentSettingsRow(tracker: tracker, store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final description = tester.widget<Text>(find.text('익명 통계를 보내지 않아요'));
    expect(description.maxLines, 1);
    expect(description.softWrap, isFalse);
    final before = tester.getSize(find.byType(AnalyticsConsentSettingsRow));
    await tester.tap(find.byKey(const ValueKey('analytics-consent-toggle')));
    await tester.pumpAndSettle();
    expect(await store.read(), AnalyticsConsent.granted);
    expect(
      tester.getSize(find.byType(AnalyticsConsentSettingsRow)).height,
      before.height,
    );
    expect(find.text('개선을 위해 익명 통계를 보내고 있어요'), findsOneWidget);
  });

  testWidgets('프로필 통계가 켜지면 성공 색상 스위치를 사용한다', (tester) async {
    final store = testStore();
    final tracker = MosigameAnalytics(store: store);
    await store.write(AnalyticsConsent.granted);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalyticsConsentSettingsRow(tracker: tracker, store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = tester.widget<Switch>(
      find.byKey(const ValueKey('analytics-consent-toggle')),
    );
    expect(toggle.value, isTrue);
    expect(toggle.activeTrackColor, MosiColorTheme.base.success);
  });

  testWidgets('개인정보 안내는 휴대폰 폭 안에 들어가고 긴 닫기 버튼을 쓴다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = testStore();
    await store.write(AnalyticsConsent.denied);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalyticsConsentSettingsRow(
            tracker: MosigameAnalytics(store: store),
            store: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byKey(const Key('lobby-modal-card')));
    expect(card.width, lessThanOrEqualTo(320));
    final close = tester.getRect(
      find.byKey(const Key('analytics-policy-close')),
    );
    // 닫기는 카드 안쪽 폭을 모두 씁니다.
    expect(close.width, greaterThan(card.width * .8));
    expect(find.text('4. 동의를 거부할 권리'), findsOneWidget);
    expect(find.text('5. 동의 철회'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
