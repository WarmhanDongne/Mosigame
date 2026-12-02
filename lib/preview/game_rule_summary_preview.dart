import 'package:flutter/material.dart';
import 'package:game_final_call/shared/widgets/rule_summary.dart';
import 'package:game_kit/rulebook/game_rule_summary.dart';
import 'package:game_liars_poker/shared/widgets/rule_summary.dart';
// Preview에서 실제 러시안 룰렛 룰북 구현을 그대로 사용합니다.
// ignore: implementation_imports
import 'package:game_russian_roulette/src/rule_summary.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildGameRuleSummaryPreview());

Widget buildGameRuleSummaryPreview() => const MosigamePreviewApp(
  title: '게임 내부 룰북 Preview',
  home: _GameRuleSummaryPreview(),
);

enum _PreviewDevice { tablet, phonePortrait, phoneLandscape }

enum _PreviewGame { finalCall, liarsPoker, russianRoulette }

class _GameRuleSummaryPreview extends StatefulWidget {
  const _GameRuleSummaryPreview();

  @override
  State<_GameRuleSummaryPreview> createState() =>
      _GameRuleSummaryPreviewState();
}

class _GameRuleSummaryPreviewState extends State<_GameRuleSummaryPreview> {
  _PreviewGame _game = _PreviewGame.finalCall;
  _PreviewDevice _device = _PreviewDevice.phonePortrait;
  int _revision = 0;

  Size get _deviceSize => switch (_device) {
    _PreviewDevice.tablet => const Size(1194, 834),
    _PreviewDevice.phonePortrait => const Size(390, 844),
    _PreviewDevice.phoneLandscape => const Size(844, 390),
  };

  bool get _tablet => _device == _PreviewDevice.tablet;

  GameRulePalette get _palette => switch (_game) {
    _PreviewGame.finalCall => finalCallRulePalette,
    _PreviewGame.liarsPoker => liarsPokerRulePalette,
    _PreviewGame.russianRoulette => russianRouletteRulePalette,
  };

  GameRuleContentBuilder get _content => switch (_game) {
    _PreviewGame.finalCall => finalCallRuleContent,
    _PreviewGame.liarsPoker => liarsPokerRuleContent,
    _PreviewGame.russianRoulette => russianRouletteRuleContent,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: '게임 내부 룰북 전체 화면',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<_PreviewGame>(
                segments: const [
                  ButtonSegment(
                    value: _PreviewGame.finalCall,
                    label: Text('파이널콜'),
                  ),
                  ButtonSegment(
                    value: _PreviewGame.liarsPoker,
                    label: Text('라이어스'),
                  ),
                  ButtonSegment(
                    value: _PreviewGame.russianRoulette,
                    label: Text('러시안 룰렛'),
                  ),
                ],
                selected: {_game},
                onSelectionChanged: (value) => setState(() {
                  _game = value.single;
                  _revision++;
                }),
              ),
              const SizedBox(width: 12),
              SegmentedButton<_PreviewDevice>(
                segments: const [
                  ButtonSegment(
                    value: _PreviewDevice.tablet,
                    label: Text('태블릿'),
                  ),
                  ButtonSegment(
                    value: _PreviewDevice.phonePortrait,
                    label: Text('휴대폰 세로'),
                  ),
                  ButtonSegment(
                    value: _PreviewDevice.phoneLandscape,
                    label: Text('휴대폰 가로'),
                  ),
                ],
                selected: {_device},
                onSelectionChanged: (value) => setState(() {
                  _device = value.single;
                  _revision++;
                }),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: () => setState(() => _revision++),
                icon: const Icon(Icons.replay_rounded),
                tooltip: '룰북 다시 열기',
              ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox.fromSize(
                    size: _deviceSize,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: _deviceSize,
                        padding: EdgeInsets.zero,
                        viewPadding: EdgeInsets.zero,
                      ),
                      child: Navigator(
                        key: ValueKey('$_game-$_device-$_revision'),
                        initialRoute: '/rules',
                        onGenerateRoute: (settings) => PageRouteBuilder<void>(
                          settings: settings,
                          transitionDuration: Duration.zero,
                          reverseTransitionDuration: Duration.zero,
                          pageBuilder: (context, _, _) => settings.name == '/'
                              ? _ClosedRulebook(
                                  onOpen: () =>
                                      Navigator.of(context).pushNamed('/rules'),
                                )
                              : _tablet
                              ? TabletGameRuleSummary(
                                  palette: _palette,
                                  content: _content,
                                  onReplayTutorial: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Preview에서는 튜토리얼을 실행하지 않습니다.',
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : PhoneGameRuleSummary(
                                  palette: _palette,
                                  content: _content,
                                ),
                        ),
                      ),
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
}

class _ClosedRulebook extends StatelessWidget {
  const _ClosedRulebook({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF0E0A3D),
    child: Center(
      child: FilledButton.icon(
        onPressed: onOpen,
        icon: const Icon(Icons.menu_book_rounded),
        label: const Text('룰북 다시 열기'),
      ),
    ),
  );
}
