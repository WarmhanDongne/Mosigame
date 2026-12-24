import 'dart:async';

import 'package:flutter/widgets.dart';

/// Only bounded, non-identifying parameters cross this app/package boundary.
/// The app owns consent, Firebase and delivery. Previews default to no collection.
enum MosigameAnalyticsEvent {
  appLaunch('app_launch'),
  sessionStart('session_start_custom'),
  sessionEnd('session_end_custom'),
  roomAttempt('room_attempt'),
  roomCreate('room_create'),
  roomJoin('room_join'),
  roomActionFailure('room_action_failure'),
  gameStart('game_start'),
  gameFinish('game_finish'),
  gameAbandon('game_abandon'),
  gameResult('game_result_view'),
  gameReplay('game_replay'),
  gameReplaySuccess('game_replay_success'),
  tutorialStart('tutorial_start'),
  tutorialComplete('tutorial_complete'),
  tutorialSkip('tutorial_skip'),
  rulebookOpen('rulebook_open');

  const MosigameAnalyticsEvent(this.name);
  final String name;
}

typedef UsageSink =
    Future<void> Function(
      MosigameAnalyticsEvent event, {
      Map<String, Object?> parameters,
      String? onceKey,
    });

abstract final class UsageTelemetry {
  static UsageSink? sink;

  /// 통계를 세는 게임입니다. 앱 등록 게임·서버 집계·운영페이지 이름표와 같아야
  /// 하며 `functions/test/usage-game-parity.test.mjs`가 네 곳을 비교합니다.
  static const games = {
    'final_call',
    'liars_poker',
    'russian_roulette',
    'eleven',
    'holdem',
    'mafia',
    'yut',
    'strategy_yut',
    'strategy_yut_edition',
  };

  /// 끝까지 한 판의 종료 사유입니다. 서버 `SETTLED_REASONS`와 같습니다.
  static const naturalReasons = {
    'winner',
    'draw',
    'citizenWin',
    'mafiaWin',
    'neutralWin',
  };
  static final _replaying = <String>{};

  static void emit(
    MosigameAnalyticsEvent event, {
    Map<String, Object?> parameters = const {},
    String? onceKey,
  }) {
    // Collection must never fail a game command, rendering or navigation.
    unawaited(() async {
      try {
        await sink?.call(event, parameters: parameters, onceKey: onceKey);
      } catch (_) {}
    }());
  }

  /// Called only by the controller device after accepting a public snapshot.
  /// Instance identity stays local and is used only for duplicate suppression.
  static void observeGame(Map value) {
    final game = value['gameType'];
    final instance = value['gameInstanceId'];
    if (!games.contains(game) || instance is! String || instance.isEmpty) {
      return;
    }
    final status = value['status'];
    if (status != 'playing' && status != 'finished') return;
    final parameters = <String, Object?>{'game_id': game};
    // Do not invent a start when reconnecting directly into an old result.
    if (status == 'playing') {
      final players = value['players'];
      emit(
        MosigameAnalyticsEvent.gameStart,
        onceKey: '$instance/start',
        parameters: {
          ...parameters,
          if (players is Map) 'player_count': players.length,
        },
      );
    } else {
      final reason = value['finishReason'];
      final natural =
          naturalReasons.contains(reason) ||
          (reason == null && value['winnerUid'] != null);
      // 윷놀이는 끝난 시각을 따로 적지 않아 마지막 갱신 시각을 씁니다.
      final start = value['startedAt'];
      final end = value['finishedAt'] ?? value['updatedAt'];
      emit(
        natural
            ? MosigameAnalyticsEvent.gameFinish
            : MosigameAnalyticsEvent.gameAbandon,
        onceKey: '$instance/end',
        parameters: {
          ...parameters,
          'reason': natural ? 'natural' : reason,
          if (start is num && end is num && end >= start)
            'duration_seconds': ((end - start) / 1000).round(),
        },
      );
    }
  }

  /// Result-screen selection and confirmed command success are distinct events.
  static Future<void> replay(
    String game,
    Future<bool> Function() action,
  ) async {
    if (!_replaying.add(game)) return;
    emit(MosigameAnalyticsEvent.gameReplay, parameters: {'game_id': game});
    try {
      if (await action()) {
        emit(
          MosigameAnalyticsEvent.gameReplaySuccess,
          parameters: {'game_id': game},
        );
      }
    } finally {
      _replaying.remove(game);
    }
  }
}

/// Emits after the real widget is mounted, once per presentation, not per build.
class UsageTelemetryView extends StatefulWidget {
  const UsageTelemetryView({
    super.key,
    required this.event,
    required this.gameId,
    required this.device,
    required this.child,
    this.onceKey,
  });

  /// 태블릿 결과 화면입니다. [instance]는 한 판을 구분하는 값입니다.
  const UsageTelemetryView.result({
    super.key,
    required this.gameId,
    required Object? instance,
    required this.child,
  }) : event = MosigameAnalyticsEvent.gameResult,
       device = 'tablet',
       onceKey = instance == null ? null : '$gameId/$instance/result';

  /// 룰북 열람입니다. 열 때마다 셉니다.
  const UsageTelemetryView.rulebook({
    super.key,
    required this.gameId,
    required this.device,
    required this.child,
  }) : event = MosigameAnalyticsEvent.rulebookOpen,
       onceKey = null;

  final MosigameAnalyticsEvent event;
  final String gameId, device;
  final String? onceKey;
  final Widget child;
  @override
  State<UsageTelemetryView> createState() => _UsageTelemetryViewState();
}

class _UsageTelemetryViewState extends State<UsageTelemetryView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      UsageTelemetry.emit(
        widget.event,
        parameters: {'game_id': widget.gameId, 'device_role': widget.device},
        onceKey: widget.onceKey,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
