import 'support/palette_preview_app.dart';

import 'package:flutter/material.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/startup/startup_splash.dart';
import 'package:project00/platform/theme/special_day_theme.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildAppStartAnimationPreview());

Widget buildAppStartAnimationPreview() => PalettePreviewApp(
  title: '앱 시작 애니메이션 Preview',
  builder: (_) => const _AppStartAnimationPreview(),
);

class _AppStartAnimationPreview extends StatefulWidget {
  const _AppStartAnimationPreview();

  @override
  State<_AppStartAnimationPreview> createState() =>
      _AppStartAnimationPreviewState();
}

class _AppStartAnimationPreviewState extends State<_AppStartAnimationPreview> {
  int _revision = 0;
  bool _failure = false;
  bool _exiting = false;
  bool _roomPreparing = false;
  bool _short = false;
  bool _tablet = false;
  SpecialDayThemeData _season = SpecialDayThemeData.none;

  static const _seasons = <String, String>{
    '': '기본',
    'christmas': '크리스마스',
    'new-year': '새해',
  };

  void _replay(VoidCallback change) => setState(() {
    change();
    _exiting = false;
    _revision++;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '앱 시작 · 태블릿과 휴대폰 → 모시겜 로고',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: const Text('실패 화면'),
                selected: _failure,
                onSelected: (value) => setState(() {
                  _failure = value;
                  _exiting = false;
                  _revision++;
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('앱으로 나가기'),
                selected: _exiting,
                onSelected: (value) => setState(() => _exiting = value),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('태블릿 방 준비 중'),
                selected: _roomPreparing,
                onSelected: (value) => setState(() {
                  _roomPreparing = value;
                  _failure = false;
                  _exiting = false;
                  _revision++;
                }),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('두 번째 실행(짧게)'),
                selected: _short,
                onSelected: (value) => _replay(() => _short = value),
              ),
              FilterChip(
                label: const Text('태블릿 화면'),
                selected: _tablet,
                onSelected: (value) => _replay(() => _tablet = value),
              ),
              for (final season in _seasons.entries)
                ChoiceChip(
                  label: Text(season.value),
                  selected: _season.enabled
                      ? _season.id == season.key
                      : season.key.isEmpty,
                  onSelected: (_) => _replay(
                    () => _season = season.key.isEmpty
                        ? SpecialDayThemeData.none
                        : SpecialDayThemeData.fromMap({
                            'enabled': true,
                            'id': season.key,
                          }),
                  ),
                ),
              IconButton.filledTonal(
                key: const ValueKey('preview-replay-app-start'),
                onPressed: () => setState(() {
                  _failure = false;
                  _exiting = false;
                  _revision++;
                }),
                icon: const Icon(Icons.replay_rounded),
                tooltip: '애니메이션 처음부터 보기',
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: AspectRatio(
                aspectRatio: _tablet ? 1194 / 834 : 390 / 844,
                child: KeyedSubtree(
                  key: ValueKey(_revision),
                  child: StartupSplash(
                    failure: _failure ? StartupFailure.network : null,
                    onRetry: () => setState(() {
                      _failure = false;
                      _exiting = false;
                      _revision++;
                    }),
                    exiting: _exiting,
                    showPendingRetry: !_roomPreparing,
                    theme: _season,
                    loadSeen: _short ? () async => true : null,
                    onExitDone: () => setState(() => _exiting = false),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
