part of '../tablet_board.dart';

// ============================================================================
// 포카드 CALL 정산 연출
// ============================================================================
//
// 같은 숫자 4장으로 CALL하면 서버는 다른 사람의 마지막 교체·최종 제출 없이
// 바로 정산합니다(roundResult.callerFourOfAKind == true). 그래서 선언자의 네 장만
// 펼치고 상대팀 전원의 하트를 한꺼번에 터뜨린 뒤 다음 라운드로 넘어갑니다.
//
// 시간표(ms)
//   0      FOUR CARD! 글자가 튀어나옴(FinalCallShowTiming.callMs)
//   1300   선언자의 카드가 펼쳐지며 한 장씩 앞면으로 뒤집힘
//   2600   상대팀 하트가 터짐(1500ms)
//   5000   BGM 복원 시작
//   5600   끝 → 다음 라운드(또는 결과 화면)

const int _fourCardTotalMs = 5600;
const double _fourCardOpenStart = 1300;
const double _fourCardOpenMs = 420;
const double _fourCardFlipStep = 180;
const double _fourCardFlipMs = 420;
const double _fourCardHeartStart = 2600;
const double _fourCardHeartMs = 1500;
const double _fourCardFadeOutStart = 5000;

/// 포카드 정산에서 [elapsed]ms가 지난 순간의 무대입니다.
FinalCallShowModel finalCallFourCardModel({
  required Map<String, FinalCallPlayer> players,
  required FinalCallRoundResult result,
  required int round,
  required int deckCount,
  required SeatLayoutMode mode,
  required double elapsed,
}) {
  double at(double start, double ms) =>
      ((elapsed - start) / ms).clamp(0.0, 1.0);
  final heart = at(_fourCardHeartStart, _fourCardHeartMs);
  final all = players.values.toList()
    ..sort((left, right) => left.seatIndex.compareTo(right.seatIndex));
  FinalCallShowSeat seat(FinalCallPlayer raw) {
    final player = displayedFinalCallPlayer(
      players: players,
      roundResult: result,
      revealPending: true,
      uid: raw.uid,
    )!;
    final cards = player.uid == result.callerUid
        ? result.revealedHands[player.uid] ?? const <FinalCallCard>[]
        : const <FinalCallCard>[];
    final lost = (result.lifeLosses[player.uid] ?? 0) > 0;
    final flips = [
      for (var i = 0; i < cards.length; i++)
        at(
          _fourCardOpenStart + _fourCardOpenMs + i * _fourCardFlipStep,
          _fourCardFlipMs,
        ),
    ];
    return FinalCallShowSeat(
      player: player,
      cards: cards,
      flips: flips,
      open: cards.isEmpty
          ? 0
          : Curves.easeOutCubic.transform(
              at(_fourCardOpenStart, _fourCardOpenMs),
            ),
      score: flips.isNotEmpty && flips.last >= 1
          ? result.scores[player.uid] ?? calculateFinalCallScore(cards)
          : null,
      called: player.uid == result.callerUid,
      lost: lost && elapsed >= _fourCardHeartStart,
      popping: lost ? heart : 0,
    );
  }

  final caller = players[result.callerUid];
  return FinalCallShowModel(
    seats: [for (final p in all) seat(p)],
    round: round,
    mode: mode,
    callerUid: result.callerUid,
    deckCount: deckCount,
    shout: FinalCallCopy.fourCardStamp,
    banner: elapsed >= _fourCardHeartStart
        ? GameLocale.select(
            ko: '포카드! 상대 팀 모두 하트 -1',
            en: 'Four of a kind! Other teams lose 1 heart each',
            zhHans: '四条！对方全员生命 -1',
            zhHant: '四條！對方全員生命 -1',
          )
        : caller == null
        ? ''
        : FinalCallCopy.callBy(caller.nickname),
    bannerTone: FinalCallBannerTone.alarm,
  );
}

class _FourCardRevealTable extends StatefulWidget {
  const _FourCardRevealTable({
    super.key,
    required this.result,
    required this.builder,
    required this.onCompleted,
    this.onStarted,
    this.onEnding,
    this.onEnded,
  });

  final FinalCallRoundResult result;
  final Widget Function(double elapsed) builder;
  final VoidCallback onCompleted;
  final VoidCallback? onStarted;
  final VoidCallback? onEnding;
  final VoidCallback? onEnded;

  @override
  State<_FourCardRevealTable> createState() => _FourCardRevealTableState();
}

class _FourCardRevealTableState extends State<_FourCardRevealTable> {
  final _fourCardCue = ProgressSoundCue();
  final _heartbreakCue = ProgressSoundCue();
  bool _hasStartedEnding = false;
  bool _hasEnded = false;

  @override
  void initState() {
    super.initState();
    widget.onStarted?.call();
  }

  void _endReveal() {
    if (_hasEnded) return;
    _hasEnded = true;
    widget.onEnded?.call();
  }

  void _beginEnding() {
    if (_hasStartedEnding) return;
    _hasStartedEnding = true;
    widget.onEnding?.call();
  }

  @override
  void dispose() {
    // 서버 상태 전환이나 화면 이탈로 연출이 중간에 내려가도 다음 장면에
    // 줄어든 BGM 크기가 남지 않게 합니다.
    _endReveal();
    super.dispose();
  }

  void _handleCompleted() {
    _beginEnding();
    _endReveal();
    widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) => OneShotTimeline(
    duration: const Duration(milliseconds: _fourCardTotalMs),
    onCompleted: _handleCompleted,
    builder: (context, progress) {
      final elapsed = progress * _fourCardTotalMs;
      if (elapsed >= _fourCardFadeOutStart) _beginEnding();
      _fourCardCue.maybePlay(
        context,
        FinalCallSounds.fourCard,
        value: elapsed,
        threshold: 0,
      );
      if (widget.result.lifeLosses.values.any((loss) => loss > 0)) {
        _heartbreakCue.maybePlay(
          context,
          FinalCallSounds.heartbreak,
          value: elapsed,
          threshold:
              _fourCardHeartStart +
              _fourCardHeartMs * _heartShatterProgress -
              ProgressSoundCue.lead.inMilliseconds,
        );
      }
      return widget.builder(elapsed);
    },
  );
}
