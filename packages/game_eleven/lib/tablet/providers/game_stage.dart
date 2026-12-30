// ELEVEN 서버 상태를 태블릿 진행 단계로 바꿉니다. 화면 모습은 animations/desk_show.dart가 정합니다.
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
