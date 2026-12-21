import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/profile/widgets/profile_character_sheet.dart';

const _document = <String, dynamic>{
  'themes': {
    'christmas': {'enabled': true},
  },
};

String? _shownAsset(WidgetTester tester) {
  final image = tester.widget<Image>(find.byType(Image));
  return (image.image as AssetImage).assetName;
}

void main() {
  test('기본 그림은 그대로이고 크리스마스 스킨은 같은 ID의 다른 그림이다', () {
    for (final character in roomCharacters) {
      expect(character.assetPathFor(null), character.assetPath);
      expect(character.assetPathFor('halloween'), character.assetPath);
      final skinned = character.assetPathFor('christmas');
      expect(skinned, isNot(character.assetPath));
      expect(skinned, contains('/character/christmas/'));
    }
    // 저장 ID는 스킨과 무관하게 같은 캐릭터를 가리킵니다.
    expect(roomCharacterById('cat').id, 'cat');
    expect(
      [
        for (final character in roomCharacters)
          character.localizedLabelFor('christmas'),
      ],
      ['후드', '로봇', '쿠키', '크리스마스 상자', '북극곰', '팽궨', '눈사람', '흑곰'],
    );
    expect(roomCharacterById('bear').localizedLabelFor(null), '양동이');
  });

  test('스킨이 없는 예전 캐릭터는 스킨이 켜져도 기본 그림을 쓴다', () {
    final legacy = roomCharacterById('frog');
    expect(legacy.assetPathFor('christmas'), legacy.assetPath);
  });

  testWidgets('서버 행사 일정이 활성인 날짜에만 로비 캐릭터가 바뀐다', (tester) async {
    Future<String?> pumpAt(DateTime now) async {
      final theme = SeasonalThemeSchedule.activeTheme(_document, now);
      await tester.pumpWidget(
        SpecialDayThemeScope(
          data: theme,
          child: const MaterialApp(home: MosiFace(characterId: 'cat')),
        ),
      );
      return _shownAsset(tester);
    }

    final base = roomCharacterById('cat').assetPath;
    expect(await pumpAt(DateTime.utc(2026, 6, 1)), base);
    expect(
      await pumpAt(DateTime.utc(2026, 12, 25)),
      roomCharacterById('cat').assetPathFor('christmas'),
    );
    expect(await pumpAt(DateTime.utc(2027, 1, 20)), base);
  });

  testWidgets('게임 화면 경계에서는 기본 그림으로 돌아간다', (tester) async {
    final christmas = SeasonalThemeSchedule.activeTheme(
      _document,
      DateTime.utc(2026, 12, 25),
    );
    expect(christmas, isNot(SpecialDayThemeData.none));
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: christmas,
        child: const MaterialApp(
          home: GameVisualScope(child: MosiFace(characterId: 'cat')),
        ),
      ),
    );
    expect(_shownAsset(tester), roomCharacterById('cat').assetPath);
  });

  testWidgets('크리스마스 프로필 이미지 선택 시트도 시즌 그림을 사용한다', (tester) async {
    await tester.pumpWidget(
      SpecialDayThemeScope(
        data: const SpecialDayThemeData(id: 'christmas', enabled: true),
        child: MaterialApp(
          theme: ThemeData(
            extensions: [
              MosiColorTheme.base.copyWith(
                enabled: true,
                primary: MosiColors.red,
              ),
            ],
          ),
          home: const Scaffold(body: ProfileCharacterSheet(currentId: 'cat')),
        ),
      ),
    );
    await tester.pump();

    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName)
        .toList();
    // The bottom sheet intentionally scrolls on short devices, so only the
    // currently laid-out cells are visible to the widget test.
    expect(assets, isNotEmpty);
    expect(assets, everyElement(contains('/character/christmas/')));

    final saveButton = tester.widget<Container>(
      find
          .ancestor(of: find.text('저장'), matching: find.byType(Container))
          .first,
    );
    expect((saveButton.decoration! as BoxDecoration).color, MosiColors.red);

    final circularColors = tester
        .widgetList<Container>(find.byType(Container))
        .map((container) => container.decoration)
        .whereType<BoxDecoration>()
        .where((decoration) => decoration.shape == BoxShape.circle)
        .map((decoration) => decoration.color)
        .whereType<Color>()
        .toList();
    expect(circularColors, contains(Colors.transparent));
    expect(circularColors, isNot(contains(MosiColors.red)));
  });

  testWidgets('프로필 이미지 선택 시트 고정 문구가 앱 언어를 따른다', (tester) async {
    final original = GameLocale.current;
    addTearDown(() => GameLocale.current = original);

    GameLocale.current = const Locale('en');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProfileCharacterSheet(currentId: 'cat')),
      ),
    );
    await tester.pump();
    expect(find.text('Profile image'), findsOneWidget);
    expect(
      find.text('Your chosen image appears on your profile and in games'),
      findsOneWidget,
    );
    expect(find.text('Selected profile image'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    const traditional = Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hant',
    );
    GameLocale.current = traditional;
    await tester.pumpWidget(
      MaterialApp(
        locale: traditional,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ProfileCharacterSheet(currentId: 'cat')),
      ),
    );
    await tester.pump();
    expect(find.text('個人頭像'), findsOneWidget);
    expect(find.text('已選擇的頭像'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);
    expect(find.text('儲存'), findsOneWidget);
  });
}
