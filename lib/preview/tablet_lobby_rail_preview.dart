import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_rail.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const TabletLobbyRailPreview());

/// 실제 [TabletLobbyRail]로 배경 계열 색과 하단 안전영역 채움을 확인합니다.
class TabletLobbyRailPreview extends StatefulWidget {
  const TabletLobbyRailPreview({super.key});

  @override
  State<TabletLobbyRailPreview> createState() => _TabletLobbyRailPreviewState();
}

class _TabletLobbyRailPreviewState extends State<TabletLobbyRailPreview> {
  // 새해 시즌 UI를 바로 확인할 수 있도록 Preview의 기본 선택을 새해로 둡니다.
  // 드롭다운에서 크리스마스·할로윈·기본으로 다시 전환할 수 있습니다.
  String _themeId = 'new-year';
  bool _safeBottom = true;

  @override
  Widget build(BuildContext context) {
    final season = _themeId == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': _themeId,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[_themeId],
          });
    return SpecialDayThemeScope(
      data: season,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: PlatformTheme.light(specialDayTheme: season),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(padding: EdgeInsets.only(bottom: _safeBottom ? 34 : 0)),
            child: Scaffold(
              body: SeasonalScene(
                scene: 'lobby',
                child: SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: TabletLobbyLayout.railExtent(
                                compact: false,
                              ),
                              child: TabletLobbyRail(onOpenStore: () {}),
                            ),
                            const Expanded(child: SizedBox.shrink()),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 16,
                        top: 16,
                        child: Material(
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                DropdownButton<String>(
                                  value: _themeId,
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'christmas',
                                      child: Text('크리스마스'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'halloween',
                                      child: Text('할로윈'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'new-year',
                                      child: Text('새해'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'none',
                                      child: Text('기본'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _themeId = value);
                                    }
                                  },
                                ),
                                FilterChip(
                                  selected: _safeBottom,
                                  label: const Text('하단 안전영역'),
                                  onSelected: (value) =>
                                      setState(() => _safeBottom = value),
                                ),
                              ],
                            ),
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
      ),
    );
  }
}
