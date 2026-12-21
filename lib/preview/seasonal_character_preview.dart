import 'package:flutter/material.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/seasonal_theme_schedule.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

/// 서버 행사 일정(Firestore 문서와 같은 모양의 fixture)으로 고른 날짜에 따라
/// 로비 캐릭터가 크리스마스 그림으로 바뀌는지, 게임 화면은 기본 그림인지 확인합니다.
///
/// 실행: flutter run -t lib/preview/seasonal_character_preview.dart
void main() => runApp(const SeasonalCharacterPreview());

const _fixtureDocument = <String, dynamic>{
  'themes': {
    'christmas': {'enabled': true},
  },
};

class SeasonalCharacterPreview extends StatefulWidget {
  const SeasonalCharacterPreview({super.key});

  @override
  State<SeasonalCharacterPreview> createState() =>
      _SeasonalCharacterPreviewState();
}

class _SeasonalCharacterPreviewState extends State<SeasonalCharacterPreview> {
  static final _dates = <String, DateTime>{
    '12월 20일 (행사 전)': DateTime.utc(2026, 12, 20),
    '12월 25일 (행사 중)': DateTime.utc(2026, 12, 25),
    '12월 29일 (행사 종료)': DateTime.utc(2026, 12, 29),
    '6월 1일 (평소)': DateTime.utc(2026, 6, 1),
  };
  String _selected = '12월 25일 (행사 중)';

  @override
  Widget build(BuildContext context) {
    final theme = SeasonalThemeSchedule.activeTheme(
      _fixtureDocument,
      _dates[_selected]!,
    );
    return SpecialDayThemeScope(
      data: theme,
      child: MaterialApp(
        theme: PlatformTheme.light(specialDayTheme: theme),
        home: Scaffold(
          appBar: AppBar(title: const Text('시즌 캐릭터 Preview')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final label in _dates.keys)
                    ChoiceChip(
                      label: Text(label),
                      selected: label == _selected,
                      onSelected: (_) => setState(() => _selected = label),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text('활성 테마: ${theme.enabled ? theme.id : '없음'}'),
              const SizedBox(height: 16),
              const Text('로비'),
              const _CharacterRow(),
              const SizedBox(height: 16),
              const Text('게임 화면 (행사 설정을 상속하지 않음)'),
              const GameVisualScope(child: _CharacterRow()),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharacterRow extends StatelessWidget {
  const _CharacterRow();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final character in roomCharacters)
        MosiFace(characterId: character.id, size: 72),
    ],
  );
}
