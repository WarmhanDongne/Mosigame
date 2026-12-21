import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/profile/widgets/tablet_profile.dart';
import 'package:project00/platform/profile/widgets/phone_profile_menu.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SeasonalProfilePreview());

class SeasonalProfilePreview extends StatefulWidget {
  const SeasonalProfilePreview({super.key});
  @override
  State<SeasonalProfilePreview> createState() => _SeasonalProfilePreviewState();
}

class _SeasonalProfilePreviewState extends State<SeasonalProfilePreview> {
  String id = 'christmas';
  bool menuOpen = true;

  @override
  Widget build(BuildContext context) {
    final theme = id == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': id,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[id],
          });
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: Scaffold(
          appBar: AppBar(title: const Text('시즌 프로필 Preview')),
          body: Column(
            children: [
              DropdownButton<String>(
                value: id,
                items: const [
                  DropdownMenuItem(value: 'none', child: Text('기본')),
                  DropdownMenuItem(value: 'christmas', child: Text('크리스마스')),
                  DropdownMenuItem(value: 'halloween', child: Text('할로윈')),
                  DropdownMenuItem(value: 'new-year', child: Text('새해')),
                ],
                onChanged: (value) => setState(() => id = value!),
              ),
              SwitchListTile(
                title: const Text('프로필 모달 열기'),
                value: menuOpen,
                onChanged: (value) => setState(() => menuOpen = value),
              ),
              Expanded(
                child: SeasonalScene(
                  scene: 'profile',
                  phone: true,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 48,
                        left: 24,
                        child: Wrap(
                          spacing: 24,
                          runSpacing: 24,
                          crossAxisAlignment: WrapCrossAlignment.end,
                          children: const [
                            _AvatarSample(label: '태블릿 버튼', size: 34),
                            _AvatarSample(label: '휴대폰 버튼', size: 40),
                            _AvatarSample(label: '프로필 메뉴', size: 58),
                            _AvatarSample(label: '완료 상태', size: 76),
                            _AvatarSample(label: '큰 Preview', size: 80),
                          ],
                        ),
                      ),
                      if (menuOpen) ...[
                        Positioned.fill(
                          key: const ValueKey('profile-modal-preview-barrier'),
                          child: ColoredBox(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              PlatformPaints.navyAlpha8C,
                            ),
                          ),
                        ),
                        PhoneProfileMenu(
                          readUser: () => null,
                          signOut: () async {},
                          analyticsSettings: const ListTile(
                            title: Text('통계 설정 — Preview'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarSample extends StatelessWidget {
  const _AvatarSample({required this.label, required this.size});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfileAvatar(user: null, name: '김진성', size: size),
        const SizedBox(height: 8),
        Text(label),
      ],
    );
  }
}
