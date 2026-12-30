import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';

/// 게임이 열리기까지의 단계입니다. 막대는 [target]까지 천천히 찹니다.
enum GameStartStage {
  /// 서버에 시작을 요청하고 기다립니다.
  asking(.45),

  /// 게임 화면을 열고 첫 상태를 받습니다.
  opening(.7),

  /// 상태를 받았고, 서버가 모두 준비됐는지 확인합니다.
  checking(.9),
  ready(1),
  failed(.7);

  const GameStartStage(this.target);

  final double target;
}

/// 시작 화면에 그릴 한 사람의 자리입니다.
@immutable
class GameStartSeat {
  const GameStartSeat({required this.player, required this.center});

  final PlayerLayoutPlayer player;

  /// 화면 왼쪽 위에서 잰 캐릭터 가운데입니다.
  final Offset center;
}

/// 게임 화면이 준비될 때까지 [loading]으로 덮고, 준비되면 걷어 냅니다.
///
/// 모든 게임의 태블릿·휴대폰 화면을 이 위젯 하나로 감쌉니다. 준비가 끝났는지는
/// 게임이 이미 보고하는 [GameRecoverySession]으로 판단하므로 게임마다 따로 할 일이
/// 없습니다. 서버는 태블릿이 준비를 보고할 때까지 시간을 멈춰 두고, 그 순간 이 화면도
/// 걷힙니다.
class GameStartGate extends StatefulWidget {
  const GameStartGate({
    super.key,
    required this.session,
    required this.loading,
    required this.limit,
    required this.child,
    this.showsFailure = false,
  });

  final GameRecoverySession session;
  final Widget Function(BuildContext context, GameStartStage stage) loading;
  final Duration limit;

  /// true면 실패도 이 화면에서 보여 줍니다. false면 바로 걷어, 게임 화면의 안내와
  /// 나가기 버튼을 쓰게 합니다.
  final bool showsFailure;
  final Widget child;

  @override
  State<GameStartGate> createState() => _GameStartGateState();
}

class _GameStartGateState extends State<GameStartGate> {
  GameStartStage _stage = GameStartStage.opening;
  bool _lifting = false;
  bool _gone = false;
  Timer? _lift;
  late final Timer _limit = Timer(widget.limit, _open);

  @override
  void initState() {
    super.initState();
    // 방의 세션은 지난 게임 값을 그대로 들고 있을 수 있어, 이 화면이 열린 뒤에 온
    // 알림부터 봅니다.
    widget.session.addListener(_sync);
    _limit;
  }

  @override
  void dispose() {
    widget.session.removeListener(_sync);
    _lift?.cancel();
    _limit.cancel();
    super.dispose();
  }

  void _sync() {
    if (!mounted || _lifting || _stage == GameStartStage.ready) return;
    final session = widget.session;
    final recovery = session.publicValue?['recovery'];
    final paused = recovery is Map && recovery['paused'] == true;
    final starting = paused && recovery['purpose'] == 'initialReadiness';
    // 이미 멈춘 게임에 돌아온 때는 게임 화면의 중단 안내를 보여 줘야 합니다.
    if (paused && !starting) return _open();
    if (session.recoveryError != null && !session.recoveryRetrying) {
      if (!widget.showsFailure) return _open();
      return _set(GameStartStage.failed);
    }
    if (session.localUsable && session.serverConfirmed && !starting) {
      _set(GameStartStage.ready);
      _limit.cancel();
      _lift = Timer(GameStartSpec.ready, _open);
      return;
    }
    _set(
      session.localUsable ? GameStartStage.checking : GameStartStage.opening,
    );
  }

  void _set(GameStartStage stage) {
    if (_stage != stage) setState(() => _stage = stage);
  }

  void _open() {
    if (!mounted || _lifting) return;
    _limit.cancel();
    setState(() => _lifting = true);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (!_gone)
        IgnorePointer(
          ignoring: _lifting,
          child: AnimatedOpacity(
            opacity: _lifting ? 0 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : GameStartSpec.lift,
            curve: Curves.easeOut,
            onEnd: () => setState(() => _gone = true),
            child: AbsorbPointer(
              absorbing: _stage != GameStartStage.failed,
              child: widget.loading(context, _stage),
            ),
          ),
        ),
    ],
  );
}
