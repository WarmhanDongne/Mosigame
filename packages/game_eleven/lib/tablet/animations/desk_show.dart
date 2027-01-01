// [desk_show.dart] 는 서버 공개 상태를 태블릿 상판의 장면 순서로 바꾸는 파일이다.
//
// - [Package] : ELEVEN
// - [Animation] : 상판 상태([ElevenDeskState]) → 장면 목록([planElevenDeskBeats]) → 재생([ElevenDeskShow])
//
// 후공이 바로 제출하면 앞 연출이 끝나기 전에 다음 상태가 온다. 장면을 줄 세워 하나씩
// 재생하므로 겹치거나 건너뛰지 않는다. 승패·차례는 서버 값만 쓰고 여기서 판정하지 않는다.

// ========================[ import ]==========================
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:game_eleven/shared/models/game_state.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/services/history_mapper.dart';

// ============================================================

enum ElevenDeskMode { draw, board, end }

/// 어느 쪽 땅이 밝은 나무인지입니다. 좌석 0이 아래, 1이 위입니다.
enum ElevenDeskLight {
  none,
  bottom,
  top,
  both;

  static ElevenDeskLight ofSeat(int? seat) => switch (seat) {
    0 => ElevenDeskLight.bottom,
    1 => ElevenDeskLight.top,
    _ => ElevenDeskLight.none,
  };

  bool lights(int seat) => this == both || this == (seat == 0 ? bottom : top);
}

/// 지난 라운드 한 칸. 좌석별 색과 승패만 있습니다(숫자 없음).
@immutable
class ElevenDeskRound {
  const ElevenDeskRound({required this.colors, required this.winnerSeat});

  final List<ElevenTileColor?> colors;

  /// null이면 동점입니다.
  final int? winnerSeat;

  @override
  bool operator ==(Object other) =>
      other is ElevenDeskRound &&
      listEquals(colors, other.colors) &&
      winnerSeat == other.winnerSeat;

  @override
  int get hashCode => Object.hash(Object.hashAll(colors), winnerSeat);
}

/// 상판이 멈춰 있을 때의 모습입니다.
@immutable
class ElevenDeskState {
  const ElevenDeskState({
    required this.mode,
    this.light = ElevenDeskLight.none,
    this.picks = const [null, null],
    this.values = const [null, null],
    this.drawWinner,
    this.round = 1,
    this.colors = const [null, null],
    this.history = const {},
    this.away,
    this.standing,
    this.resultShown = false,
    this.resultSeat,
    this.winnerSeat,
    this.scores = const [0, 0],
    this.earlyEnd = false,
  });

  final ElevenDeskMode mode;
  final ElevenDeskLight light;

  /// 선공 뽑기: 좌석별로 고른 칸과 공개된 숫자.
  final List<int?> picks;
  final List<int?> values;
  final int? drawWinner;

  final int round;

  /// 이번 라운드에 놓인 타일 색(좌석별).
  final List<ElevenTileColor?> colors;
  final Map<int, ElevenDeskRound> history;

  /// 휴대폰으로 건너간 캐릭터의 좌석. 캐릭터는 한 기기에만 있습니다.
  final int? away;

  /// 카드를 내고 자리로 돌아가지 않은 채 카드 옆에서 부딪치기를 기다리는 좌석입니다.
  final int? standing;

  /// 이번 라운드 승패까지 보여 준 뒤인지와 이긴 좌석(null = 동점).
  final bool resultShown;
  final int? resultSeat;

  /// 종료 화면: 이긴 좌석(null = 무승부), 좌석별 점수.
  final int? winnerSeat;
  final List<int> scores;
  final bool earlyEnd;

