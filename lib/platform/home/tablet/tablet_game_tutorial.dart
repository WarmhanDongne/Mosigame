import 'package:project00/platform/theme/game_visual_scope.dart';
// [tablet_game_tutorial.dart] 는 자리 배치가 끝난 뒤, 게임 시작 명령을 보내기
// 전에 첫 플레이 튜토리얼을 띄울지 정하고 띄우는 파일이다.
//
// - 게임이 [TemplateGame.tutorial]을 주지 않으면 아무것도 하지 않습니다.
// - 참가자 중 현재 튜토리얼 버전을 완료하지 않은 사람이 한 명이라도
//   있으면 튜토리얼을 엽니다. 모두 본 사람이면 바로 게임을 시작합니다.
// - 튜토리얼에서 '게임 시작'이 정해지면 true, 화면이 닫히면 false입니다.
// - 로비의 '게임 설명 전체 보기'는 [openLobbyTutorial]이 엽니다.

// ========================[ import ]==========================
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_transitions.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/platform/analytics/analytics_consent.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';

// ============================================================

/// 휴대폰의 '현재 튜토리얼을 완료했는지' 응답을 기다리는 최대 시간입니다.
const _completionWait = Duration(seconds: 3);

Future<bool> runTabletTutorialIfNeeded({
  required BuildContext context,
  required TemplateGame game,
  required String roomCode,
  required PlayerLayoutModel layout,
}) async {
  final tutorial = game.firstPlayTutorial;
  if (tutorial == null ||
      !game.runsTutorialBeforeGameStart ||
      layout.players.isEmpty) {
    return true;
  }
  final service = GameTutorialService(roomCode);
  final uids = [for (final player in layout.players) player.uid];

  final bool needed;
  try {
    needed = await _needsTutorial(service, tutorial.progressId, uids);
  } catch (error) {
    // 튜토리얼 상태를 읽지 못해도 게임 시작은 막지 않습니다.
    debugPrint('튜토리얼 상태를 읽지 못해 건너뜁니다: $error');
    return true;
  }
  if (!needed) return true;
  if (!context.mounted) return false;

  try {
    await service.open(gameId: tutorial.progressId, players: uids);
  } catch (error) {
    debugPrint('튜토리얼을 열지 못해 건너뜁니다: $error');
    return true;
  }
  if (!context.mounted) return false;

  unawaited(
    MosigameAnalytics.instance.log(
      MosigameAnalyticsEvent.tutorialStart,
      parameters: {'game_id': tutorial.progressId, 'source': 'automatic'},
    ),
  );

  final players = [
    for (final player in layout.players)
      TutorialPlayer(
        uid: player.uid,
        nickname: player.nickname,
        characterId: player.characterId,
        seatIndex: player.seatIndex,
      ),
  ];
  final started = await Navigator.of(context).push<bool>(
    MosiPageRoute<bool>(
      builder: (routeContext) => PopScope(
        // 뒤로 가기 한 번으로 모두의 튜토리얼이 사라지지 않게 막습니다.
        canPop: false,
        child: GameVisualScope(
          child: GameTutorialTabletHost(
            tutorial: tutorial,
            service: service,
            players: players,
            onFinished: (start) {
              if (routeContext.mounted) Navigator.of(routeContext).pop(start);
            },
          ),
        ),
      ),
    ),
  );
  if (started != true) {
    unawaited(
      MosigameAnalytics.instance.log(
        MosigameAnalyticsEvent.tutorialSkip,
        parameters: {'game_id': tutorial.progressId, 'source': 'automatic'},
      ),
    );
    unawaited(service.close().catchError((Object _) {}));
    return false;
  }
  unawaited(
    MosigameAnalytics.instance.log(
      MosigameAnalyticsEvent.tutorialComplete,
      parameters: {'game_id': tutorial.progressId, 'source': 'automatic'},
    ),
  );
  return true;
}

/// 로비에서 고른 게임의 전체 설명을 방의 모든 휴대폰과 함께 엽니다.
///
/// 휴대폰은 방에 선택된 게임의 튜토리얼만 따라오므로 [ensureSelection]으로 선택을
/// 먼저 확정합니다. 열지 못했으면 사용자에게 보여 줄 안내 문구를, 정상적으로
/// 닫혔으면 null을 돌려줍니다.
Future<String?> openLobbyTutorial({
  required BuildContext context,
  required RoomProvider provider,
  required GameInfo game,
  required Future<bool> Function() ensureSelection,
  @visibleForTesting
  Future<bool> Function({
        required BuildContext context,
        required String roomCode,
        required GameTutorial tutorial,
        required List<TutorialPlayer> players,
      })
      open =
      showSharedRoomGameTutorial,
}) async {
  final tutorial = provider.gameCatalog.find(game.id)?.tutorial;
  if (tutorial == null) return TabletLobbyText.guideFailed;
  List<TutorialPlayer> players() => [
    for (final player in provider.players)
      if (player.isActive && player.isPlayer)
        TutorialPlayer(
          uid: player.uid,
          nickname: player.nickname,
          characterId: player.characterId,
          seatIndex: player.seatIndex,
        ),
  ];
  if (provider.roomCode == null || players().isEmpty) {
    return TabletLobbyText.guideNeedsPlayers;
  }
  // 실시간 DB 쓰기는 연결이 끊기면 끝나지 않고 기다립니다. 로비가 멈춘 듯
  // 보이지 않도록 연결돼 있을 때만 엽니다.
  if (!provider.isServerConnected) return TabletLobbyText.guideFailed;
  if (!await ensureSelection()) return TabletLobbyText.guideFailed;
  if (!context.mounted) return null;
  // 선택을 기다리는 동안 방이나 참가자가 바뀌었을 수 있어 다시 읽습니다.
  final roomCode = provider.roomCode;
  final joined = players();
  if (roomCode == null || joined.isEmpty) {
    return TabletLobbyText.guideNeedsPlayers;
  }
  final shown = await open(
    context: context,
    roomCode: roomCode,
    tutorial: tutorial,
    players: joined,
  );
  return shown ? null : TabletLobbyText.guideFailed;
}

/// 한 명이라도 현재 버전을 완료하지 않았으면 true입니다. 응답이 늦은
/// 휴대폰은 미완료로 봅니다.
Future<bool> _needsTutorial(
  GameTutorialService service,
  String gameId,
  List<String> uids,
) async {
  bool? decide(TutorialSnapshot snapshot) =>
      tutorialNeedDecision(snapshot: snapshot, gameId: gameId, uids: uids);

  final first = decide(await service.read());
  if (first != null) return first;
  try {
    final snapshot = await service
        .watch()
        .firstWhere((snapshot) => decide(snapshot) != null)
        .timeout(_completionWait);
    return decide(snapshot) ?? true;
  } on TimeoutException {
    return true;
  }
}

@visibleForTesting
bool? tutorialNeedDecision({
  required TutorialSnapshot snapshot,
  required String gameId,
  required List<String> uids,
}) {
  var allReported = true;
  for (final uid in uids) {
    final entry = snapshot.entries[uid];
    if (entry == null || entry.gameId != gameId) {
      allReported = false;
      continue;
    }
    // RTDB 필드명은 이전 앱과 Rules 호환을 위해 seen을 유지합니다.
    if (!entry.seen) return true;
  }
  return allReported ? false : null;
}
