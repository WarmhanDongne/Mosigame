import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_logo_menu.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/widgets/platform_popover.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(backgroundColor: const Color(0xFF5A3FF0), body: child),
);

void main() {
  testWidgets('로고를 누르면 큰 상점·게임 방법·언어 목록만 아래로 펼쳐진다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var storeOpened = 0;
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: TabletLobbyLogoMenu(
              foreground: Colors.white,
              onOpenStore: () => storeOpened++,
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('tablet-logo-menu-store')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu')));
    await tester.pumpAndSettle();

    final logo = tester.getRect(find.byKey(const ValueKey('tablet-logo-menu')));
    final keys = [
      'tablet-logo-menu-store',
      'tablet-logo-menu-guide',
      'tablet-logo-menu-language',
    ];
    var previousTop = logo.bottom;
    for (final key in keys) {
      final rect = tester.getRect(find.byKey(ValueKey(key)));
      // 항목은 로고 아래에 위에서부터 차례로 놓입니다.
      expect(rect.top, greaterThanOrEqualTo(previousTop));
      expect(rect.left, moreOrLessEquals(logo.left, epsilon: 1));
      previousTop = rect.bottom;
    }
    expect(
      find.byKey(const ValueKey('tablet-logo-menu-profile')),
      findsNothing,
    );
    final guideIcon = tester.getSize(
      find.descendant(
        of: find.byKey(const ValueKey('tablet-logo-menu-guide')),
        matching: find.byType(Icon),
      ),
    );
    expect(guideIcon.width, PlatformUiDimensions.tabletLogoMenuIconSize);
    final guideText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('tablet-logo-menu-guide')),
        matching: find.byType(Text),
      ),
    );
    expect(
      guideText.style?.fontSize,
      PlatformUiDimensions.tabletLogoMenuTextSize,
    );

    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu-store')));
    await tester.pumpAndSettle();
    expect(storeOpened, 1);
    expect(find.byKey(const ValueKey('tablet-logo-menu-store')), findsNothing);

    // 바깥을 누르면 닫힙니다.
    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(900, 700));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tablet-logo-menu-guide')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('위쪽 태블릿 언어 메뉴의 말풍선은 안전영역 안에서 아래로 열린다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = LocaleSettings()..ready = true;
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      LocaleSettingsScope(
        settings: settings,
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: PlatformTheme.light(),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: EdgeInsets.all(32),
                child: TabletLobbyLogoMenu(
                  foreground: Colors.white,
                  onOpenStore: _ignore,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu')));
    await tester.pumpAndSettle();
    final language = tester.getRect(
      find.byKey(const ValueKey('tablet-logo-menu-language')),
    );
    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu-language')));
    await tester.pumpAndSettle();

    final bubble = tester.getRect(find.byType(PlatformPopoverBubble));
    expect(bubble.left, greaterThan(language.right));
    expect(bubble.top, greaterThanOrEqualTo(16));
    expect(bubble.bottom, lessThanOrEqualTo(804));
    // 언어 말풍선을 열어도 로고 메뉴의 세 항목은 유지됩니다.
    expect(
      find.byKey(const ValueKey('tablet-logo-menu-store')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('tablet-logo-menu-guide')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('tablet-logo-menu-language')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('상점 비활성화 상태는 항목을 남기고 누르지 못하게 한다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var storeOpened = 0;
    await tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: TabletLobbyLogoMenu(
              foreground: Colors.white,
              onOpenStore: () => storeOpened++,
              storeEnabled: false,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tablet-logo-menu-store')));
    await tester.pumpAndSettle();

    expect(storeOpened, 0);
    expect(
      find.byKey(const ValueKey('tablet-logo-menu-store')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('넓은 화면은 방 패널을 오른쪽 끝에 위아래로 꽉 차게 붙인다', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        TabletLobbyLayout(
          content: const SizedBox.expand(),
          roomPanel: Builder(
            builder: (context) {
              final slot = TabletLobbyRoomSlot.maybeOf(context);
              return SizedBox.expand(
                key: const ValueKey('slot-probe'),
                child: Text(slot?.edge == true ? 'edge' : 'card'),
              );
            },
          ),
        ),
      ),
    );
    final panel = tester.getRect(find.byKey(const ValueKey('slot-probe')));
    expect(find.text('edge'), findsOneWidget);
    expect(panel.right, 1180);
    expect(panel.top, 0);
    expect(panel.bottom, 820);
  });
}

void _ignore() {}
