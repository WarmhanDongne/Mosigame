import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/profile/widgets/profile_character_sheet.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 프로필 이미지 선택 시트 Preview입니다. 실제 시트 위젯을 그대로 렌더링해
/// 선택·취소 동작과 8종 중복 선택 정책을 독립적으로 확인합니다.
void main() => runApp(const _ProfileCharacterSheetPreviewApp());

class _ProfileCharacterSheetPreviewApp extends StatefulWidget {
  const _ProfileCharacterSheetPreviewApp();

  @override
  State<_ProfileCharacterSheetPreviewApp> createState() =>
      _ProfileCharacterSheetPreviewAppState();
}

class _ProfileCharacterSheetPreviewAppState
    extends State<_ProfileCharacterSheetPreviewApp> {
  bool _christmas = true;

  @override
  Widget build(BuildContext context) {
    final theme = _christmas
        ? const SpecialDayThemeData(id: 'christmas', enabled: true)
        : SpecialDayThemeData.none;
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          backgroundColor: MosiColors.violet,
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile.adaptive(
                    title: const Text('크리스마스 시즌 스킨'),
                    value: _christmas,
                    onChanged: (value) => setState(() => _christmas = value),
                  ),
                  Builder(
                    builder: (context) => FilledButton(
                      onPressed: () =>
                          showProfileCharacterSheet(context, currentId: 'cat'),
                      child: const Text('프로필 이미지 고르기'),
                    ),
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
