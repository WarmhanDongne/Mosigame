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
    expect(find.text('개별 이벤트 데이터는 최대 14개월 보관돼요'), findsOneWidget);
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

  testWidgets('개인정보 안내는 휴대폰 폭과 가운데 정렬 닫기 버튼을 사용한다', (tester) async {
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

    final frame = tester.widget<MosiDialogFrame>(find.byType(MosiDialogFrame));
    expect(frame.width, 340);
    final close = tester.widget<MosiButton>(
      find.widgetWithText(MosiButton, '닫기'),
    );
    expect(close.expand, isTrue);
    expect(find.text('4. 동의를 거부할 권리'), findsOneWidget);
    expect(find.text('5. 동의 철회'), findsOneWidget);
  });
}
