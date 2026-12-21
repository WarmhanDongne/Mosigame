import 'package:flutter/material.dart';
import 'package:project00/generated/l10n/app_localizations.dart';
import 'package:project00/platform/announcements/models/platform_announcement.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_dialog.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SeasonalNoticePreview());

class SeasonalNoticePreview extends StatefulWidget {
  const SeasonalNoticePreview({super.key});

  @override
  State<SeasonalNoticePreview> createState() => _SeasonalNoticePreviewState();
}

class _SeasonalNoticePreviewState extends State<SeasonalNoticePreview> {
  String _id = 'christmas';
  bool _storeButton = true;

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
        locale: const Locale('ko'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: Builder(
          builder: (context) => Scaffold(
            backgroundColor: Colors.transparent,
            body: SeasonalScene(
              scene: 'lobby',
              phone: true,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButton<String>(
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
                          DropdownMenuItem(
                            value: 'new-year',
                            child: Text('새해'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _id = value!),
                      ),
                      SwitchListTile(
                        title: const Text('상점으로 버튼'),
                        value: _storeButton,
                        onChanged: (value) =>
                            setState(() => _storeButton = value),
                      ),
                      FilledButton(
                        onPressed: () => showPlatformAnnouncementDialog(
                          context: context,
                          announcement: PlatformAnnouncement(
                            kind: PlatformAnnouncementKind.notice,
                            active: true,
                            showStoreButton: _storeButton,
                            localized: const {
                              'ko': PlatformAnnouncementCopy(
                                title: '모시겜에 새로운 소식이 있어요',
                                body: '공지 본문은 운영 사이트에 저장된 내용을 그대로 보여 줍니다.',
                              ),
                            },
                          ),
                          onOpenStore: () {},
                        ),
                        child: const Text('공지 모달 열기'),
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
