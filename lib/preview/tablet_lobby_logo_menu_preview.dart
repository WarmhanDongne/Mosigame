import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_logo_menu.dart';
import 'package:project00/platform/localization/locale_settings.dart';
import 'package:project00/platform/theme/platform_theme.dart';

void main() => runApp(const TabletLobbyLogoMenuPreview());

/// 실제 태블릿 로고 메뉴와 언어 말풍선을 외부 서비스 없이 확인합니다.
class TabletLobbyLogoMenuPreview extends StatefulWidget {
  const TabletLobbyLogoMenuPreview({super.key});

  @override
  State<TabletLobbyLogoMenuPreview> createState() =>
      _TabletLobbyLogoMenuPreviewState();
}

class _TabletLobbyLogoMenuPreviewState
    extends State<TabletLobbyLogoMenuPreview> {
  final _settings = _PreviewLocaleSettings()..ready = true;
  String _message = '로고를 눌러 메뉴를 펼쳐 보세요. 상점은 현재 준비 중입니다.';

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LocaleSettingsScope(
    settings: _settings,
    child: ListenableBuilder(
      listenable: _settings,
      builder: (_, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: _settings.language.locale,
        supportedLocales: AppLanguage.values.map((value) => value.locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: PlatformTheme.light(locale: _settings.language.locale),
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: context.platformColors.canvas,
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    left: 32,
                    top: 32,
                    child: TabletLobbyLogoMenu(
                      foreground: context.platformColors.onNavigationSurface,
                      onOpenStore: () =>
                          setState(() => _message = '게임 상점 항목을 눌렀습니다.'),
                      storeEnabled: false,
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _message,
                        style: TextStyle(color: context.platformColors.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PreviewLocaleSettings extends LocaleSettings {
  @override
  Future<bool> save(AppLanguage nextLanguage, String nextRegion) async {
    language = nextLanguage;
    region = nextRegion;
    notifyListeners();
    return true;
  }
}
