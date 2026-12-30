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
  test('행사 중에도 고른 캐릭터의 그림과 이름이 바뀌지 않는다', () {
    // 예전 크리스마스 그림은 다른 캐릭터라서, 새 캐릭터용 행사 그림이 생길
    // 때까지 모든 스킨에서 기본 그림을 씁니다.
    for (final character in roomCharacters) {
      expect(character.assetPathFor(null), character.assetPath);
      expect(character.assetPathFor('christmas'), character.assetPath);
      expect(
        character.localizedLabelFor('christmas'),
        character.localizedLabel,
      );
      expect(character.floatAssetPath, isNotNull);
    }
    expect(
      [for (final character in roomCharacters) character.label],
      ['포니', '사르르', '팔랑', '또르', '꼭이', '모야', '빙그르', '땡땡'],
    );
  });

  test('예전 그림 이름으로 저장된 값도 같은 저장 ID의 새 캐릭터로 읽는다', () {
    expect(roomCharacterById('popcorn').id, 'cat');
    expect(roomCharacterById('goggles').id, 'owl');
    expect(roomCharacterById('pawn').id, 'cat');
    expect(roomCharacterById('burger').id, 'frog');
    expect(roomCharacterById('burger').floatAssetPath, isNull);
  });

  test('스킨이 없는 예전 캐릭터는 스킨이 켜져도 기본 그림을 쓴다', () {
    final legacy = roomCharacterById('frog');
    expect(legacy.assetPathFor('christmas'), legacy.assetPath);
  });

  testWidgets('행사 일정이 켜져도 로비 캐릭터는 그대로다', (tester) async {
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

  testWidgets('크리스마스 프로필 이미지 선택 시트는 키컬러만 바뀐다', (tester) async {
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
    expect(assets, everyElement(isNot(contains('/christmas/'))));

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
