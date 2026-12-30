// [game_stage.dart] 는 ELEVEN 서버 상태를 휴대폰 화면 단계로 번역하는 파일이다.
//
// - [Package] : ELEVEN
// - [Stage] : 계약 7절 v2 P01–P10·G1–G7 대응([ElevenPhoneScreen])
//
// 서버 status/phase 문자열은 [resolveElevenPhoneStage] 한곳에서만 해석한다.
// [resolveElevenPhoneScreen]은 그 결과와 뽑기·제출·직전 결과 공개 값으로 시안 화면을 고른다.

// ========================[ import ]==========================
import 'package:game_kit/game_flow/game_finish.dart';
import 'package:game_eleven/shared/models/game_state.dart';

// ============================================================

enum ElevenPhoneStage {
  /// 첫 공개 상태 대기 또는 알 수 없는 phase.
  connecting,

  /// P01 뽑기 중 대기 (`drawPick`, `drawReveal`).
  drawWaiting,

  /// P02 선공 선택 중 (`firstSubmit`, 본인 = 선공).
  firstChoosing,

  /// P03 후공 미리 선택 (`firstSubmit`, 본인 = 후공). 로컬 초안만 허용.
  secondPreselect,

  /// P04 선공 제출 완료 (`secondSubmit`, 본인 = 선공).
  firstSubmitted,

  /// P05 후공 제출 가능 (`secondSubmit`, 본인 = 후공, 아직 제출 전).
  secondChoosing,

  /// 후공 제출 완료 (`secondSubmit`, 본인 제출 접수 후 `roundResult` 수신 전).
  secondSubmitted,

  /// G6 결과 확인 안내 (`roundResult`).
  roundResult,

  /// P08–P10 게임 종료 (정상 승부·무승부).
  finished,

  /// 승부 없이 종료(수동·인원 부족). 상위 라우트가 화면을 닫습니다.
  closing;

  /// 이 단계에서 타일을 눌러 서버에 제출할 수 있는지입니다.
  bool get canSubmit =>
      this == ElevenPhoneStage.firstChoosing ||
      this == ElevenPhoneStage.secondChoosing;

  /// 타일을 고를 수 있는지입니다(P03 미리 선택 포함).
  bool get canSelect => canSubmit || this == ElevenPhoneStage.secondPreselect;
}

/// [locallySubmittedRound]는 제출 응답이 성공한 라운드입니다. 개인 상태
/// `submission`이 오기 전에도 완료 표시를 하기 위해 씁니다(서버 거절 시 null).
ElevenPhoneStage resolveElevenPhoneStage(
  ElevenGameState game, {
  required String uid,
  int? locallySubmittedRound,
}) {
  final pub = game.public;
  if (game.loading) return ElevenPhoneStage.connecting;
  if (pub.isFinished) {
    if (pub.isDraw) return ElevenPhoneStage.finished;
    final natural = isNaturalGameResult(
      isFinished: true,
      winnerUid: pub.winnerUid,
      finishReason: pub.finishReason,
    );
    return natural ? ElevenPhoneStage.finished : ElevenPhoneStage.closing;
  }
  final submitted =
      game.private.submissionFor(pub.round) != null ||
      locallySubmittedRound == pub.round;
  final isFirst = pub.firstUid == uid;
  final isSecond = pub.secondUid == uid;
  return switch (pub.phase) {
    'drawPick' || 'drawReveal' => ElevenPhoneStage.drawWaiting,
    // 응답이 다음 상태보다 먼저 와도 '고르는 중'으로 되돌아가지 않는다(거절과 구분).
    'firstSubmit' when isFirst =>
      submitted
          ? ElevenPhoneStage.firstSubmitted
          : ElevenPhoneStage.firstChoosing,
    'firstSubmit' when isSecond => ElevenPhoneStage.secondPreselect,
    'secondSubmit' when isFirst => ElevenPhoneStage.firstSubmitted,
    'secondSubmit' when isSecond =>
      submitted
          ? ElevenPhoneStage.secondSubmitted
          : ElevenPhoneStage.secondChoosing,
    'roundResult' => ElevenPhoneStage.roundResult,
    _ => ElevenPhoneStage.connecting,
  };
}

/// 휴대폰 시안 화면 ID입니다(계약 7절 + docs/design/eleven README 화면 표).
/// [ElevenPhoneStage]는 입력 가능 여부, 이 값은 어느 시안 화면을 그릴지를 정합니다.
enum ElevenPhoneScreen {
  /// 첫 공개 상태 대기 또는 알 수 없는 phase.
  connecting(null),

  /// P01 선공 뽑기 안내. 뽑기 데이터가 아직 없을 때의 기본 화면.
  p01DrawWait('P01'),

  /// P02 선공 · 타일 선택 중.
  p02FirstChoosing('P02'),

  /// P03 후공 · 미리 선택, 제출 잠김.
  p03SecondPreselect('P03'),

  /// P04 선공 · 제출 완료, 상대 차례.
  p04FirstSubmitted('P04'),

  /// P05 후공 · 제출 가능.
  p05SecondChoosing('P05'),

  /// P06 시간 초과 자동 제출(본인 `submission.auto`).
  p06AutoSubmitted('P06'),

  /// P07 마지막 타일 1개(제출 phase에서 본인 손패가 한 장일 때).
  p07LastTile('P07'),

  /// P08 게임 종료 · 이긴 사람.
  p08Winner('P08'),

  /// P09 게임 종료 · 진 사람.
  p09Loser('P09'),