  ElevenDeskState copyWith({
    ElevenDeskMode? mode,
    ElevenDeskLight? light,
    List<int?>? picks,
    List<ElevenTileColor?>? colors,
    Map<int, ElevenDeskRound>? history,
    int? Function()? away,
    int? Function()? standing,
    bool? resultShown,
    int? Function()? resultSeat,
  }) => ElevenDeskState(
    mode: mode ?? this.mode,
    light: light ?? this.light,
    picks: picks ?? this.picks,
    values: values,
    drawWinner: drawWinner,
    round: round,
    colors: colors ?? this.colors,
    history: history ?? this.history,
    away: away == null ? this.away : away(),
    standing: standing == null ? this.standing : standing(),
    resultShown: resultShown ?? this.resultShown,
    resultSeat: resultSeat == null ? this.resultSeat : resultSeat(),
    winnerSeat: winnerSeat,
    scores: scores,
    earlyEnd: earlyEnd,
  );
}

/// 좌석 0·1의 uid입니다. 없으면 null입니다.
List<String?> elevenDeskSeats(ElevenGameState game) {
  final seats = <String?>[null, null];
  for (final player in game.public.seatedPlayers) {
    if (player.seatIndex == 0 || player.seatIndex == 1) {
      seats[player.seatIndex] = player.uid;
    }
  }
  return seats;
}

/// 서버 상태가 뜻하는 상판의 최종 모습입니다. 그릴 것이 없으면(연결 중) null입니다.
ElevenDeskState? elevenDeskStateOf(ElevenGameState game) {
  if (game.loading) return null;
  final pub = game.public;
  final uids = elevenDeskSeats(game);
  int? seatOf(String? uid) {
    final index = uid == null ? -1 : uids.indexOf(uid);
    return index < 0 ? null : index;
  }

  ElevenDeskRound roundOf(ElevenHistoryEntry entry) => ElevenDeskRound(
    colors: [for (final uid in uids) entry.colors[uid]],
    winnerSeat: seatOf(entry.winnerUid),
  );
  final history = {
    for (final entry in game.history) entry.round: roundOf(entry),
  };
  final colors = [
    for (final uid in uids)
      uid == null
          ? null
          : uid == pub.firstUid
          ? pub.currentRound.firstColor
          : uid == pub.secondUid
          ? pub.currentRound.secondColor
          : null,
  ];
  if (pub.isFinished) {
    final winner = seatOf(pub.winnerUid);
    return ElevenDeskState(
      mode: ElevenDeskMode.end,
      light: pub.isDraw ? ElevenDeskLight.both : ElevenDeskLight.ofSeat(winner),
      round: pub.round,
      colors: colors,
      history: history,
      winnerSeat: winner,
      scores: [for (final uid in uids) pub.scores[uid] ?? 0],
      earlyEnd: pub.finishDetail == 'earlyEnd',
    );
  }
  switch (pub.phase) {
    case 'drawPick' || 'drawReveal':
      final draw = pub.draw;
      if (draw == null) return null;
      final winner = seatOf(draw.winnerUid);
      final revealed = pub.phase == 'drawReveal' && draw.revealed.isNotEmpty;
      return ElevenDeskState(
        mode: ElevenDeskMode.draw,
        light: revealed
            ? ElevenDeskLight.ofSeat(winner)
            : ElevenDeskLight.ofSeat(seatOf(draw.nextPickerUid)),
        picks: [for (final uid in uids) draw.picks[uid]],
        values: [for (final uid in uids) revealed ? draw.revealed[uid] : null],
        drawWinner: revealed ? winner : null,
      );
    case 'firstSubmit' || 'secondSubmit':
      final turn = seatOf(pub.turnUid);
      return ElevenDeskState(
        mode: ElevenDeskMode.board,
        light: ElevenDeskLight.ofSeat(turn),
        round: pub.round,
        colors: colors,
        history: history,
        away: turn,
      );
    case 'roundResult':
      final result = game.currentRoundResult;
      final last = game.lastHistory;
      return ElevenDeskState(
        mode: ElevenDeskMode.board,
        round: pub.round,
        colors: colors,
        history: history,
        resultShown:
            result != null || (last != null && last.round == pub.round),
        resultSeat: seatOf(result?.winnerUid ?? last?.winnerUid),
      );
    default:
      return null;
  }
}

