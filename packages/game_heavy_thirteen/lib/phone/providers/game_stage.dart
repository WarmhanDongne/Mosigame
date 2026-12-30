import 'package:game_heavy_thirteen/shared/models/game_state.dart';

/// 휴대폰이 보여 주는 장면입니다.
enum HeavyPhoneStage {
  /// 태블릿이 시작 연출을 보여 주는 동안입니다.
  intro,

  /// 돌과 칩을 고릅니다.
  pick,

  /// 냈습니다. 다른 사람을 기다립니다.
  picked,

  /// 모두의 선택이 공개되는 동안입니다.
  reveal,

  /// 내 차례입니다.
  place,

  /// 누군가 방금 돌을 놓았습니다.
  placed,

  /// 누군가 방금 가라앉혔습니다.
  sunk,

  /// 다른 사람의 차례입니다.
  turn,
  result,
}

/// 태블릿 연출이 끝나기 전에는 결과를 미리 보여 주지 않습니다.
HeavyPhoneStage resolveHeavyPhoneStage({
  required HeavyView view,
  required String uid,
  required bool picked,
  required int now,
}) {
  final placement = view.lastPlacement;
  if (placement != null && now < placement.settledAt) {
    return placement.sank && now >= placement.landedAt
        ? HeavyPhoneStage.sunk
        : HeavyPhoneStage.placed;
  }
  if (view.finished) return HeavyPhoneStage.result;
  final open = view.deadline.isOpen(now);
  final playing = view.player(uid)?.alive == true;
  if (view.picking) {
    if (!open && view.round == 1) return HeavyPhoneStage.intro;
    return picked || !playing ? HeavyPhoneStage.picked : HeavyPhoneStage.pick;
  }
  if (!open && view.placedUids.isEmpty && view.passedUids.isEmpty) {
    return HeavyPhoneStage.reveal;
  }
  return view.turnUid == uid && view.picks[uid] != null
      ? HeavyPhoneStage.place
      : HeavyPhoneStage.turn;
}
