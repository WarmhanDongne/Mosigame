// 휴대폰 세션 수명·타일 선택·제출·예비 시간 초과를 맡는 내부 구현입니다.
// board와 같은 Dart library의 part로 유지해 private 상태를 외부에 노출하지 않습니다.
part of '../phone_board.dart';

class _ElevenPhoneGameState extends ConsumerState<ElevenPhoneGame> {
  late final ElevenService _service = widget.service ?? ElevenService();
  ElevenSessionArgs? _args;
  ProviderSubscription<ElevenGameState>? _subscription;
  String? _initializationError;

  /// 로컬 선택(P03 미리 선택 포함). 서버에는 제출할 때만 보냅니다.
  int? _selected;

  /// 제출 응답이 성공한 라운드입니다.
  int? _submittedRound;
  bool _submitting = false;
  bool _reportedReady = false;
  bool _closingScheduled = false;
  bool _leaving = false;
  bool _exitModalOpen = false;
  (int, int?)? _previousRound;
  Timer? _revealTimer;
  Timer? _autoHoldTimer;
  int? _autoHoldRound;
  bool _autoHoldElapsed = false;
  String? _previousPhase;
  bool _gameEndRevealed = true;

  /// 뽑기 공개 직후 태블릿이 카드를 뒤집기 전까지 결과를 숨긴다(재접속 때는 바로 보임).
  bool _drawResultRevealed = true;
  Timer? _timeoutTimer;
  (int, String)? _timeoutKey;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseBackend.auth.currentUser?.uid;
    if (uid == null) {
      _initializationError = GameFlowCopy.authenticationRequired;
      return;
    }
    final args = ElevenSessionArgs(
      roomCode: widget.roomCode,
      uid: uid,
      service: _service,
      isController: false,
    );
    _args = args;
    _subscription = ref.listenManual(
      elevenSessionProvider(args),
      (_, next) => _handleState(next),
    );
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _revealTimer?.cancel();
    _autoHoldTimer?.cancel();
    _subscription?.close();
    super.dispose();
  }

  ElevenController get _controller =>
      ref.read(elevenSessionProvider(_args!).notifier);

  void _handleState(ElevenGameState game) {
    if (!mounted) return;
    final uid = _args!.uid;
    final stage = resolveElevenPhoneStage(
      game,
      uid: uid,
      locallySubmittedRound: _submittedRound,
    );
    // 승부 없이 끝나면 결과 화면에 머무르지 않고 게임 라우트를 닫습니다.
    if (stage == ElevenPhoneStage.closing) {
      if (!_closingScheduled && !_leaving) {
        _closingScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) exitGameRoute(context);
        });
      }
      return;
    }
    _closingScheduled = false;
    final phase = game.public.phase;
    final auto = game.private.submissionFor(game.public.round)?.auto == true;
    if (auto && _autoHoldRound != game.public.round) {
      _autoHoldTimer?.cancel();
      _autoHoldRound = game.public.round;
      _autoHoldElapsed =
          _previousPhase == null || MediaQuery.disableAnimationsOf(context);
      if (!_autoHoldElapsed) {
        _autoHoldTimer = Timer(ElevenRoomMotion.autoNote, () {
          if (mounted) setState(() => _autoHoldElapsed = true);
        });
      }
    } else if (!auto && _autoHoldRound != null) {
      _autoHoldTimer?.cancel();
      _autoHoldRound = null;
      _autoHoldElapsed = false;
    }
    if (!game.loading && phase != _previousPhase) {
      final previous = _previousPhase;
      _previousPhase = phase;
      _revealTimer?.cancel();
      _gameEndRevealed = true;
      _drawResultRevealed = true;
      // 태블릿에서 공개되기 전에 휴대폰이 먼저 결과를 말하지 않는다.
      // 동작 줄이기는 이 휴대폰만의 설정이라 태블릿은 연출 중일 수 있으므로 똑같이 기다린다.
      // 이미 끝난 판에 다시 들어온 때만 바로 보여 준다.
      final still = MediaQuery.disableAnimationsOf(context);
      if (phase == 'drawReveal') {
        _drawResultRevealed = false;
        _revealTimer = Timer(
          ElevenDeskMotion.time(ElevenRoomMotion.drawResultAt),
          () {
            if (mounted) setState(() => _drawResultRevealed = true);
          },
        );
      } else if (previous != null && game.public.isFinished) {
        _gameEndRevealed = false;
        _revealTimer = Timer(
          ElevenDeskMotion.time(
            // 움직임이 없으면 점수 굴림 없이 바로 승패가 나오므로 공개까지 기다린다.
            still ? ElevenRoomMotion.endReveal : ElevenRoomMotion.endRollAt,
          ),
          () {
            if (mounted) setState(() => _gameEndRevealed = true);
          },
        );
      }
    }
    final round = (game.public.round, game.public.startedAt);
    if (_previousRound != round) {
      _previousRound = round;
      _submittedRound = null;
      _selected = null;
    }
    // 미리 고른 타일은 후공 차례가 와도 유지합니다. 이미 쓴 타일이면 지웁니다.
    if (_selected != null && !game.private.tiles.contains(_selected)) {
      _selected = null;
    }
    _armBackupTimeout(game);
  }

  /// 두 휴대폰은 태블릿의 예비로 시간 초과를 보냅니다(계약 5절).
  /// 태블릿이 먼저 처리하면 서버가 `ignored`로 돌려줍니다.
  void _armBackupTimeout(ElevenGameState game) {
    final pub = game.public;
    final deadline = pub.turnDeadlineAt;
    final active =
        !pub.isFinished &&
        deadline != null &&
        (pub.phase == 'firstSubmit' || pub.phase == 'secondSubmit');
    final key = active ? (pub.round, pub.phase) : null;
    if (key == _timeoutKey) return;
    _timeoutTimer?.cancel();
    _timeoutKey = key;
    if (key == null) return;
    final wait =
        ServerClock.remainingUntil(deadline!) + ElevenTiming.playerTimeoutGrace;
    _timeoutTimer = Timer(wait, () {
      if (!mounted || _timeoutKey != key) return;
      unawaited(_controller.sendTimeout(round: key.$1, phase: key.$2));
    });
  }

  Future<void> _submit(ElevenGameState game, ElevenPhoneStage stage) async {
    final value =
        _selected ??
        (game.private.tiles.length == 1 ? game.private.tiles.single : null);
    if (!stage.canSubmit || value == null || _submitting) return;
    final round = game.public.round;
    setState(() => _submitting = true);
    final ok = await _controller.submitTile(round: round, value: value);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      // 서버 거절이면 완료 표시를 하지 않습니다(계약 5절 응답).
      if (ok && game.public.round == round) _submittedRound = round;
    });
  }

  Future<void> _leaveRoom() async {
    if (_leaving || _exitModalOpen) return;
    _exitModalOpen = true;
    final args = _args;
    final characterId = args == null
        ? null
        : ref
              .read(elevenSessionProvider(args))
              .public
              .players[args.uid]
              ?.characterId;
    final leave = await SharedPhoneExitModal.show(
      context,
      doorImage: const Icon(
        Icons.logout_rounded,
        size: 96,
        color: ElevenColors.ink,
      ),
      characterId: characterId,
      surfaceColor: ElevenColors.background,
      primaryColor: ElevenColors.blackTile,
      titleColor: ElevenColors.ink,
      descriptionColor: ElevenColors.ink,
      showSurface: false,
    );
    _exitModalOpen = false;
    if (leave != true || !mounted) return;
    _leaving = true;
    final left = await widget.onExitRoom();
    if (!mounted) return;
    if (left) {
      Navigator.of(context).pop(true);
      return;
    }
    _leaving = false;
    showLeaveFailureNotice(context, widget.provider);
  }

  /// 규칙(?) 버튼: 게임 화면 위에 공통 규칙 요약판(룰북 B안)을 엽니다.
  /// 예전 마크다운 룰북([ElevenScreenCopy.rulebookMarkdown])은 남겨 둡니다.
  void _showRules() {
    // 844×390 판이 화면에 맞춰 줄어든 상태에서 ? 버튼(왼쪽 708, 위 14, 52×52)
    // 가운데를 원형으로 펼쳐지는 시작점으로 씁니다.
    final screen = MediaQuery.sizeOf(context);
    final scale = math.min(screen.width / 844, screen.height / 390);
    final origin = Offset(
      (screen.width - 844 * scale) / 2 + 734 * scale,
      (screen.height - 390 * scale) / 2 + 40 * scale,
    );
    showPhoneRippleDialog<void>(
      context: context,
      origin: origin,
      barrierColor: elevenRuleBarrier,
      builder: (_) => const UsageTelemetryView.rulebook(
        gameId: 'eleven',
        device: 'phone',
        child: ElevenPhoneRuleSummary(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = _initializationError;
    if (error != null || _args == null) {
      return Scaffold(
        backgroundColor: MosiColorTheme.of(
          context,
        ).pick(MosiColorRole.darkSurface, ElevenNoirColors.table),
        body: Center(
          child: Text(
            error ?? GameFlowCopy.gameOpenFailed,
            style: ElevenNoirText.topBar(
              color: MosiColorTheme.of(
                context,
              ).pick(MosiColorRole.surface, ElevenNoirColors.cream),
            ),
          ),
        ),
      );
    }
    final game = ref.watch(elevenSessionProvider(_args!));
    final controller = _controller;
    if (!_reportedReady) {
      _reportedReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.reportScreenReady(assetsReady: true);
      });
    }
    final uid = _args!.uid;
    final stage = resolveElevenPhoneStage(
      game,
      uid: uid,
      locallySubmittedRound: _submittedRound,
    );
    final screen = resolveElevenPhoneScreen(
      game,
      uid: uid,
      locallySubmittedRound: _submittedRound,
      autoHoldElapsed: _autoHoldElapsed,
      gameEndRevealed: _gameEndRevealed,
      drawResultRevealed: _drawResultRevealed,
    );
    return Scaffold(
      backgroundColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.darkSurface, ElevenRoomColors.wall),
      body: GameRecoveryLayer(
        session: controller.recoverySession,
        onExit: () => unawaited(_leaveRoom()),
        interruption: GameInterruptionRecovery(
          state: game.interruption,
          currentUid: uid,
          isSubmitting: game.commandInFlight,
          failureMessage: game.errorMessage,
          onExpired: controller.expireInterruption,
        ),
        child: ElevenPhoneNoirView(
          game: game,
          uid: uid,
          screen: screen,
          stage: stage,
          selected: _selected,
          submitting: _submitting,
          onSelect: (value) => setState(() => _selected = value),
          onSubmit: () => unawaited(_submit(game, stage)),
          onExit: () => unawaited(_leaveRoom()),
          onRules: _showRules,
        ),
      ),
    );
  }
}
