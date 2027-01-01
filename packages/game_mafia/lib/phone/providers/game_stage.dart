import 'package:game_mafia/shared/models/game_state.dart';

/// 휴대폰이 보여 주는 장면입니다.
enum MafiaPhoneStage {
  /// 내 신분을 확인합니다.
  role,

  /// 밤의 덮개입니다. 직업과 상관없이 모두 같은 화면입니다.
  cover,

  /// 밤에 한 사람을 고릅니다.
  pick,

  /// 할 일을 마친 뒤 아침까지 푸는 퀴즈입니다. 시민은 처음부터 풉니다.
  quiz,

  /// 날이 밝고 신문을 기다립니다.
  morning,
  news,
  meet,
  vote,

  /// 투표를 마쳤거나 표를 공개하는 중입니다.
  count,

  /// 최다 득표자가 정체를 밝히기 직전입니다.
  suspect,

  /// 역할 카드를 뒤집어 보여 줍니다.
  verdict,

  /// 동점이나 표가 없어 아무도 나가지 않습니다.
  nobody,
  result,
}

/// 장면이 바뀌는 서버 시각(ms)들입니다.
List<int> mafiaPhoneMoments(MafiaView view, {int? lockedUntil}) {
  final from = view.stageStartedAt;
  return switch (view.phase) {
    MafiaPhase.night => [view.deadline.opensAt, view.deadlineAt, ?lockedUntil],
    MafiaPhase.dawn => [from + _coverEnd, from + _newsAt(view)],
    MafiaPhase.verdict => [
      for (var i = 0; i <= view.verdict!.ballots; i++) from + _ballotAt(i),
      from + _ballotsEnd(view),
      from + _ballotsEnd(view) + MafiaTiming.spotlight.inMilliseconds,
    ],
    MafiaPhase.finished => [
      for (var i = 0; i <= view.players.length; i++) from + view.revealAt(i),
    ],
    _ => const [],
  };
}

final _coverEnd = MafiaTiming.cover.inMilliseconds;

int _newsAt(MafiaView view) =>
    _coverEnd +
    MafiaTiming.sunrise.inMilliseconds +
    (view.dawn == MafiaDawnKind.death
        ? MafiaTiming.suspense.inMilliseconds
        : 0);

int _ballotAt(int index) =>
    MafiaTiming.ballotLead.inMilliseconds +
    index * MafiaTiming.ballot.inMilliseconds;

int _ballotsEnd(MafiaView view) =>
    _ballotAt(view.verdict?.ballots ?? 0) +
    MafiaTiming.ballotTail.inMilliseconds;

/// 지금까지 공개된 표의 수입니다.
int openedBallots(MafiaView view, int now) {
  if (view.phase != MafiaPhase.verdict) return 0;
  final since =
      now - view.stageStartedAt - MafiaTiming.ballotLead.inMilliseconds;
  return since < 0
      ? 0
      : (since ~/ MafiaTiming.ballot.inMilliseconds + 1).clamp(
          0,
          view.verdict?.ballots ?? 0,
        );
}

MafiaPhoneStage resolveMafiaPhoneStage({
  required MafiaView view,
  required MafiaSecret secret,
  required String uid,
  required int now,

  /// 확정한 뒤 결과를 보여 주는 시각의 끝입니다. 확정하지 않았으면 null입니다.
  int? lockedUntil,
}) {
  final alive = view.player(uid)?.alive ?? false;
  final since = now - view.stageStartedAt;
  switch (view.phase) {
    case MafiaPhase.role:
      return MafiaPhoneStage.role;
    case MafiaPhase.night:
      if (!alive || !view.deadline.isOpen(now) || now >= view.deadlineAt) {
        return MafiaPhoneStage.cover;
      }
      if (secret.role == null || secret.role == MafiaRole.citizen) {
        return MafiaPhoneStage.quiz;
      }
      return lockedUntil != null && now >= lockedUntil
          ? MafiaPhoneStage.quiz
          : MafiaPhoneStage.pick;
    case MafiaPhase.dawn:
      if (since < _coverEnd) return MafiaPhoneStage.cover;
      return since < _newsAt(view)
          ? MafiaPhoneStage.morning
          : MafiaPhoneStage.news;
    case MafiaPhase.meet:
      return MafiaPhoneStage.meet;
    case MafiaPhase.vote:
      return alive && !view.votedUids.contains(uid)
          ? MafiaPhoneStage.vote
          : MafiaPhoneStage.count;
    case MafiaPhase.verdict:
      if (since < _ballotsEnd(view)) return MafiaPhoneStage.count;
      if (view.verdict?.uid == null) return MafiaPhoneStage.nobody;
      return since < _ballotsEnd(view) + MafiaTiming.spotlight.inMilliseconds
          ? MafiaPhoneStage.suspect
          : MafiaPhoneStage.verdict;
    case MafiaPhase.finished:
      return MafiaPhoneStage.result;
  }
}
