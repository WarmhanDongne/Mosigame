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
  static const games = {'final_call', 'liars_poker', 'russian_roulette'};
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
          reason == 'winner' ||
          reason == 'draw' ||
          (reason == null && value['winnerUid'] != null);
      final start = value['startedAt'], end = value['finishedAt'];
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
