import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SeasonalScenePreview());

/// 앱 셸과 같은 시즌 Scope와 배경 위젯을 Firebase 없이 확인합니다.
class SeasonalScenePreview extends StatefulWidget {
  const SeasonalScenePreview({super.key});

  @override
  State<SeasonalScenePreview> createState() => _SeasonalScenePreviewState();
}

class _SeasonalScenePreviewState extends State<SeasonalScenePreview> {
  String _themeId = 'christmas';
  String _scene = 'lobby';
  bool _phone = true;

  @override
  Widget build(BuildContext context) {
    final theme = _themeId == 'none'
        ? SpecialDayThemeData.none
        : SpecialDayThemeData.fromMap({
            'id': _themeId,
            'enabled': true,
            'colors': SeasonalThemeSchedule.palette[_themeId],
          });
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: Scaffold(
          appBar: AppBar(title: const Text('시즌 배경 Preview')),
          body: Column(
            children: [
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: _themeId,
                    items: const [
                      DropdownMenuItem(value: 'none', child: Text('기본')),
                      DropdownMenuItem(
                        value: 'christmas',
                        child: Text('크리스마스'),
                      ),
                      DropdownMenuItem(value: 'halloween', child: Text('할로윈')),
                      DropdownMenuItem(value: 'new-year', child: Text('새해')),
                    ],
                    onChanged: (value) => setState(() => _themeId = value!),
                  ),
                  DropdownButton<String>(
                    value: _scene,
                    items: const [
                      DropdownMenuItem(value: 'auth', child: Text('로그인')),
                      DropdownMenuItem(value: 'lobby', child: Text('로비')),
                      DropdownMenuItem(value: 'waiting', child: Text('대기실')),
                      DropdownMenuItem(value: 'detail', child: Text('상세')),
                      DropdownMenuItem(value: 'store', child: Text('상점')),
                    ],
                    onChanged: (value) => setState(() => _scene = value!),
                  ),
                  FilterChip(
                    label: Text(_phone ? '휴대폰' : '태블릿'),
                    selected: _phone,
                    onSelected: (value) => setState(() => _phone = value),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _phone ? 390 / 844 : 1280 / 800,
                    child: SeasonalScene(
                      scene: _scene,
                      phone: _phone,
                      child: const SizedBox.expand(),
                    ),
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