enum ElevenDeskBeatKind {
  intro,
  deal,
  pick,
  reveal,
  toBoard,
  push,
  bump,
  nextRound,
  end,
}

/// 장면 하나. [before]에서 시작해 [length]초 뒤 [after]가 됩니다.
@immutable
class ElevenDeskBeat {
  const ElevenDeskBeat({
    required this.kind,
    required this.before,
    required this.after,
    required this.length,
    this.seat = 0,
    this.auto = false,
  });

  final ElevenDeskBeatKind kind;
  final ElevenDeskState before;
  final ElevenDeskState after;
  final double length;

  /// 뽑거나 미는 사람의 좌석.
  final int seat;

  /// 시간 초과로 자동 제출한 타일인지(급하게 한 번에 민다).
  final bool auto;

  double get lead =>
      auto ? ElevenDeskMotion.autoLead : ElevenDeskMotion.pushLead;

  /// 카드가 칸에 쾅 놓이는 시각.
  double get slamAt =>
      lead + (auto ? ElevenDeskMotion.autoSlam : ElevenDeskMotion.pushSlam);
}

/// [from]에서 [to]로 가는 장면들입니다. 이어 붙일 수 없는 변화면 null(바로 그림)입니다.
///
/// [firstSeat]는 이번 라운드 선공, [autoSeats]는 자동 제출한 좌석입니다.
List<ElevenDeskBeat>? planElevenDeskBeats(
  ElevenDeskState from,
  ElevenDeskState to, {
  int firstSeat = 0,
  Set<int> autoSeats = const {},
}) {
  final beats = <ElevenDeskBeat>[];
  var now = from;
  void add(
    ElevenDeskBeatKind kind,
    double length,
    ElevenDeskState after, {
    int seat = 0,
    bool auto = false,
  }) {
    beats.add(
      ElevenDeskBeat(
        kind: kind,
        before: now,
        after: after,
        length: length,
        seat: seat,
        auto: auto,
      ),
    );
    now = after;
  }

  if (to.mode == ElevenDeskMode.draw) {
    if (from.mode != ElevenDeskMode.draw) return null;
    for (var seat = 0; seat < 2; seat++) {
      final had = from.picks[seat];
      if (had != null && had != to.picks[seat]) return null;
    }
    // 두 사람 것이 한꺼번에 오면 먼저 뽑을 차례였던 쪽부터 가져간다.
    final order = now.light == ElevenDeskLight.top ? [1, 0] : [0, 1];
    final fresh = [
      for (final seat in order)
        if (from.picks[seat] == null && to.picks[seat] != null) seat,
    ];
    for (final (index, seat) in fresh.indexed) {
      final picks = [...now.picks]..[seat] = to.picks[seat];
      final waiting = picks.indexOf(null);
      final last = index == fresh.length - 1;
      add(
        ElevenDeskBeatKind.pick,
        waiting < 0 ? ElevenDeskMotion.pickSettle : ElevenDeskMotion.pickTurn,
        now.copyWith(
          picks: picks,
          light: waiting < 0
              ? now.light
              : last && to.drawWinner == null
              ? to.light
              : ElevenDeskLight.ofSeat(waiting),
        ),
        seat: seat,
      );
    }
    if (to.values.any((value) => value != null) &&
        from.values.every((value) => value == null)) {
      add(ElevenDeskBeatKind.reveal, ElevenDeskMotion.reveal, to);
    }
    return beats;
  }

  // 끝난 뒤에 온 갱신(명령 진행 표시 등)은 종료 연출을 끊지 않는다.
  if (from.mode == ElevenDeskMode.end) {
    return to.mode == ElevenDeskMode.end ? beats : null;
  }

  if (from.mode == ElevenDeskMode.draw) {
    if (to.mode != ElevenDeskMode.board || to.round != 1) return null;
    add(
      ElevenDeskBeatKind.toBoard,
      ElevenDeskMotion.toBoard,
      to.copyWith(
        colors: const [null, null],
        light: ElevenDeskLight.ofSeat(firstSeat),
        away: () => firstSeat,
        resultShown: false,
      ),
    );
  } else if (to.mode == ElevenDeskMode.board && to.round != from.round) {
    if (to.round != from.round + 1 || !from.resultShown) return null;
    add(
      ElevenDeskBeatKind.nextRound,
      ElevenDeskMotion.nextRound,
      to.copyWith(
        colors: const [null, null],
        light: ElevenDeskLight.ofSeat(firstSeat),
        away: () => firstSeat,
        resultShown: false,
      ),
    );
  }

  // 이번 라운드에 새로 놓인 타일. 선공이 먼저 민다.
  for (final seat in [firstSeat, 1 - firstSeat]) {
    final color = to.colors[seat];
    if (color == null || now.colors[seat] != null) continue;
    if (now.resultShown) return null;
    final colors = [...now.colors]..[seat] = color;
    final other = colors.indexOf(null);
    final auto = autoSeats.contains(seat);
    final slam =
        (auto
            ? ElevenDeskMotion.autoLead + ElevenDeskMotion.autoSlam
            : ElevenDeskMotion.pushLead + ElevenDeskMotion.pushSlam) +
        ElevenDeskMotion.pushRest;
    add(
      ElevenDeskBeatKind.push,
      other < 0 ? slam : slam + ElevenDeskMotion.turnWave,
      now.copyWith(
        colors: colors,
        light: other < 0 ? now.light : ElevenDeskLight.ofSeat(other),
        away: () => other < 0 ? null : other,
        standing: () => other < 0 ? seat : null,
      ),
      seat: seat,
      auto: auto,
    );
  }
  if (to.resultShown && !now.resultShown) {
    add(
      ElevenDeskBeatKind.bump,
      ElevenDeskMotion.bump,
      now.copyWith(
        light: ElevenDeskLight.none,
        away: () => null,
        standing: () => null,
        resultShown: true,
        resultSeat: () => to.resultSeat,
      ),
    );
  }
  if (to.mode == ElevenDeskMode.end) {
    add(ElevenDeskBeatKind.end, ElevenDeskMotion.end, to);
  }
  return beats;
}

