// #291 ELEVEN 타임임박 경고(P05-W · 10초 남음) Preview.
//
// 실제 앱과 같은 위젯을 Firebase 없이 그립니다.
// - 휴대폰: ElevenPhoneTurnTimerChip(상단 상태 칩 안의 m:ss 칩)
// - 태블릿: ElevenTabletBoardView의 차례 링(T04 선공 고르는 중)
// - 화면 번쩍임: 두 타이머가 공용 GameTurnCountdown으로 앱 최상위에 깔아 주는 P05-W 연출
//
// 위쪽 막대에서 남은 시간 15/10/5/0초, 휴대폰·태블릿, 동작 줄이기를 바꿉니다. 시간은
// 실제로 흐르므로 15초를 고르면 10초가 되는 순간 칩·링·화면이 같은 초에 켜지는지 볼 수
// 있습니다. '내 차례 아님'을 끄면 휴대폰 칩과 경고가 모두 사라집니다.
//
// 실행: flutter run -t lib/preview/eleven_time_warning.dart

import 'package:flutter/material.dart';
import 'package:game_eleven/phone/widgets/turn_timer_chip.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_eleven/shared/services/public_state_mapper.dart';
import 'package:game_eleven/tablet/providers/game_stage.dart';
import 'package:game_eleven/tablet/widgets/noir_board.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:project00/preview/support/preview_chrome.dart';

void main() => runApp(buildElevenTimeWarningPreview());

Widget buildElevenTimeWarningPreview() => const MosigamePreviewApp(
  title: 'ELEVEN 10초 경고 Preview',
  home: _TimeWarningPreview(),
);

enum _Device { phone, tablet }

const _secondsChoices = [15, 10, 5, 0];

class _TimeWarningPreview extends StatefulWidget {
  const _TimeWarningPreview();

  @override
  State<_TimeWarningPreview> createState() => _TimeWarningPreviewState();
}

class _TimeWarningPreviewState extends State<_TimeWarningPreview> {
  _Device _device = _Device.phone;
  int _seconds = 15;
  bool _myTurn = true;
  bool _reduceMotion = false;
  int _deadline = _deadlineIn(15);

  static int _deadlineIn(int seconds) =>
      ServerClock.nowMillis() + seconds * 1000;

  void _setSeconds(int seconds) => setState(() {
    _seconds = seconds;
    _deadline = _deadlineIn(seconds);
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: ElevenNoirColors.table,
      body: Column(
        children: [
          PreviewControlBar(
            title: 'P05-W',
            child: Row(
              children: [
                SegmentedButton<int>(
                  segments: [
                    for (final s in _secondsChoices)
                      ButtonSegment(value: s, label: Text('$s초')),
                  ],
                  selected: {_seconds},
                  onSelectionChanged: (value) => _setSeconds(value.first),
                ),
                const SizedBox(width: 12),
                SegmentedButton<_Device>(
                  segments: const [
                    ButtonSegment(value: _Device.phone, label: Text('휴대폰')),
                    ButtonSegment(value: _Device.tablet, label: Text('태블릿')),
                  ],
                  selected: {_device},
                  onSelectionChanged: (value) =>
                      setState(() => _device = value.first),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('내 차례'),
                  selected: _myTurn,
                  onSelected: (value) => setState(() => _myTurn = value),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('동작 줄이기'),
                  selected: _reduceMotion,
                  onSelected: (value) => setState(() => _reduceMotion = value),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _setSeconds(_seconds),
                  child: const Text('다시 시작'),
                ),
              ],
            ),
          ),
          Expanded(
            // 동작 줄이기는 앱 최상위 오버레이(화면 번쩍임)에도 닿아야 하므로
            // MediaQuery로 감싸고 타이머를 다시 만듭니다.
            child: MediaQuery(
              data: media.copyWith(disableAnimations: _reduceMotion),
              child: KeyedSubtree(
                key: ValueKey((_device, _deadline, _reduceMotion, _myTurn)),
                child: switch (_device) {
                  _Device.phone => _PhoneStage(
                    deadline: _deadline,
                    myTurn: _myTurn,
                  ),
                  _Device.tablet => _TabletStage(
                    deadline: _deadline,
                    animate: !_reduceMotion,
                  ),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 휴대폰 가로 844×390 무대 위 상단 상태 칩. 칩 내용은 실제 위젯이고 주변은 자리만 잡습니다.
class _PhoneStage extends StatelessWidget {
  const _PhoneStage({required this.deadline, required this.myTurn});

  final int deadline;
  final bool myTurn;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      child: SizedBox(
        width: 844,
        height: 390,
        child: ColoredBox(
          color: ElevenNoirColors.table,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: ElevenNoirSpacing.chipHeight,
                padding: ElevenNoirSpacing.statusChipPadding,
                decoration: BoxDecoration(
                  color: myTurn ? ElevenNoirColors.red : ElevenNoirColors.cream,
                  border: Border.all(color: ElevenNoirColors.ink, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        myTurn ? '내 차례예요 · 타일을 고르고 제출하세요' : '상대가 고르는 중이에요',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ElevenNoirText.topBar(
                          color: myTurn
                              ? ElevenNoirColors.cream
                              : ElevenNoirColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: ElevenNoirSpacing.statusChipGap),
                    ElevenPhoneTurnTimerChip(
                      turnDeadlineAt: deadline,
                      visible: myTurn,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 태블릿 1194×834 T04(선공 고르는 중) 실제 보드. 링과 화면 번쩍임을 함께 봅니다.
class _TabletStage extends StatelessWidget {
  const _TabletStage({required this.deadline, required this.animate});

  final int deadline;
  final bool animate;

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      child: SizedBox(
        width: 1194,
        height: 834,
        child: ElevenTabletBoardView(
          game: _tabletGame(deadline),
          screen: ElevenTabletScreen.t04FirstChoosing,
          onPick: (_) {},
          rules: (_) => const SizedBox(),
          settings: (_) => const SizedBox(),
          onRestart: () {},
          onHome: () {},
          animate: animate,
        ),
      ),
    ),
  );
}

ElevenGameState _tabletGame(int deadline) => ElevenGameState.initial().copyWith(
  loading: false,
  public: ElevenPublicSnapshot.fromValue({
    'status': 'playing',
    'phase': 'firstSubmit',
    'startedAt': 1000,
    'revision': 1,
    'round': 1,
    'players': {
      'a': {'uid': 'a', 'nickname': 'Ann', 'seatIndex': 0},
      'b': {'uid': 'b', 'nickname': 'Bo', 'seatIndex': 1},
    },
    'scores': {'a': 0, 'b': 0},
    'firstUid': 'a',
    'secondUid': 'b',
    'turnUid': 'a',
    'turnDeadlineAt': deadline,
    'currentRound': {'round': 1},
  }),
);
