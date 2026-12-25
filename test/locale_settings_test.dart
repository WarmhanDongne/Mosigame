// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/firebase_test_bootstrap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  setUpAll(() async {
    await initializeFirebaseAppsForTest();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final (family, files) in const [
      ('IBMPlexSansKR', ['IBMPlexSansKR-Regular', 'IBMPlexSansKR-Bold']),
      ('SpaceGrotesk', ['SpaceGrotesk-Bold']),
    ]) {
      final loader = FontLoader('packages/game_kit/$family');
      for (final file in files) {
        loader.addFont(
          rootBundle.load('packages/game_kit/assets/fonts/$file.ttf'),
        );
      }
      await loader.load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'four languages retain script and region independently across launches',
    () async {
      for (final language in AppLanguage.values) {
        final settings = LocaleSettings();
        await settings.load();
        expect(await settings.save(language, 'HK'), isTrue);
        final restored = LocaleSettings();
        await restored.load();
        expect(restored.language, language);
        expect(restored.region, 'HK');
        settings.dispose();
        restored.dispose();
      }
    },
  );

  test(
    'corrupt and unknown local preferences fall back without blocking auth',
    () async {
      for (final raw in [
        '{broken',
        '{"language":"unknown","region":"xx"}',
        '42',
      ]) {
        SharedPreferences.setMockInitialValues({
          LocaleSettings.storageKey: raw,
        });
        final settings = LocaleSettings();
        await settings.load();
        expect(settings.ready, isTrue);
        expect(settings.language, AppLanguage.korean);
        expect(settings.region, 'KR');
        expect(await settings.save(AppLanguage.english, 'xx'), isFalse);
        settings.dispose();
      }
    },
  );

  test('Chinese font fallbacks are native families with distinct scripts', () {
    for (final language in AppLanguage.values.skip(2)) {
      final style = MosiFonts.sans(locale: language.locale);
      expect(style.locale, language.locale);
      expect(
        style.fontFamily,
        contains(language == AppLanguage.traditionalChinese ? 'TC' : 'SC'),
      );
      expect(style.fontFamilyFallback, contains('sans-serif'));
      expect(
        style.fontFamilyFallback!.any(
          (font) => font.startsWith('packages/game_kit/PingFang'),
        ),
        isFalse,
      );
    }
    expect(MosiFonts.sans().fontFamily, 'packages/game_kit/IBMPlexSansKR');
  });
}

class _FirebaseCore extends FirebaseTestCore {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    apps.single.options.storageBucket = 'test.appspot.com';
    return apps;
  }
}