/// 장면을 줄 세워 재생합니다. 시간은 바깥(Ticker)이 [advance]로 흘려 줍니다.
class ElevenDeskShow extends ChangeNotifier {
  ElevenDeskState? _settled;
  ElevenDeskState? _target;
  int? _startedAt;
  final Queue<ElevenDeskBeat> _queue = Queue();
  double _beatTime = 0;
  double _clock = 0;

  /// 나무판·지난 타일처럼 장면이 있을 때만 바뀌는 층이 듣는 알림입니다.
  final ElevenDeskPulse board = ElevenDeskPulse();

  /// 장면이 특정 시각을 지날 때 알립니다(효과음).
  void Function(ElevenDeskCue cue)? onCue;

  /// 지금 재생 중인 장면. 없으면 null입니다.
  ElevenDeskBeat? get beat => _queue.isEmpty ? null : _queue.first;
  double get beatTime => _beatTime;

  /// 계속 흐르는 시간(초). 숨쉬기·깜박임에 씁니다.
  double get clock => _clock;
  bool get playing => _queue.isNotEmpty;

  /// 시작 인트로에서 아직 불이 켜지지 않았는지.
  bool get dark =>
      beat?.kind == ElevenDeskBeatKind.intro &&
      _beatTime < ElevenIntroMotion.lightsOn;

  /// 장면이 없을 때의 상판. 재생 중이면 그 장면이 시작할 때의 모습입니다.
  ElevenDeskState? get state => beat?.before ?? _settled;

  /// 남은 장면을 모두 보여 주는 데 걸리는 시간입니다.
  Duration get remaining {
    var left = -_beatTime;
    for (final item in _queue) {
      left += item.length;
    }
    return left <= 0 ? Duration.zero : ElevenDeskMotion.time(left);
  }

