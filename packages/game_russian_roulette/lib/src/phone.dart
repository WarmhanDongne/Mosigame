import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_kit/core/time/server_clock.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/phone/animations/game_entry_unroll.dart';
import 'package:game_kit/phone/widgets/exit_modal.dart';
import 'package:game_kit/recovery/widgets/game_recovery_layer.dart';
import 'package:game_russian_roulette/src/service.dart';
import 'package:game_russian_roulette/src/session.dart';
import 'package:game_russian_roulette/src/show_phone.dart';
import 'package:game_russian_roulette/src/show_tokens.dart';
import 'package:game_russian_roulette/src/theme.dart';
import 'package:game_russian_roulette/src/timing.dart';
import 'package:game_russian_roulette/src/view.dart';

class RussianRoulettePhoneScreen extends ConsumerStatefulWidget {
  const RussianRoulettePhoneScreen({
    super.key,
    required this.roomCode,
    required this.provider,
    required this.onExitRoom,
  });

  final String roomCode;
  final GameRoomContext provider;
  final Future<bool> Function() onExitRoom;

  @override
  ConsumerState<RussianRoulettePhoneScreen> createState() =>
      _RussianRoulettePhoneScreenState();
}

class _RussianRoulettePhoneScreenState
    extends ConsumerState<RussianRoulettePhoneScreen>
    with SingleTickerProviderStateMixin {
  final _service = RussianRouletteService();
  bool _reportedReady = false;
  bool _leaving = false;

  // 공개·회전 단계 안의 진행은 태블릿과 같은 간격으로 이 기기에서 셉니다.
  late final Ticker _ticker = createTicker(_onTick);
  String _phaseKey = '';
  int _phaseStartedAt = 0;
  bool _animating = false;

  // 누르는 즉시 '선택함'을 보여 주려고 서버 확인 전 고른 행동을 잠깐 들고 있습니다.
  // 전송이 실패하면 비우고, 다음 턴이 되면 버립니다.
  RouletteAction? _pending;

  /// 고른 게임과 턴입니다('시작 시각:턴'). 다시 시작한 게임의 1턴과 섞이지 않게 합니다.
  String _pendingTurn = '';

  String get _uid => ref.read(russianRouletteUidProvider);
  RussianRouletteSessionArgs get _args => RussianRouletteSessionArgs(
    roomCode: widget.roomCode,
    uid: _uid,
    watchPrivate: true,
  );

  int get _nowMs => DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration _) {
    if (mounted && _animating) setState(() {});
  }

  int _elapsedMs(RussianRouletteView game) {
    final key = '${game.status}:${game.phase}:${game.round}';
    if (key != _phaseKey) {
      _phaseKey = key;
      // 서버의 단계 시작 시각에 맞춰 태블릿·다른 휴대폰과 같은 장면을 보여 줍니다.
      _phaseStartedAt = rouletteLocalPhaseStart(
        localNow: _nowMs,
        serverNow: ServerClock.hasSynced ? ServerClock.nowMillis() : null,
        phaseStartedAt: game.phaseStartedAt,
      );
    }
    final elapsed = _nowMs - _phaseStartedAt;
    _animating = switch (game.phase) {
      'revealing' =>
        elapsed <
            RussianRouletteTiming.revealing(game.aliveCount).inMilliseconds,
      'rotating' =>
        elapsed < RussianRouletteTiming.rotating(game.spinCount).inMilliseconds,
      // 발포 직전 1인칭 장면은 서버가 결과를 낼 때까지 계속 숨 쉬듯 움직입니다.
      'firing' => true,
      'outcome' => elapsed < 600,
      _ => false,
    };
    return elapsed;
  }

  Future<void> _choose(RouletteAction action, String turn) async {
    if (_pending != null && _pendingTurn == turn) return;
    setState(() {
      _pending = action;
      _pendingTurn = turn;
    });
    final ok = await ref
        .read(russianRouletteSessionProvider(_args).notifier)
        .execute(
          () => _service.command.submitAction(widget.roomCode, action.name),
        );
    if (!ok && mounted && _pendingTurn == turn) {
      setState(() => _pending = null);
    }
  }

  Future<void> _requestExit(Offset origin, String? characterId) async {
    if (_leaving) return;
    final leave = await SharedPhoneExitModal.show(
      context,
      origin: origin,
      doorImage: const Icon(Icons.door_front_door_outlined, size: 92),
      characterId: characterId,
      imageHeight: 130,
      maxWidth: 340,
      surfaceColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.surface, RouletteColors.paper),
      primaryColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.primary, RouletteColors.red),
      titleColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.text, RouletteColors.ink),
      descriptionColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.textMuted, RouletteColors.muted),
    );
    if (leave != true || !mounted) return;
    setState(() => _leaving = true);
    final left = await widget.onExitRoom();
    if (!mounted) return;
    if (left) Navigator.of(context).pop(true);
    setState(() => _leaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(russianRouletteSessionProvider(_args));
    final controller = ref.read(russianRouletteSessionProvider(_args).notifier);
    if (!_reportedReady) {
      _reportedReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(russianRouletteSessionProvider(_args).notifier)
              .reportScreenReady(assetsReady: true);
        }
      });
    }
    final game = RussianRouletteView.fromPublic(session.publicState);
    final me = game.players[_uid];
    final submitted = session.privateState['choiceSubmitted'] == true;
    final myAction = actionFromWire(session.privateState['action']);
    final elapsed = _elapsedMs(game);
    final pending = _pendingTurn == _turnId(game) ? _pending : null;
    return GameEntryUnroll(
      child: Scaffold(
        backgroundColor: RouletteShowColors.phoneBase,
        body: GameRecoveryLayer(
          session: controller.recoverySession,
          request: GameRequestRecovery(
            message: session.errorMessage,
            onRetry: () => unawaited(controller.retryLastCommand()),
          ),
          interruption: GameInterruptionRecovery(
            state: controller.interruption,
            currentUid: _uid,
            isSubmitting: session.commandInFlight,
            failureMessage: session.errorMessage,
            onExpired: controller.expireInterruption,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: game.loaded
                    ? RouletteShowPhone(
                        game: game,
                        meUid: _uid,
                        elapsedMs: elapsed,
                        submitted: submitted || pending != null,
                        action: myAction ?? pending,
                        busy: session.commandInFlight || game.paused,
                        onChoose: (action) => _choose(action, _turnId(game)),
                        onExit: game.finished
                            ? null
                            : (origin) => _requestExit(origin, me?.characterId),
                      )
                    : const Center(
                        child: CircularProgressIndicator(
                          color: RouletteShowColors.red,
                        ),
                      ),
              ),
              // 총에 맞은 사람의 휴대폰은 발포 순간 화면 전체가 하얗게 번쩍입니다.
              if (_shotFlash(game, elapsed) > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: RouletteShowColors.flash.withValues(
                        alpha: _shotFlash(game, elapsed),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 게임(시작 시각)과 턴을 함께 묶은 식별자입니다.
  static String _turnId(RussianRouletteView game) =>
      '${game.startedAt}:${game.round}';

  /// 발포 섬광: 0.08초 만에 켜졌다가 0.3초 동안 꺼집니다.
  double _shotFlash(RussianRouletteView game, int elapsed) {
    final hitMe =
        game.phase == 'outcome' &&
        (game.targetUid == _uid || game.eliminatedUid == _uid);
    if (!hitMe || elapsed < 0) return 0;
    if (elapsed < 84) return elapsed / 84;
    if (elapsed < 378) return 1 - (elapsed - 84) / 294;
    return 0;
  }
}