  /// P10 게임 종료 · 무승부.
  p10Draw('P10'),

  /// G1 선공 뽑기 · 내 차례(P01과 같은 화면, 결정 9).
  g1DrawMyTurn('G1'),

  /// G2 선공 뽑기 · 상대가 먼저 뽑는 중.
  g2DrawOtherFirst('G2'),

  /// G3 선공 뽑기 · 뽑은 뒤 대기.
  g3DrawPicked('G3'),

  /// G4 선공 뽑기 결과 · 내가 선공.
  g4DrawResultFirst('G4'),

  /// G5 선공 뽑기 결과 · 상대가 선공.
  g5DrawResultSecond('G5'),

  /// G6 라운드 결과 확인 안내(T07–T09 동안, 결과 공개 전).
  g6RoundResultWait('G6'),

  /// G7 조기 종료 안내(T10 동안).
  g7EarlyEnd('G7'),

  /// 승부 없이 종료(수동·인원 부족). 상위 라우트가 화면을 닫습니다.
  closing(null);

  const ElevenPhoneScreen(this.id);

  /// 시안 화면 ID. 화면이 없는 상태는 null입니다.
  final String? id;
}

/// 서버 상태를 휴대폰 시안 화면으로 번역합니다. 순수 함수입니다.
///
/// - [locallySubmittedRound]: [resolveElevenPhoneStage]와 같습니다.
/// - [autoHoldElapsed]: 시간 초과 화면 P06을 잠깐 유지한 뒤 현재 제출 상태로 돌아갑니다.
/// - [drawResultRevealed]: 뽑기 공개 연출 전에는 G3을 유지합니다.
/// - [gameEndRevealed]: false면 조기 종료(`finishDetail: earlyEnd`)는 G7, 그 밖은 G6 안내를,
///   true면 P08–P10을 돌려줍니다.
ElevenPhoneScreen resolveElevenPhoneScreen(
  ElevenGameState game, {
  required String uid,
  int? locallySubmittedRound,
  bool autoHoldElapsed = false,
  bool gameEndRevealed = true,
  bool drawResultRevealed = true,
}) {
  final pub = game.public;
  final stage = resolveElevenPhoneStage(
    game,
    uid: uid,
    locallySubmittedRound: locallySubmittedRound,
  );
  ElevenPhoneScreen endFor(String? winnerUid) => winnerUid == uid
      ? ElevenPhoneScreen.p08Winner
      : ElevenPhoneScreen.p09Loser;
  final submission = game.private.submissionFor(pub.round);
  final lastTile = game.private.tiles.length == 1;
  if (submission?.auto == true &&
      !autoHoldElapsed &&
      (stage == ElevenPhoneStage.firstSubmitted ||
          stage == ElevenPhoneStage.secondSubmitted ||
          stage == ElevenPhoneStage.roundResult)) {
    return ElevenPhoneScreen.p06AutoSubmitted;
  }
  switch (stage) {
    case ElevenPhoneStage.connecting:
      return ElevenPhoneScreen.connecting;
    case ElevenPhoneStage.closing:
      return ElevenPhoneScreen.closing;
    case ElevenPhoneStage.finished:
      // 태블릿이 점수를 굴리기 전까지는 안내만 한다(휴대폰이 먼저 결과를 말하지 않는다).
      if (!gameEndRevealed) {
        return pub.finishDetail == 'earlyEnd'
            ? ElevenPhoneScreen.g7EarlyEnd
            : ElevenPhoneScreen.g6RoundResultWait;
      }
      if (pub.isDraw) return ElevenPhoneScreen.p10Draw;
      return endFor(pub.winnerUid);
    case ElevenPhoneStage.drawWaiting:
      final draw = pub.draw;
      if (draw == null) return ElevenPhoneScreen.p01DrawWait;
      if (pub.phase == 'drawReveal') {
        final winner = draw.winnerUid;
        if (winner == null || !drawResultRevealed) {
          return ElevenPhoneScreen.g3DrawPicked;
        }
        return winner == uid
            ? ElevenPhoneScreen.g4DrawResultFirst
            : ElevenPhoneScreen.g5DrawResultSecond;
      }
      if (draw.picks.containsKey(uid)) return ElevenPhoneScreen.g3DrawPicked;
      if (draw.nextPickerUid == uid) return ElevenPhoneScreen.g1DrawMyTurn;
      return ElevenPhoneScreen.g2DrawOtherFirst;
    case ElevenPhoneStage.firstChoosing:
      return lastTile
          ? ElevenPhoneScreen.p07LastTile
          : ElevenPhoneScreen.p02FirstChoosing;
    case ElevenPhoneStage.secondPreselect:
      return ElevenPhoneScreen.p03SecondPreselect;
    case ElevenPhoneStage.firstSubmitted:
      if (pub.currentRound.firstColor != null &&
          pub.currentRound.secondColor != null) {
        return ElevenPhoneScreen.g6RoundResultWait;
      }
      return ElevenPhoneScreen.p04FirstSubmitted;
    case ElevenPhoneStage.secondChoosing:
      return lastTile
          ? ElevenPhoneScreen.p07LastTile
          : ElevenPhoneScreen.p05SecondChoosing;
    case ElevenPhoneStage.secondSubmitted:
      return submission?.auto == true && !autoHoldElapsed
          ? ElevenPhoneScreen.p06AutoSubmitted
          : ElevenPhoneScreen.g6RoundResultWait;
    case ElevenPhoneStage.roundResult:
      return ElevenPhoneScreen.g6RoundResultWait;
  }
}
