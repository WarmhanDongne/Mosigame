part of '../tablet_board.dart';

// ============================================================================
// 서버 상태 → 새 무대(FinalCallShowStage) 모델
// ============================================================================

bool _isCallPhase(String phase) =>
    phase == 'callerSubmit' || phase == 'finalTurns' || phase == 'finalSubmit';

/// 플레이 중인 테이블 한 장면입니다.
FinalCallShowModel finalCallPlayingModel(
  FinalCallController game, {
  required SeatLayoutMode mode,
  double? dealing,
  int? introMs,
}) {
  final called = _isCallPhase(game.phase) && game.callerUid != null;
  final caller = called ? game.players[game.callerUid] : null;
  final banner = switch (game.phase) {
    'callerSubmit' when caller != null => FinalCallCopy.callBy(caller.nickname),
    'finalTurns' => GameLocale.select(
      ko: '마지막 교체',
      en: 'Last swap',
      zhHans: '最后换牌',
      zhHant: '最後換牌',
    ),
    'finalSubmit' => GameLocale.select(
      ko: '낼 카드를 고르는 중',
      en: 'Choosing cards',
      zhHans: '正在选牌',
      zhHant: '正在選牌',
    ),
    _ => '',
  };
  return FinalCallShowModel(
    seats: [
      for (final player in _seated(game))
        FinalCallShowSeat(
          player: player,
          called: called && player.uid == game.callerUid,
        ),
    ],
    round: game.round,
    mode: mode,
    turnUid: dealing == null && introMs == null ? game.turnUid : null,
    callerUid: called ? game.callerUid : null,
    shout: called ? 'CALL!' : null,
    deckCount: game.deckRemainingCount,
    publicCard: game.discardCard,
    pendingUid: game.pendingDrawUid,
    pendingSource: game.pendingDrawSource,
    discard: game.discardEvent,
    dealing: dealing,
    introMs: introMs,
    banner: dealing != null || introMs != null ? '' : banner,
    bannerTone: game.phase == 'callerSubmit'
        ? FinalCallBannerTone.alarm
        : FinalCallBannerTone.last,
  );
}

List<FinalCallPlayer> _seated(FinalCallController game) =>
    game.players.values.toList(growable: false)
      ..sort((left, right) => left.seatIndex.compareTo(right.seatIndex));

// 라운드 결과 연출의 구간 시간입니다.
final int _initialHoldMs =
    FinalCallTabletTiming.roundResultInitialHold.inMilliseconds;
final int _focusMs = FinalCallTabletTiming.roundResultFocus.inMilliseconds;
final int _cardStepMs =
    FinalCallTabletTiming.roundResultCardStep.inMilliseconds;
final int _cardFlipMs =
    FinalCallTabletTiming.roundResultCardFlip.inMilliseconds;
final int _settleMs = FinalCallTabletTiming.roundResultSettle.inMilliseconds;
final int _heartMs = FinalCallTabletTiming.roundResultHeartLoss.inMilliseconds;

/// 풍선이 실제로 터지는 진행도입니다. 무대 painter의 값(.22)과 같습니다.
const double _heartShatterProgress = 0.22;

/// 한 라운드의 공개 순서와 시각을 정합니다.
class FinalCallRevealPlan {
  FinalCallRevealPlan(this.players, this.result) {
    var cursor = _initialHoldMs;
    order = [
      for (final p in players.values)
        if (result.revealedHands.containsKey(p.uid)) p,
    ]..sort((left, right) => left.seatIndex.compareTo(right.seatIndex));
    for (final player in order) {
      starts[player.uid] = cursor;
      final count = result.revealedHands[player.uid]?.length ?? 0;
      cursor += _focusMs + count * _cardStepMs + _settleMs;
    }
    heartStart = cursor;
    total = heartStart + _heartMs;
  }

  final Map<String, FinalCallPlayer> players;
  final FinalCallRoundResult result;
  late final List<FinalCallPlayer> order;
  final starts = <String, int>{};
  late final int heartStart;
  late final int total;

  bool get hasLoss => result.lifeLosses.values.any((loss) => loss > 0);

  /// [elapsed]ms가 지난 순간의 자리들입니다.
  List<FinalCallShowSeat> seats(double elapsed) {
    final heart = ((elapsed - heartStart) / _heartMs).clamp(0.0, 1.0);
    final all = players.values.toList()
      ..sort((left, right) => left.seatIndex.compareTo(right.seatIndex));
    return [
      for (final raw in all)
        _seat(
          // 공개가 끝나기 전에는 이번에 잃은 하트와 탈락을 숨깁니다.
          displayedFinalCallPlayer(
            players: players,
            roundResult: result,
            revealPending: true,
            uid: raw.uid,
          )!,
          elapsed,
          heart,
        ),
    ];
  }

