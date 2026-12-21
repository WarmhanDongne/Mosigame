import 'package:flutter/material.dart';
import 'package:project00/platform/home/phone/screens/phone_room_nickname.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const PhoneRoomNicknameFooterPreview());

class PhoneRoomNicknameFooterPreview extends StatefulWidget {
  const PhoneRoomNicknameFooterPreview({super.key});

  @override
  State<PhoneRoomNicknameFooterPreview> createState() =>
      _PhoneRoomNicknameFooterPreviewState();
}

class _PhoneRoomNicknameFooterPreviewState
    extends State<PhoneRoomNicknameFooterPreview> {
  String themeId = 'christmas';
  bool opening = false;
  bool showError = false;

  @override
  Widget build(BuildContext context) {
    final specialDayTheme = themeId == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': themeId,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[themeId],
          });
    return SpecialDayThemeScope(
      data: specialDayTheme,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PlatformTheme.light(specialDayTheme: specialDayTheme),
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: Builder(
            builder: (context) => PhoneRoomNicknameBackground(
              child: Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Card(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          DropdownButton<String>(
                            value: themeId,
                            items: const [
                              DropdownMenuItem(
                                value: 'none',
                                child: Text('기본'),
                              ),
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
                            onChanged: (value) =>
                                setState(() => themeId = value!),
                          ),
                          FilterChip(
                            label: const Text('입장 중'),
                            selected: opening,
                            onSelected: (value) =>
                                setState(() => opening = value),
                          ),
                          FilterChip(
                            label: const Text('오류'),
                            selected: showError,
                            onSelected: (value) =>
                                setState(() => showError = value),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  PhoneRoomNicknameFooter(
                    bottomInset: MediaQuery.paddingOf(context).bottom,
                    opening: opening,
                    errorMessage: showError ? '이미 선택된 캐릭터입니다.' : null,
                    enabled: true,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
