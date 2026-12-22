import 'support/palette_preview_app.dart';
import 'package:flutter/material.dart';
import 'package:project00/platform/startup/startup_boot.dart';
import 'package:project00/platform/startup/startup_splash.dart';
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

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '앱 시작 · 휴대폰 블록 → 모시겜 로고',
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
                aspectRatio: 390 / 844,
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
