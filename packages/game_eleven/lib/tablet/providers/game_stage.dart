// ELEVEN 서버 상태를 태블릿 v2 화면으로 바꿉니다. 숫자와 점수는 화면 결정에 쓰지 않습니다.
import 'package:game_kit/game_flow/game_finish.dart';
import 'package:game_eleven/shared/models/game_state.dart';

enum ElevenTabletStage {
  connecting,
  firstDrawPick,
  firstDrawReveal,
  firstSubmit,
  secondSubmit,
  roundResult,
  result,
  closing;

  bool get isDrawPick => this == firstDrawPick;
  bool get isDrawReveal => this == firstDrawReveal;
  bool get completesPhase => this == firstDrawReveal || this == roundResult;
  bool get hasDeadline => this == firstSubmit || this == secondSubmit;
}

ElevenTabletStage resolveElevenTabletStage(ElevenGameState game) {
  final pub = game.public;
  if (game.loading) return ElevenTabletStage.connecting;
  if (pub.isDraw) return ElevenTabletStage.result;
  if (pub.isFinished) {
    return isNaturalGameResult(
          isFinished: true,
          winnerUid: pub.winnerUid,
          finishReason: pub.finishReason,
        )
        ? ElevenTabletStage.result
        : ElevenTabletStage.closing;
  }
  return switch (pub.phase) {
    'drawPick' when pub.draw != null => ElevenTabletStage.firstDrawPick,
    'drawReveal' when pub.draw != null => ElevenTabletStage.firstDrawReveal,
    'firstSubmit' => ElevenTabletStage.firstSubmit,
    'secondSubmit' => ElevenTabletStage.secondSubmit,
    'roundResult' => ElevenTabletStage.roundResult,
    _ => ElevenTabletStage.connecting,
  };
}

enum ElevenTabletScreen {
  connecting(null),
  t01DrawStart('T01-F4'),
  t02DrawSecondPick('T02-F4'),
  t02DrawBothPicked('T02-F4-2'),
  t03DrawReveal('T03-F4'),
  t03DrawFirst('T03-F4-D'),
  t04FirstChoosing('T04-N'),
  t04LastRound('T04-N-11'),
  t05SecondChoosing('T05-N'),
  t06AutoSubmitted('T06-N'),
  t06FirstAutoSubmitted('T06-N-A'),
  t07RoundWin('T07-N-D'),
  t08RoundTie('T08-N-D'),
  t09RoundIntro('T09-N-R'),
  t10EarlyEnd('T10-N-D'),
  t11AllRounds('T11-N-D'),
  t13Final('T13-N'),
  t13Draw('T13-D-N'),
  closing(null);

  const ElevenTabletScreen(this.id);
  final String? id;
}

ElevenTabletScreen resolveElevenTabletScreen(
  ElevenGameState game, {
  bool roundIntroActive = false,
  bool roundResultRevealed = true,
  bool gameEndRevealed = true,
  bool drawRevealed = true,
  bool drawFirstVisible = false,
}) {
  final pub = game.public;
  final auto = pub.currentRound.autoSubmitted;
  switch (resolveElevenTabletStage(game)) {
    case ElevenTabletStage.connecting:
      return ElevenTabletScreen.connecting;
    case ElevenTabletStage.closing:
      return ElevenTabletScreen.closing;
    case ElevenTabletStage.firstDrawPick:
      return switch (pub.draw?.picks.length ?? 0) {
        0 => ElevenTabletScreen.t01DrawStart,
        1 => ElevenTabletScreen.t02DrawSecondPick,
        _ => ElevenTabletScreen.t02DrawBothPicked,
      };
    case ElevenTabletStage.firstDrawReveal:
      return !drawRevealed
          ? ElevenTabletScreen.t02DrawBothPicked
          : drawFirstVisible
          ? ElevenTabletScreen.t03DrawFirst
          : ElevenTabletScreen.t03DrawReveal;
    case ElevenTabletStage.firstSubmit:
      if (roundIntroActive && pub.round > 1) {
        return ElevenTabletScreen.t09RoundIntro;
      }
      return pub.round == 11
          ? ElevenTabletScreen.t04LastRound
          : ElevenTabletScreen.t04FirstChoosing;
    case ElevenTabletStage.secondSubmit:
      if (auto.contains(pub.firstUid)) {
        return ElevenTabletScreen.t06FirstAutoSubmitted;
      }
      return ElevenTabletScreen.t05SecondChoosing;
    case ElevenTabletStage.roundResult:
      if (auto.isNotEmpty && !roundResultRevealed) {
        return auto.contains(pub.secondUid)
            ? ElevenTabletScreen.t06AutoSubmitted
            : ElevenTabletScreen.t06FirstAutoSubmitted;
      }
      final last = game.lastHistory;
      final tie = switch (game.currentRoundResult) {
        final result? => result.isTie,
        null when last != null && last.round == pub.round => last.isTie,
        null => null,
      };
      return switch (tie) {
        true => ElevenTabletScreen.t08RoundTie,
        false => ElevenTabletScreen.t07RoundWin,
        null => ElevenTabletScreen.t05SecondChoosing,
      };
    case ElevenTabletStage.result:
      if (!gameEndRevealed) {
        return pub.finishDetail == 'earlyEnd'
            ? ElevenTabletScreen.t10EarlyEnd
            : ElevenTabletScreen.t11AllRounds;
      }
      return pub.isDraw
          ? ElevenTabletScreen.t13Draw
          : ElevenTabletScreen.t13Final;
  }
}
