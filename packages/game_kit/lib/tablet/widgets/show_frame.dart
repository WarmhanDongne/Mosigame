// [show_frame.dart] 는 새 디자인 게임 태블릿 화면의 바깥 틀을 맡는 파일이다.
//
// - [Package] : 공용(무거운 13·마피아)
// - [Widget] : 끊김·재전송 안내, 배경음악, 효과음 준비, 시간 초과, 다시 하기·나가기를
//   한 번에 붙인 틀([ShowTabletFrame])
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/analytics/usage_telemetry.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/recovery/widgets/game_recovery_layer.dart';
import 'package:game_kit/session/game_play_session.dart';
import 'package:game_kit/session/game_play_values.dart';
import 'package:game_kit/session/game_turn_timeout.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/sound/game_background_music.dart';
import 'package:game_kit/sound/sound_effects.dart';
import 'package:game_kit/tablet/widgets/game_settings_dialog.dart';

/// 태블릿 화면에 넘기는 값입니다.
class ShowTabletScope {
  const ShowTabletScope({
    required this.session,
    required this.restart,
    required this.lobby,
    required this.settings,
  });

  final GamePlayState session;

  /// 같은 자리로 다시 시작합니다.
  final VoidCallback restart;

  /// 진행 중이면 게임을 끝내고, 로비로 나갑니다.
  final VoidCallback lobby;

  /// 설정 창입니다.
  final WidgetBuilder settings;
}

class ShowTabletFrame extends ConsumerStatefulWidget {
  const ShowTabletFrame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.provider,
    required this.background,
    required this.indicator,
    required this.sounds,
    required this.builder,
    this.music,
  });

  final GamePlayCommands commands;
  final String roomCode;
  final GameRoomContext provider;
  final Color background;
  final Color indicator;

  /// 첫 장면부터 늦지 않게 미리 준비할 효과음입니다.
  final List<String> sounds;

  /// 진행하는 동안 되풀이하는 배경음악입니다. 없으면 틀지 않습니다.
  final String? music;
  final Widget Function(BuildContext context, ShowTabletScope scope) builder;

  @override
  ConsumerState<ShowTabletFrame> createState() => _ShowTabletFrameState();
}

class _ShowTabletFrameState extends ConsumerState<ShowTabletFrame> {
  final _music = GameBackgroundMusic();
  late final _timeout = GameTurnTimeout(() => _controller.timeout());
  bool _reportedReady = false;
  bool _soundPrepared = false;

  late final _args = GamePlayArgs(
    commands: widget.commands,
    roomCode: widget.roomCode,
    uid: ref.read(gamePlayUidProvider),
    watchPrivate: false,
  );

  GamePlayController get _controller =>
      ref.read(gamePlaySessionProvider(_args).notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _music.attach(context);
    if (_soundPrepared) return;
    _soundPrepared = true;
    final sound = SoundEffects.of(context);
    if (sound == null) return;
    unawaited(
      sound
          .preloadEffects(
            widget.sounds,
            solo: true,
            scope: widget.commands.gameId,
          )
          .catchError((Object error) {
            // 소리는 보조 기능이라 준비하지 못해도 게임을 막지 않습니다.
            debugPrint('효과음을 준비하지 못했습니다: $error');
          }),
    );
  }

  @override
  void dispose() {
    _music.dispose();
    _timeout.cancel();
    super.dispose();
  }

  Future<void> _lobby({required bool finished}) async {
    if (!finished && !await _controller.endGame()) return;
    if (mounted) exitGameRoute(context);
  }

  void _restart() => unawaited(
    UsageTelemetry.replay(widget.commands.gameId, _controller.restart),
  );

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(gamePlaySessionProvider(_args));
    final controller = _controller;
    if (!_reportedReady) {
      _reportedReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.reportScreenReady(assetsReady: true);
      });
    }
    final pub = session.publicState;
    final loaded = pub.isNotEmpty, finished = pub['status'] == 'finished';
    final paused = readMap(pub['recovery'])['paused'] == true;
    final live = loaded && !finished && !paused;
    if (widget.music case final music?) {
      live ? _music.start(music) : _music.stop();
    }
    _timeout.sync(
      '${pub['startedAt']}:${pub['round']}:${pub['phase']}:${pub['turnUid']}',
      live ? readInt(pub['turnDeadlineAt']) : 0,
    );
    void lobby() => unawaited(_lobby(finished: finished));
    return Scaffold(
      backgroundColor: widget.background,
      body: GameRecoveryLayer(
        session: controller.recoverySession,
        request: GameRequestRecovery(
          message: session.errorMessage,
          onRetry: () => unawaited(controller.retryLastCommand()),
        ),
        interruption: GameInterruptionRecovery(
          state: controller.interruption,
          currentUid: _args.uid,
          presentation: GameInterruptionPresentation.tabletController,
          isSubmitting: session.commandInFlight,
          failureMessage: session.errorMessage,
          onContinue: controller.excludeInterruptedPlayerAndContinue,
          onWaitMore: controller.waitMoreForInterruptedPlayer,
          onFinishNow: controller.endGame,
          onExpired: controller.expireInterruption,
        ),
        child: loaded
            ? widget.builder(
                context,
                ShowTabletScope(
                  session: session,
                  restart: _restart,
                  lobby: lobby,
                  settings: (_) => TabletGameSettingsDialog(
                    provider: widget.provider,
                    onRestartGame: _restart,
                    onEndGame: lobby,
                  ),
                ),
              )
            : Center(child: CircularProgressIndicator(color: widget.indicator)),
      ),
    );
  }
}