  FinalCallShowSeat _seat(
    FinalCallPlayer player,
    double elapsed,
    double heart,
  ) {
    final cards = result.revealedHands[player.uid] ?? const <FinalCallCard>[];
    final start = starts[player.uid];
    if (start == null || cards.isEmpty) {
      return FinalCallShowSeat(player: player);
    }
    final local = elapsed - start;
    final flips = [
      for (var i = 0; i < cards.length; i++)
        ((local - _focusMs - i * _cardStepMs) / _cardFlipMs).clamp(0.0, 1.0),
    ];
    final shown = [
      for (var i = 0; i < cards.length; i++)
        if (flips[i] >= .5) cards[i],
    ];
    final settled = local >= _focusMs + cards.length * _cardStepMs;
    final lost = (result.lifeLosses[player.uid] ?? 0) > 0;
    return FinalCallShowSeat(
      player: player,
      cards: cards,
      flips: flips,
      open: Curves.easeInOutCubic.transform((local / _focusMs).clamp(0.0, 1.0)),
      score: shown.isEmpty
          ? null
          : settled
          ? result.scores[player.uid] ?? 0
          : calculateFinalCallScore(shown),
      called: shown.isEmpty && result.callerUid == player.uid,
      lost: lost && elapsed >= heartStart,
      popping: lost ? heart : 0,
    );
  }

  /// 위쪽 문구입니다. 하트가 터질 때 누가 가장 낮은지 알려 줍니다.
  String banner(double elapsed) {
    if (elapsed < heartStart || !hasLoss) {
      return GameLocale.select(
        ko: '카드 공개',
        en: 'Reveal',
        zhHans: '亮牌',
        zhHant: '亮牌',
      );
    }
    final losers = [
      for (final p in order)
        if ((result.lifeLosses[p.uid] ?? 0) > 0) p,
    ];
    final names = losers.map((p) => p.nickname).join(' · ');
    final low = losers.isEmpty ? 0 : result.scores[losers.first.uid] ?? 0;
    return GameLocale.select(
      ko: '$names, 가장 낮은 $low점',
      en: '$names, lowest with $low',
      zhHans: '$names，最低$low分',
      zhHant: '$names，最低$low分',
    );
  }
}

/// 라운드 결과 공개입니다. 소리와 완료 알림만 맡고 그림은 [builder]가 그립니다.
class _RevealedTable extends StatefulWidget {
  const _RevealedTable({
    super.key,
    required this.controller,
    required this.result,
    required this.onCompleted,
    required this.builder,
  });

  final FinalCallController controller;
  final FinalCallRoundResult result;
  final VoidCallback onCompleted;
  final Widget Function(FinalCallRevealPlan plan, double elapsed) builder;

  @override
  State<_RevealedTable> createState() => _RevealedTableState();
}

class _RevealedTableState extends State<_RevealedTable> {
  late final _plan = FinalCallRevealPlan(
    Map.of(widget.controller.players),
    widget.result,
  );
  final _heartbreakCue = ProgressSoundCue();
  final _cue = _RevealCue();

  @override
  Widget build(BuildContext context) => OneShotTimeline(
    duration: Duration(milliseconds: _plan.total),
    onCompleted: widget.onCompleted,
    builder: (context, progress) {
      final elapsed = progress * _plan.total;
      if (_plan.hasLoss) {
        _heartbreakCue.maybePlay(
          context,
          FinalCallSounds.balloon,
          value: elapsed,
          threshold:
              _plan.heartStart +
              _heartMs * _heartShatterProgress -
              ProgressSoundCue.lead.inMilliseconds,
        );
      }
      _cue.play(context, _plan, elapsed);
      return widget.builder(_plan, elapsed);
    },
  );
}

/// 카드가 뒤집힐 때와 점수가 정해질 때의 소리를 한 번씩 냅니다.
class _RevealCue {
  int _flips = 0;
  int _scores = 0;
  bool _low = false;

  void play(BuildContext context, FinalCallRevealPlan plan, double elapsed) {
    var flips = 0, scores = 0;
    for (final player in plan.order) {
      final local = elapsed - plan.starts[player.uid]! - _focusMs;
      final count = plan.result.revealedHands[player.uid]!.length;
      if (local >= 0) flips += (local ~/ _cardStepMs + 1).clamp(0, count);
      if (local >= count * _cardStepMs) scores += 1;
    }
    if (flips > _flips) {
      _flips = flips;
      SoundEffects.play(context, AppSounds.flip);
    }
    if (scores > _scores) {
      _scores = scores;
      SoundEffects.play(context, FinalCallSounds.score);
    }
    if (!_low && plan.hasLoss && elapsed >= plan.heartStart) {
      _low = true;
      SoundEffects.play(context, FinalCallSounds.low);
    }
  }
}
