import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart' show mosiKeepWords;
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_privacy_section.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_privacy_dialog.dart';
import 'package:project00/platform/home/newgui/tablet/parts/tablet_lobby_top_bar.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'system_map/shot_support.dart';

/// 태블릿에는 프로필 화면이 없어, 첫 동의 팝업 뒤에는 로비 위쪽 메뉴에서만 익명
/// 통계 동의를 바꿀 수 있습니다.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => GameLocale.current = const Locale('ko'));

  Future<void> pumpBar(
    WidgetTester tester, {
    required Locale locale,
    AnalyticsConsentStore? store,
    MosigameAnalytics? tracker,
    bool privacy = true,
    Size size = const Size(1194, 834),
  }) async {
    GameLocale.current = locale;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: LobbyCanvas(
            design: LobbyProtoStyle.tabletCanvas,
            builder: (context, metrics) => Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: metrics.px(40)),
                child: TabletLobbyTopBar(
                  roomCode: 'K7M2Q',
                  onStore: () {},
                  onLanguage: () {},
                  onHowTo: () {},
                  onRoom: () {},
                  onPrivacy: privacy
                      ? () => showTabletLobbyPrivacy(
                          context,
                          store: store,
                          tracker: tracker,
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('위쪽 메뉴에서 동의를 끄고 다시 켤 수 있다', (tester) async {
    final store = AnalyticsConsentStore(accountScope: () => 'tablet');
    final tracker = MosigameAnalytics(store: store, useFirebase: false);
    await store.write(AnalyticsConsent.granted);
    await pumpBar(
      tester,
      locale: const Locale('ko'),
      store: store,
      tracker: tracker,
    );

    await tester.tap(find.byKey(const ValueKey('lobby-menu-privacy')));
    await tester.pumpAndSettle();
    expect(find.text('개인정보 설정'), findsOneWidget);
    expect(find.text(PhoneAccountText.statsOn), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tablet-privacy-stats')));
    await tester.pumpAndSettle();
    expect(await store.read(), AnalyticsConsent.denied);
    expect(find.text(PhoneAccountText.statsOff), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tablet-privacy-stats')));
    await tester.pumpAndSettle();
    expect(await store.read(), AnalyticsConsent.granted);

    await tester.tap(find.byKey(const ValueKey('tablet-privacy-done')));
    await tester.pumpAndSettle();
    expect(find.text('개인정보 설정'), findsNothing);
  });

  testWidgets('아직 고르지 않았으면 켜졌다고 보여 주지 않는다', (tester) async {
    final store = AnalyticsConsentStore(accountScope: () => 'tablet');
    await pumpBar(
      tester,
      locale: const Locale('ko'),
      store: store,
      tracker: MosigameAnalytics(store: store, useFirebase: false),
    );
    await tester.tap(find.byKey(const ValueKey('lobby-menu-privacy')));
    await tester.pumpAndSettle();
    expect(tester.widget<LobbySwitch>(find.byType(LobbySwitch)).on, isFalse);
    expect(find.text(PhoneAccountText.statsOff), findsOneWidget);
  });

  testWidgets('처리방침은 태블릿에서 바꾸는 곳도 알려 준다', (tester) async {
    final store = AnalyticsConsentStore(accountScope: () => 'tablet');
    await pumpBar(
      tester,
      locale: const Locale('ko'),
      store: store,
      tracker: MosigameAnalytics(store: store, useFirebase: false),
    );
    await tester.tap(find.byKey(const ValueKey('lobby-menu-privacy')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tablet-privacy-policy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('analytics-policy-card')), findsOneWidget);
    // 단어가 줄 중간에서 끊기지 않게 처리한 문구라 같은 함수를 거쳐 찾습니다.
    expect(find.textContaining(mosiKeepWords('태블릿은')), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in const [Size(1194, 834), Size(1024, 768)]) {
      testWidgets('메뉴와 팝업이 넘치지 않는다 · $locale · ${size.width.toInt()}', (
        tester,
      ) async {
        // 테스트 기본 글꼴은 글자가 모두 정사각형이라 영어가 실제보다 훨씬 넓습니다.
        // 넘침은 앱 글꼴로 재야 합니다.
        await loadSystemMapFonts(tester);
        final store = AnalyticsConsentStore(accountScope: () => 'tablet');
        await pumpBar(
          tester,
          locale: locale,
          size: size,
          store: store,
          tracker: MosigameAnalytics(store: store, useFirebase: false),
        );
        await tester.tap(find.byKey(const ValueKey('lobby-menu-privacy')));
        await tester.pumpAndSettle();
        expect(find.text(TabletLobbyText.privacyTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('연결하지 않은 화면에는 단추가 없다', (tester) async {
    await pumpBar(tester, locale: const Locale('ko'), privacy: false);
    expect(find.byKey(const ValueKey('lobby-menu-privacy')), findsNothing);
  });
}
