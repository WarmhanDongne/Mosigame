import 'package:flutter/foundation.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

enum LobbyGameOutcome {
  win,
  lose,
  draw,

  /// 승부는 났고 서버가 기록하기를 기다립니다.
  waiting,

  /// 승부는 났지만 기록이 아직 오지 않았습니다. 기록은 나중에 반영됩니다.
  late,

  /// 중간에 나왔거나 승부 없이 끝나 기록하지 않는 판입니다.
  unranked;

  /// 이번 판의 승패를 아는지입니다.
  bool get decided => this == win || this == lose || this == draw;
}

/// 한 번 나가기까지의 정산입니다. 여러 판을 이어서 했으면 처음 기록과 마지막
/// 기록의 차이를 보여 줍니다.
@immutable
class LobbySettlement {
  const LobbySettlement({
    required this.gameName,
    required this.outcome,
    required this.before,
    required this.after,
    this.streakBefore = 0,
    this.streakAfter = 0,
  });

  final String gameName;
  final LobbyGameOutcome outcome;
  final LobbyPlayRecord before;
  final LobbyPlayRecord after;

  /// 지금 이어지는 연승입니다([LobbyPlayRecord.bestStreak]은 최고 기록).
  final int streakBefore;
  final int streakAfter;

  LobbySettlement withOutcome(LobbyGameOutcome outcome) => LobbySettlement(
    gameName: gameName,
    outcome: outcome,
    before: before,
    after: after,
    streakBefore: streakBefore,
    streakAfter: streakAfter,
  );
}