  /// 새 서버 상태를 받습니다. [animate]가 false면 바로 최종 모습으로 갑니다.
  void sync(ElevenGameState game, {required bool animate}) {
    final next = elevenDeskStateOf(game);
    if (next == null) return;
    final pub = game.public;
    // 결과가 카드보다 늦게 와도 카드 옆에 선 사람은 그대로 이어서 부딪친다.
    final from = _target?.copyWith(standing: () => _settled?.standing);
    final sameGame = _startedAt == pub.startedAt;
    _startedAt = pub.startedAt;
    _target = next;
    if (!animate) {
      _jump(next);
      return;
    }
    if (from == null || !sameGame) {
      _queue.clear();
      _beatTime = 0;
      final fresh =
          next.mode == ElevenDeskMode.draw &&
          next.picks.every((pick) => pick == null);
      _settled = next;
      if (fresh) {
        for (final (kind, length) in const [
          (ElevenDeskBeatKind.intro, ElevenIntroMotion.length),
          (ElevenDeskBeatKind.deal, ElevenDeskMotion.deal),
        ]) {
          _queue.add(
            ElevenDeskBeat(
              kind: kind,
              before: next,
              after: next,
              length: length,
            ),
          );
        }
      }
      notifyListeners();
      return;
    }
    final uids = elevenDeskSeats(game);
    final first = uids.indexOf(pub.firstUid);
    final beats = planElevenDeskBeats(
      from,
      next,
      firstSeat: first < 0 ? 0 : first,
      autoSeats: {
        for (final (seat, uid) in uids.indexed)
          if (uid != null && pub.currentRound.autoSubmitted.contains(uid)) seat,
      },
    );
    if (beats == null) {
      _jump(next);
      return;
    }
    if (beats.isEmpty) {
      // 색·차례는 같고 기록만 늦게 온 경우입니다. 보이는 모습에 바로 채웁니다.
      _refreshHistory(next.history);
    } else {
      // 인트로가 도는 사이 벌써 뽑았으면 인트로를 접고 카드부터 펼친다.
      if (beat?.kind == ElevenDeskBeatKind.intro) {
        _queue.removeFirst();
        _beatTime = 0;
      }
      _queue.addAll(beats);
      _settled = beats.last.after;
      _refreshHistory(next.history);
    }
    notifyListeners();
  }

  void _refreshHistory(Map<int, ElevenDeskRound> history) {
    final items = [
      for (final item in _queue)
        ElevenDeskBeat(
          kind: item.kind,
          before: item.before.copyWith(history: history),
          after: item.after.copyWith(history: history),
          length: item.length,
          seat: item.seat,
          auto: item.auto,
        ),
    ];
    _queue
      ..clear()
      ..addAll(items);
    _settled = _settled?.copyWith(history: history);
  }

  void _jump(ElevenDeskState next) {
    _queue.clear();
    _beatTime = 0;
    _settled = next;
    notifyListeners();
  }

  /// 남은 연출을 건너뛰고 최종 모습으로 둡니다(동작 줄이기로 바뀐 때).
  void finish() {
    final target = _target;
    if (target != null) _jump(target);
  }

  /// [seconds]만큼 시간을 흘립니다. 한 번에 여러 장면이 끝나도 순서대로 넘어갑니다.
  void advance(double seconds) {
    if (seconds <= 0) return;
    final wasPlaying = playing;
    _clock += seconds;
    var left = seconds;
    while (_queue.isNotEmpty && left > 0) {
      final item = _queue.first;
      final step = left < item.length - _beatTime
          ? left
          : item.length - _beatTime;
      _fireCues(item, _beatTime, _beatTime + step);
      _beatTime += step;
      left -= step;
      if (_beatTime >= item.length - 1e-9) {
        _queue.removeFirst();
        _beatTime = 0;
      }
    }
    if (wasPlaying) board.pulse();
    super.notifyListeners();
  }

