import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project00/platform/profile/widgets/tablet_profile.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_art.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/preview/seasonal_profile_preview.dart';

void main() {
  final christmas = SpecialDayThemeData.fromMap({
    'id': 'christmas',
    'enabled': true,
    'colors': SeasonalThemeSchedule.palette['christmas'],
  });

  test('산타 모자는 얼굴 오른쪽으로 20% 이동해 방울이 바깥으로 넘어간다', () {
    expect(SeasonalThemeArt.santaHatLeftFactor, .20);
    expect(
      SeasonalThemeArt.santaHatLeftFactor +
          SeasonalThemeArt.santaHatWidthFactor -
          1,
      closeTo(.25, .001),
    );
  });

  for (final avatarSize in [34.0, 40.0, 58.0, 76.0, 80.0]) {
    testWidgets('산타 모자는 ${avatarSize.toInt()}px 아바타에서 같은 비율로 배치된다', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        SpecialDayThemeScope(
          data: christmas,
          child: MaterialApp(
            theme: PlatformTheme.light(specialDayTheme: christmas),
            home: Scaffold(
              body: Center(
                child: ProfileAvatar(
                  key: const ValueKey('profile-avatar'),
                  user: null,
                  name: '김진성',
                  size: avatarSize,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final avatar = tester.getRect(
        find.byKey(const ValueKey('profile-avatar')),
      );
      final hat = tester.getRect(
        find.byKey(const ValueKey('profile-santa-hat')),
      );
      expect(
        hat.left - avatar.left,
        closeTo(avatarSize * SeasonalThemeArt.santaHatLeftFactor, .01),
      );
      expect(
        hat.top - avatar.top,
        closeTo(avatarSize * SeasonalThemeArt.santaHatTopFactor, .01),
      );
      expect(
        hat.width,
        closeTo(avatarSize * SeasonalThemeArt.santaHatWidthFactor, .01),
      );
      expect(hat.right - avatar.right, closeTo(avatarSize * .25, .01));
      expect(tester.takeException(), isNull);
    });
  }

  for (final viewport in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1194, 834),
  ]) {
    testWidgets('시즌 프로필 Preview가 ${viewport.width}x${viewport.height}에 맞는다', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const SeasonalProfilePreview());
      await tester.pump();

      expect(
        find.byKey(const ValueKey('profile-modal-preview-barrier')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('profile-santa-hat')), findsNWidgets(6));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('profile-modal-preview-barrier')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('profile-santa-hat')), findsNWidgets(5));
      expect(tester.takeException(), isNull);
    });
  }
}
