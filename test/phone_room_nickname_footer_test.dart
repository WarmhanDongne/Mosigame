import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/home/phone/screens/phone_room_nickname.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/preview/phone_room_nickname_footer_preview.dart';

void main() {
  final christmas = SpecialDayThemeData.fromMap({
    'id': 'christmas',
    'enabled': true,
    'colors': SeasonalThemeSchedule.palette['christmas'],
  });

  Future<void> pumpFooter(
    WidgetTester tester,
    SpecialDayThemeData specialDayTheme,
  ) async {
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: specialDayTheme,
        child: MaterialApp(
          theme: PlatformTheme.light(specialDayTheme: specialDayTheme),
          home: Scaffold(
            body: Column(
              children: [
                const Spacer(),
                PhoneRoomNicknameFooter(
                  bottomInset: 34,
                  opening: false,
                  errorMessage: null,
                  enabled: true,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  LinearGradient footerGradient(WidgetTester tester) {
    final footer = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('phone-room-nickname-footer')),
    );
    return (footer.decoration as BoxDecoration).gradient! as LinearGradient;
  }

  Finder joinDotPattern() => find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint &&
        widget.painter.runtimeType.toString() == '_JoinDotsPainter',
  );

  testWidgets('닉네임 화면 시즌 배경은 별도 점 격자를 덧씌우지 않는다', (tester) async {
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: christmas,
        child: MaterialApp(
          theme: PlatformTheme.light(specialDayTheme: christmas),
          home: const PhoneRoomNicknameBackground(child: SizedBox.expand()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(SeasonalScene), findsOneWidget);
    expect(joinDotPattern(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('크리스마스 입장 하단은 버튼 빨강과 분리된 시즌 남색을 쓴다', (tester) async {
    await pumpFooter(tester, christmas);

    final expectedBackground = SeasonalThemeArt.baseColors['christmas']!
        .withValues(alpha: SeasonalThemeArt.lobbyFooterScrimEndOpacity);
    final gradient = footerGradient(tester);
    final button = tester.widget<MosiButton>(
      find.widgetWithText(MosiButton, '입장하기'),
    );
    final theme = PlatformTheme.light(
      specialDayTheme: christmas,
    ).extension<MosiColorTheme>()!;

    expect(gradient.colors.last, expectedBackground);
    expect(button.background, theme.resolve(MosiColors.lime));
    expect(gradient.colors.last, isNot(button.background));
    expect(tester.takeException(), isNull);
  });

  testWidgets('일반 테마 입장 하단은 기존 보라 그라데이션을 유지한다', (tester) async {
    await pumpFooter(tester, SpecialDayThemeData.none);

    expect(footerGradient(tester).colors, [
      PlatformPaints.brandDeepAlpha00,
      PlatformPaints.brandDeepAlphaF2,
    ]);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 700), const Size(390, 844)]) {
    testWidgets('방 입장 하단 Preview가 ${size.width.toInt()}px 화면과 안전영역에 맞는다', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewPadding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewPadding);

      await tester.pumpWidget(const PhoneRoomNicknameFooterPreview());
      await tester.pump();

      final footer = find.byKey(const ValueKey('phone-room-nickname-footer'));
      expect(tester.getRect(footer).bottom, size.height);
      expect(
        footerGradient(tester).colors.last,
        SeasonalThemeArt.baseColors['christmas']!.withValues(
          alpha: SeasonalThemeArt.lobbyFooterScrimEndOpacity,
        ),
      );
      expect(joinDotPattern(), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