  @override
  void notifyListeners() {
    board.pulse();
    super.notifyListeners();
  }

  @override
  void dispose() {
    board.dispose();
    super.dispose();
  }

  void _fireCues(ElevenDeskBeat item, double from, double to) {
    final fire = onCue;
    if (fire == null) return;
    for (final (at, cue) in elevenDeskCues(item)) {
      // 장면이 시작되자마자 나는 소리(0초)도 첫 걸음에서 한 번 알린다.
      if ((at > from || (at == 0 && from == 0)) && at <= to) fire(cue);
    }
  }
}

/// 값 없이 다시 그리라고만 알립니다.
class ElevenDeskPulse extends ChangeNotifier {
  void pulse() => notifyListeners();
}

/// 장면 안에서 소리를 낼 순간입니다.
enum ElevenDeskCue {
  deal,
  place,
  flip,
  wave,
  pushFirst,
  pushSecond,
  pushLast,
  slam,
  bump,
  stamp,
  roll,
  win,
}

List<(double, ElevenDeskCue)> elevenDeskCues(ElevenDeskBeat beat) {
  // 차례가 상대에게 넘어갈 때만 물결이 지나간다.
  final turns = beat.before.light != beat.after.light;
  return switch (beat.kind) {
    ElevenDeskBeatKind.deal => const [(0, ElevenDeskCue.deal)],
    ElevenDeskBeatKind.pick => [
      const (ElevenDeskMotion.pickBack, ElevenDeskCue.place),
      if (turns) const (ElevenDeskMotion.pickSettle, ElevenDeskCue.wave),
    ],
    ElevenDeskBeatKind.reveal => const [
      (ElevenDeskMotion.revealFlipAt, ElevenDeskCue.flip),
      (ElevenDeskMotion.revealStamp, ElevenDeskCue.stamp),
    ],
    ElevenDeskBeatKind.push => [
      (beat.lead, ElevenDeskCue.pushFirst),
      if (!beat.auto)
        (beat.lead + ElevenDeskMotion.pushSecondAt, ElevenDeskCue.pushSecond),
      (beat.slamAt - ElevenDeskMotion.pushLastLead, ElevenDeskCue.pushLast),
      (beat.slamAt, ElevenDeskCue.slam),
      if (turns) (beat.length - ElevenDeskMotion.turnWave, ElevenDeskCue.wave),
    ],
    ElevenDeskBeatKind.bump => [
      const (ElevenDeskMotion.bumpHit, ElevenDeskCue.bump),
      (elevenBumpStampAt(beat.after), ElevenDeskCue.stamp),
    ],
    ElevenDeskBeatKind.nextRound => const [
      (ElevenDeskMotion.nextRoundWave, ElevenDeskCue.wave),
    ],
    ElevenDeskBeatKind.end => [
      const (
        ElevenDeskMotion.endHold +
            ElevenDeskMotion.endRollAt -
            ElevenDeskMotion.endRollLead,
        ElevenDeskCue.roll,
      ),
      const (
        ElevenDeskMotion.endHold + ElevenDeskMotion.endReveal,
        ElevenDeskCue.stamp,
      ),
      // 왕관은 이긴 사람에게만 내려온다. 무승부는 도장까지만 울린다.
      if (beat.after.winnerSeat != null)
        const (
          ElevenDeskMotion.endHold +
              ElevenDeskMotion.endReveal +
              ElevenDeskMotion.endCrownDelay,
          ElevenDeskCue.win,
        ),
    ],
    ElevenDeskBeatKind.intro || ElevenDeskBeatKind.toBoard => const [],
  };
}

/// 밀기(또는 튕김)가 끝나고 0.1초 뒤 두 도장이 함께 찍히는 시각입니다.
double elevenBumpStampAt(ElevenDeskState result) =>
    (result.resultSeat == null
        ? ElevenDeskMotion.bumpTieEnd
        : ElevenDeskMotion.bumpShoveEnd) +
    ElevenDeskMotion.bumpStampDelay;
