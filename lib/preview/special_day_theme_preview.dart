import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

void main() => runApp(const SpecialDayThemePreview());

class SpecialDayThemePreview extends StatefulWidget {
  const SpecialDayThemePreview({super.key});

  @override
  State<SpecialDayThemePreview> createState() => _SpecialDayThemePreviewState();
}

class _SpecialDayThemePreviewState extends State<SpecialDayThemePreview> {
  var _mode = _PreviewMode.normal;

  SpecialDayThemeData get _theme => switch (_mode) {
    _PreviewMode.normal => SpecialDayThemeData.none,
    _PreviewMode.palette => SpecialDayThemeData.fromMap({
      'id': 'preview-seollal',
      'enabled': true,
      'renderer': 'palette',
      'colors': {
        'primary': '#C62828',
        'primarySoft': '#FCE4EC',
        'canvas': '#FFF8E1',
        'surface': '#FFFFFF',
        'text': '#3E2723',
      },
    }),
    _PreviewMode.renderer => SpecialDayThemeData.fromMap({
      'id': 'preview-decoration',
      'enabled': true,
      'renderer': 'assetOverlay',
      'colors': {'primary': '#176B45', 'canvas': '#F3FAF4'},
    }),
  };

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PlatformTheme.light(specialDayTheme: theme),
      home: SpecialDayThemeScope(
        data: theme,
        child: SpecialDayThemeOverlay(
          child: Scaffold(
            appBar: AppBar(
              title: const Text('특별일 테마 Preview'),
              actions: [
                IconButton(
                  onPressed: () => setState(() => _mode = _PreviewMode.normal),
                  icon: const Icon(Icons.refresh),
                  tooltip: '기본 테마',
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '기존 화면은 유지하고 키 컬러만 바꾸거나,\n'
                          '나중에 별도 렌더러를 연결할 수 있습니다.',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 20),
                        _ThemeCard(theme: theme),
                        const Spacer(),
                        FilledButton(
                          onPressed: () =>
                              setState(() => _mode = _PreviewMode.palette),
                          child: const Text('Firestore 키 컬러 설정 보기'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _mode = _PreviewMode.renderer),
                          child: const Text('별도 장식 렌더러 확장 지점 보기'),
                        ),
                      ],
                    ),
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

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme});

  final SpecialDayThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<PlatformColors>()!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('현재 렌더러: ${theme.rendererId}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _Swatch(label: 'primary', color: colors.primary),
                _Swatch(label: 'canvas', color: colors.canvas),
                _Swatch(label: 'surface', color: colors.surface),
                _Swatch(label: 'text', color: colors.text),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              theme.hasPaletteOverrides
                  ? 'Firestore 색상 오버라이드가 적용됨'
                  : '기본 테마(설정 없음)',
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: CircleAvatar(backgroundColor: color),
    label: Text(label),
  );
}

enum _PreviewMode { normal, palette, renderer }
