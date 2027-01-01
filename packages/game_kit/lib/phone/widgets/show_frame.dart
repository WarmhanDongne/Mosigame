// [show_frame.dart] 는 새 디자인 게임 휴대폰 화면의 바깥 틀을 맡는 파일이다.
//
// - [Package] : 공용(무거운 13·마피아)
// - [Widget] : 진입 연출, 끊김·재전송 안내, 나가기, 준비 보고를 한 번에 붙인 틀([ShowPhoneFrame])
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/phone/animations/game_entry_unroll.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/recovery/widgets/game_recovery_layer.dart';
import 'package:game_kit/session/game_play_session.dart';

/// 휴대폰 화면에 넘기는 값입니다.
class ShowPhoneScope {
  const ShowPhoneScope({
    required this.uid,
    required this.session,
    required this.send,
    required this.exit,
  });

  final String uid;
  final GamePlayState session;

  /// 명령을 보냅니다. 보내는 중에 다시 부르면 무시하고, 실패하면 false입니다.
  final Future<bool> Function(String command, [Map<String, Object?> data]) send;

  /// 나가기 확인을 엽니다. 좌표는 누른 버튼의 가운데입니다.
  final void Function(Offset origin, String? characterId) exit;

  /// 명령을 보내는 중이거나 게임이 멈춰 있어 누를 수 없는지입니다.
  bool get busy =>
      session.commandInFlight ||
      (session.publicState['recovery'] is Map &&
          (session.publicState['recovery'] as Map)['paused'] == true);
}

class ShowPhoneFrame extends ConsumerStatefulWidget {
  const ShowPhoneFrame({
    super.key,
    required this.commands,
    required this.roomCode,
    required this.onExitRoom,
    required this.background,
    required this.indicator,
    required this.builder,
  });

  final GamePlayCommands commands;
  final String roomCode;
  final Future<bool> Function() onExitRoom;
  final Color background;

  /// 첫 상태를 기다리는 표시의 색입니다.
  final Color indicator;

  /// 첫 상태를 받은 뒤에만 부릅니다. 그 전에는 기다리는 표시를 보여 줍니다.
  final Widget Function(BuildContext context, ShowPhoneScope scope) builder;

  @override
  ConsumerState<ShowPhoneFrame> createState() => _ShowPhoneFrameState();
}

class _ShowPhoneFrameState extends ConsumerState<ShowPhoneFrame> {
  bool _reportedReady = false;
  bool _exitOpen = false;

  late final _args = GamePlayArgs(
    commands: widget.commands,
    roomCode: widget.roomCode,
    uid: ref.read(gamePlayUidProvider),
    watchPrivate: true,
  );

  GamePlayController get _controller =>
      ref.read(gamePlaySessionProvider(_args).notifier);

  Future<bool> _send(String command, [Map<String, Object?> data = const {}]) =>
      _controller.send(command, data);

  Future<void> _exit(Offset origin, String? characterId) async {
    if (_exitOpen) return;
    _exitOpen = true;
    final leave = await SharedPhoneExitModal.show(
      context,
      characterId: characterId,
      roomCode: widget.roomCode,
    );
    if (leave == true && mounted && await widget.onExitRoom() && mounted) {
      Navigator.of(context).pop(true);
      return;
    }
    _exitOpen = false;
  }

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
    return GameEntryUnroll(
      child: Scaffold(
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
            isSubmitting: session.commandInFlight,
            failureMessage: session.errorMessage,
            onExpired: controller.expireInterruption,
          ),
          child: session.publicState.isEmpty
              ? Center(
                  child: CircularProgressIndicator(color: widget.indicator),
                )
              : widget.builder(
                  context,
                  ShowPhoneScope(
                    uid: _args.uid,
                    session: session,
                    send: _send,
                    exit: (origin, characterId) =>
                        unawaited(_exit(origin, characterId)),
                  ),
                ),
        ),
      ),
    );
  }
}
