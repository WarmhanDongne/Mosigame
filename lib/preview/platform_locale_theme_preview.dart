import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/localization/locale_settings_button.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() => runApp(buildPlatformLocaleThemePreview());

Widget buildPlatformLocaleThemePreview() => const _LocalePreview();

class _LocalePreview extends StatefulWidget {
  const _LocalePreview();

  @override
  State<_LocalePreview> createState() => _LocalePreviewState();
}

class _LocalePreviewState extends State<_LocalePreview> {
  final settings = _MemorySettings()..ready = true;

  @override
  void dispose() {
    settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LocaleSettingsScope(
    settings: settings,
    child: ListenableBuilder(
      listenable: settings,
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: settings.language.locale,
        supportedLocales: AppLanguage.values.map((value) => value.locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: PlatformTheme.light(locale: settings.language.locale),
        home: Scaffold(
          appBar: AppBar(title: const Text('언어 모달 Preview')),
          body: const Center(
            child: LocaleSettingsButton(darkBackground: false),
          ),
        ),
      ),
    ),
  );
}

/// Preview selection updates the real modal without changing app preferences.
class _MemorySettings extends LocaleSettings {
  @override
  Future<bool> save(AppLanguage nextLanguage, String nextRegion) async {
    language = nextLanguage;
    region = nextRegion;
    notifyListeners();
    return true;
  }
}
