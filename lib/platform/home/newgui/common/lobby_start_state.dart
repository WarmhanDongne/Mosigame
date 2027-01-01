import 'dart:math' as math;

import 'package:project00/platform/home/newgui/common/lobby_models.dart';

/// 태블릿 시작 버튼이 보여 줄 인원 상태입니다(디자인 캔버스 '시작 버튼 · 인원 상태').
enum LobbyStartKind {
  /// 아무도 들어오지 않았습니다.
  waiting,

  /// 최소 인원보다 적습니다.
  short,

  /// 시작할 수 있습니다.
  ready,

  /// 최대 인원보다 많습니다.
  over,
}

/// 지금 인원으로 고른 게임을 시작할 수 있는지 계산합니다.
///
/// 판단 규칙은 실제 시작 검사([launchTabletGame])와 같습니다. 정해진 인원
/// 수만 되는 게임([supportedCounts])은 그 수보다 적으면 부족, 많으면 초과로
/// 봅니다.
final class LobbyStartState {
  const LobbyStartState._({
    required this.kind,
    required this.playerCount,
    required this.minPlayers,
    required this.maxPlayers,
  });

  factory LobbyStartState.evaluate({
    required int playerCount,
    required int minPlayers,
    required int maxPlayers,
    List<int>? supportedCounts,
  }) {
    final counts = supportedCounts == null || supportedCounts.isEmpty
        ? null
        : (List<int>.of(supportedCounts)..sort());
    final min = counts?.first ?? minPlayers;
    final max = counts?.last ?? maxPlayers;
    final LobbyStartKind kind;
    if (playerCount <= 0) {
      kind = LobbyStartKind.waiting;
    } else if (counts != null) {
      if (counts.contains(playerCount)) {
        kind = LobbyStartKind.ready;
      } else {
        kind = counts.any((count) => count > playerCount)
            ? LobbyStartKind.short
            : LobbyStartKind.over;
      }
    } else if (playerCount < min) {
      kind = LobbyStartKind.short;
    } else if (playerCount > max) {
      kind = LobbyStartKind.over;
    } else {
      kind = LobbyStartKind.ready;
    }
    final target = counts == null || kind != LobbyStartKind.short
        ? min
        : counts.firstWhere((count) => count > playerCount);
    return LobbyStartState._(
      kind: kind,
      playerCount: playerCount,
      minPlayers: target,
      maxPlayers: max,
    );
  }

  /// [game]의 인원 정보로 계산합니다. 최소·최대가 비어 있으면 `2–6`이나 `2` 같은
  /// 인원 표기를 읽고, 그것도 없으면 인원 제한이 없는 것으로 봅니다.
  factory LobbyStartState.forGame(LobbyGameView game, int playerCount) {
    final range = RegExp(r'(\d+)(?:\D+(\d+))?').firstMatch(game.players);
    final first = range?.group(1) ?? '';
    return LobbyStartState.evaluate(
      playerCount: playerCount,
      minPlayers: game.minPlayers ?? int.tryParse(first) ?? 1,
      maxPlayers:
          game.maxPlayers ??
          int.tryParse(range?.group(2) ?? first) ??
          playerCount,
      supportedCounts: game.supportedCounts,
    );
  }

  final LobbyStartKind kind;
  final int playerCount;

  /// 부족할 때 채워야 하는 인원(점 개수)입니다.
  final int minPlayers;
  final int maxPlayers;

  /// 더 들어와야 하는 사람 수입니다.
  int get needed => math.max(0, minPlayers - playerCount);

  /// 빠져야 하는 사람 수입니다.
  int get extra => math.max(0, playerCount - maxPlayers);

  @override
  bool operator ==(Object other) =>
      other is LobbyStartState &&
      other.kind == kind &&
      other.playerCount == playerCount &&
      other.minPlayers == minPlayers &&
      other.maxPlayers == maxPlayers;

  @override
  int get hashCode => Object.hash(kind, playerCount, minPlayers, maxPlayers);
}
