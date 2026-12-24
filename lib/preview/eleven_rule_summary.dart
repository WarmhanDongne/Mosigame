// [eleven_rule_summary.dart] ELEVEN 게임 내부 룰북(규칙 요약판) Preview입니다.
//
// 실제 앱과 같은 ElevenPhoneRuleSummary·ElevenTabletRuleSummary를 그대로 그립니다.
// 태블릿은 방 정보(provider) 없이 그려 '게임 설명 다시 보기' 버튼이 없습니다.
// 휴대폰 세로·가로, 태블릿, 4개 언어를 위쪽 막대에서 바꿔 볼 수 있습니다.
//
// 실행: flutter run -t lib/preview/eleven_rule_summary.dart

import 'package:flutter/material.dart';
import 'package:game_eleven/shared/widgets/rule_summary.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenRuleSummaryPreview());

Widget buildElevenRuleSummaryPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 룰북 Preview',
  home: _ElevenRuleSummaryPreview(),
);

enum _PreviewDevice { tablet, phonePortrait, phoneLandscape }

const _locales = <(String, Locale)>[
  ('한국어', Locale('ko')),
  ('English', Locale('en')),
  ('简体', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')),
  ('繁體', Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')),
];

class _ElevenRuleSummaryPreview extends StatefulWidget {
  const _ElevenRuleSummaryPreview();

  @override
  State<_ElevenRuleSummaryPreview> createState() =>
      _ElevenRuleSummaryPreviewState();
}

class _ElevenRuleSummaryPreviewState extends State<_ElevenRuleSummaryPreview> {
  _PreviewDevice _device = _PreviewDevice.phoneLandscape;
  int _locale = 0;
  int _revision = 0;

  Size get _deviceSize => switch (_device) {
    _PreviewDevice.tablet => const Size(1194, 834),
    _PreviewDevice.phonePortrait => const Size(390, 844),
    _PreviewDevice.phoneLandscape => const Size(844, 390),
  };

  @override
  void initState() {
    super.initState();
    GameLocale.current = _locales[_locale].$2;
  }

  void _setLocale(int index) => setState(() {
    _locale = index;
    GameLocale.current = _locales[index].$2;
    _revision++;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        PreviewControlBar(
          title: 'ELEVEN 룰북',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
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
              const SizedBox(width: 12),
              SegmentedButton<int>(
                segments: [
                  for (var i = 0; i < _locales.length; i++)
                    ButtonSegment(value: i, label: Text(_locales[i].$1)),
                ],
                selected: {_locale},
                onSelectionChanged: (value) => _setLocale(value.single),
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
                        key: ValueKey('$_device-$_locale-$_revision'),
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
                              : ColoredBox(
                                  color: elevenRuleBarrier,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: _device == _PreviewDevice.tablet
                                        ? const Align(
                                            child: ElevenTabletRuleSummary(),
                                          )
                                        : const ElevenPhoneRuleSummary(),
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
        ),
      ],
    ),
  );
}

/// '알겠어요'로 닫은 뒤 보이는 자리입니다. 다시 열어 볼 수 있습니다.
class _ClosedRulebook extends StatelessWidget {
  const _ClosedRulebook({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF262524),
    child: Center(
      child: FilledButton.icon(
        onPressed: onOpen,
        icon: const Icon(Icons.menu_book_rounded),
        label: const Text('룰북 다시 열기'),
      ),
    ),
  );
}
