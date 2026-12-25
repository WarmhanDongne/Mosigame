import 'package:flutter/foundation.dart';
import 'package:project00/platform/home/collection/lobby_progress.dart';

enum LobbyGameOutcome { win, lose, draw }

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
}
