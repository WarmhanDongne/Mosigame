import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/analytics/widgets/analytics_consent_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('동의 상태는 14개월이 지나면 다시 선택 대기 상태가 된다', () async {
    var now = DateTime.utc(2026, 12, 5);
    final store = AnalyticsConsentStore(now: () => now);

    await store.write(AnalyticsConsent.granted);
    expect(await store.read(), AnalyticsConsent.granted);

    now = DateTime.utc(2028, 2, 4);
    expect(await store.read(), AnalyticsConsent.unknown);
  });

  testWidgets('최초 동의 모달에서 거부·동의를 선택할 수 있다', (tester) async {
    final store = const AnalyticsConsentStore();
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
    expect(find.text('동의하지 않기'), findsOneWidget);
    await tester.tap(find.text('동의'));
    await tester.pumpAndSettle();
    expect(await store.read(), AnalyticsConsent.granted);
  });

  testWidgets('프로필 통계 토글이 동의 상태를 바꾼다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = const AnalyticsConsentStore();
    final tracker = MosigameAnalytics(store: store);
    await store.write(AnalyticsConsent.denied);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AnalyticsConsentSettingsRow(tracker: tracker)),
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

  testWidgets('개인정보 안내는 휴대폰 폭과 가운데 정렬 닫기 버튼을 사용한다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = const AnalyticsConsentStore();
    await store.write(AnalyticsConsent.denied);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnalyticsConsentSettingsRow(
            tracker: MosigameAnalytics(store: store),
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
    final privacyBody = tester.widget<MosiBalancedText>(
      find.byType(MosiBalancedText),
    );
    expect(privacyBody.maxLines, 4);
    expect(privacyBody.data, contains('동의한 경우에만 익명 통계를 전송합니다.'));
    expect(privacyBody.data, contains('프로필에서 언제든지 철회할 수 있습니다.'));
  });
}
