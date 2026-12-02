import 'package:flutter/material.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/preview/support/preview_chrome.dart';

class TutorialPreviewShell extends StatefulWidget {
  const TutorialPreviewShell({
    super.key,
    required this.title,
    required this.tutorial,
    this.initialTablet = true,
  });

  final String title;
  final GameTutorial tutorial;
  final bool initialTablet;

  @override
  State<TutorialPreviewShell> createState() => _TutorialPreviewShellState();
}

class _TutorialPreviewShellState extends State<TutorialPreviewShell> {
  static const _players = [
    TutorialPlayer(
      uid: 'preview-1',
      nickname: '택배',
      characterId: 'kindbear',
      seatIndex: 0,
    ),
    TutorialPlayer(
      uid: 'preview-2',
      nickname: '냄비',
      characterId: 'bee',
      seatIndex: 1,
    ),
    TutorialPlayer(
      uid: 'preview-3',
      nickname: '후드',
      characterId: 'hedgehog',
      seatIndex: 2,
    ),
    TutorialPlayer(
      uid: 'preview-4',
      nickname: '수박',
      characterId: 'whale',
      seatIndex: 3,
    ),
  ];

  late bool _tablet = widget.initialTablet;
  int _step = 0;
  int _restart = 0;

  int get _sceneCount => widget.tutorial.endStep;

  void _move(int delta) {
    setState(() {
      _step = (_step + delta).clamp(0, _sceneCount - 1);
      _restart++;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: widget.title,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('태블릿')),
                  ButtonSegment(value: false, label: Text('휴대폰')),
                ],
                selected: {_tablet},
                onSelectionChanged: (value) => setState(() {
                  _tablet = value.single;
                  _restart++;
                }),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: _step == 0 ? null : () => _move(-1),
                icon: const Icon(Icons.chevron_left),
                tooltip: '이전 장면',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('${_step + 1} / $_sceneCount'),
              ),
              IconButton.filledTonal(
                onPressed: _step + 1 >= _sceneCount ? null : () => _move(1),
                icon: const Icon(Icons.chevron_right),
                tooltip: '다음 장면',
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => setState(() => _restart++),
                icon: const Icon(Icons.replay),
                tooltip: '현재 장면 다시 재생',
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: KeyedSubtree(
                      key: ValueKey('$_tablet-$_step-$_restart'),
                      child: _tablet
                          ? _tabletScene(context)
                          : _phoneScene(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tabletScene(BuildContext context) {
    final size = widget.tutorial.tabletDesignSize;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.tutorial.buildTabletBackground(context),
          widget.tutorial.buildTablet(
            context,
            TutorialTabletView(
              size: size,
              players: _players,
              step: _step,
              phase: 0,
              round: 1,
              entries: const {},
              ended: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _phoneScene(BuildContext context) {
    final size = widget.tutorial.phoneDesignSize;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.tutorial.buildPhoneBackground(context),
          widget.tutorial.buildPhone(
            context,
            TutorialPhoneView(
              me: _players.first,
              players: _players,
              step: _step,
              phase: 0,
              round: 1,
              done: false,
              value: '',
              memo: '',
              doneCount: 0,
              ended: false,
              complete: (_, {memo}) {},
              toggleSkip: () {},
            ),
          ),
        ],
      ),
    );
  }
}
