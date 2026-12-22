import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/home/howtoplay/screens/how_to_play_screen.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SeasonalHowToPlayPreview());

class SeasonalHowToPlayPreview extends StatefulWidget {
  const SeasonalHowToPlayPreview({super.key});

  @override
  State<SeasonalHowToPlayPreview> createState() =>
      _SeasonalHowToPlayPreviewState();
}

class _SeasonalHowToPlayPreviewState extends State<SeasonalHowToPlayPreview> {
  String _id = 'christmas';

  @override
  Widget build(BuildContext context) {
    final theme = _id == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': _id,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[_id],
          });
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PlatformTheme.light(specialDayTheme: theme),
        locale: const Locale('ko'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Stack(
          children: [
            const HowToPlayScreen(),
            Positioned(
              left: 12,
              bottom: 12,
              child: SafeArea(
                child: Material(
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: DropdownButton<String>(
                      value: _id,
                      items: const [
                        DropdownMenuItem(value: 'none', child: Text('기본')),
                        DropdownMenuItem(
                          value: 'christmas',
                          child: Text('크리스마스'),
                        ),
                        DropdownMenuItem(
                          value: 'halloween',
                          child: Text('할로윈'),
                        ),
                        DropdownMenuItem(value: 'new-year', child: Text('새해')),
                      ],
                      onChanged: (value) => setState(() => _id = value!),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
