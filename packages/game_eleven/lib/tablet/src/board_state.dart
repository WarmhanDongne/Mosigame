// 태블릿 세션 수명·연출 타이머·진행 명령을 맡는 내부 구현입니다.
// board와 같은 Dart library의 part로 유지해 private 상태를 외부에 노출하지 않습니다.
part of '../tablet_board.dart';

class _ElevenTabletGameState extends ConsumerState<ElevenTabletGame>
    with SingleTickerProviderStateMixin {
  late final ElevenService _service = widget.service ?? ElevenService();
  ElevenSessionArgs? _args;
  ProviderSubscription<ElevenGameState>? _subscription;
  String? _initializationError;
  bool _reportedReady = false;

  /// 공개·결과 연출이 끝난 뒤 보내는 `complete_phase`.
  final GameProgressCommand _phaseCommand = GameProgressCommand();

  /// 마감 뒤 보내는 `timeout_turn`(태블릿이 주 호출).
  final GameProgressCommand _timeoutCommand = GameProgressCommand();
  late final ElevenTabletPhaseClock _phaseClock = ElevenTabletPhaseClock(
    _phaseCommand,
  );
  Timer? _timeoutTimer;
  Object? _timeoutKey;

  Timer? _closingTimer;

  /// HOME·설정 종료가 서버 응답을 기다리는 중인지입니다(중복 호출 방지).
  bool _endingGame = false;

  /// 결과 화면에서 다시하기를 눌러 새 판을 기다리는 중인지입니다.
  bool _leaving = false;

  /// 상판 장면 재생기입니다. 서버 상태를 장면으로 줄 세우고 [_ticker]가 시간을 흘립니다.
  late final ElevenDeskShow _show = ElevenDeskShow()..onCue = _playCue;
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  bool _seenSnapshot = false;
  bool _reduceMotion = false;

  /// 판 내내 깔리는 배경음악입니다. 화면을 떠날 때 반드시 멈춥니다.
  final GameBackgroundMusic _backgroundMusic = GameBackgroundMusic();

  /// 인트로가 울린 뒤 배경음악을 시작하는 타이머입니다.
  Timer? _backgroundStartTimer;

  /// 마감 5초 전 초읽기입니다. 차례가 먼저 끝나면 함께 멈춥니다.
  final CountdownTickCue _tickCue = CountdownTickCue(asset: ElevenSounds.timer);

  /// 이번 프레임이 너무 늦게 와 지나간 소리를 건너뛰는 중인지입니다.
  bool _lateFrame = false;

  /// 효과음 판정에 쓰는 직전 공개 상태입니다.
  ElevenPublicSnapshot? _soundSnapshot;
  bool _soundsPreloaded = false;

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
      isController: true,
    );
    _args = args;
    _subscription = ref.listenManual(
      elevenSessionProvider(args),
      (_, next) => _handleState(next),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _ticker.stop();
      _show.finish();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      unawaited(_ticker.start());
    }
    // dispose에서는 context를 읽을 수 없으므로 미리 붙잡아 둡니다.
    _backgroundMusic.attach(context);
    _tickCue.attach(context);
    if (_soundsPreloaded) return;
    _soundsPreloaded = true;
    final sound = SoundEffects.of(context);
    if (sound == null) return;
    unawaited(
      sound
          .preloadEffects(
            ElevenSounds.preloadTargets,
            solo: true,
            scope: ElevenSounds.preloadScope,
          )
          .catchError((Object error) {
            debugPrint('ELEVEN 효과음을 준비하지 못했습니다: $error');
          }),
    );
  }

  @override
  void dispose() {
    _backgroundStartTimer?.cancel();
    _backgroundMusic.dispose();
    _tickCue.stop();
    _timeoutTimer?.cancel();
    _closingTimer?.cancel();
    _ticker.dispose();
    _show.dispose();
    _phaseClock.dispose();
    _timeoutCommand.dispose();
    _subscription?.close();
    super.dispose();
  }

  ElevenController get _controller =>
      ref.read(elevenSessionProvider(_args!).notifier);

  ElevenGameState get _game => ref.read(elevenSessionProvider(_args!));

  void _handleState(ElevenGameState game) {
    if (!mounted) return;
    final stage = resolveElevenTabletStage(game);
    // 승부 없이 끝나면(퇴장·수동 종료·인원 부족) 안내 뒤 게임 화면을 닫고
    // 기존 방으로 돌아갑니다(노션 기기별 UX '종료 후', D13). 정상 승부 결과는 유지합니다.
    if (stage == ElevenTabletStage.closing) {
      _closingTimer ??= Timer(ElevenTiming.closingRouteDelay, () {
        if (mounted) exitGameRoute(context);
      });
    } else {
      _closingTimer?.cancel();
      _closingTimer = null;
    }
    if (!game.isFinished) _leaving = false;
    _syncShow(game, stage);
    _armPhaseCompletion(game, stage);
    _armTimeout(game, stage);
    _playSoundCues(game, stage);
    _syncBackgroundMusic(stage);
    _tickCue.schedule(stage.hasDeadline ? game.public.turnDeadlineAt : null);
  }

  // ---------------------------------------------------------------------------
  // 소리 (태블릿만 냄)
  // ---------------------------------------------------------------------------
  void _playSoundCues(ElevenGameState game, ElevenTabletStage stage) {
    if (game.loading) return;
    final cues = resolveElevenTabletSoundCues(
      previous: _soundSnapshot,
      next: game.public,
      stage: stage,
      justStarted: ElevenTiming.justStarted(game.public.startedAt),
    );
    _soundSnapshot = game.public;
    for (final cue in cues) {
      switch (cue) {
        case ElevenTabletSoundCue.intro:
          _playSound(ElevenSounds.intro);
          // 새 판(다시 하기 포함)은 인트로 뒤에 곡을 처음부터 깝니다.
          _backgroundMusic.stop();
          _backgroundStartTimer?.cancel();
          _backgroundStartTimer = Timer(ElevenSounds.backgroundAfterIntro, () {
            _backgroundStartTimer = null;
            if (mounted) _syncBackgroundMusic(resolveElevenTabletStage(_game));
          });
        case ElevenTabletSoundCue.place:
          // 연출이 있으면 카드가 실제로 놓이는 순간([_playCue])에 냅니다.
          if (!_show.playing) _playSound(ElevenSounds.cardPlace);
      }
    }
  }

  /// 연출 안의 소리는 장면이 그 순간을 지날 때 알려 줍니다.
  void _playCue(ElevenDeskCue cue) {
    if (!_lateFrame) _playSound(elevenDeskCueSound(cue));
  }

  void _syncBackgroundMusic(ElevenTabletStage stage) {
    switch (stage) {
      case ElevenTabletStage.connecting:
        return;
      case ElevenTabletStage.closing:
        _backgroundStartTimer?.cancel();
        _backgroundStartTimer = null;
        _backgroundMusic.stop();
      case ElevenTabletStage.result:
        _backgroundStartTimer?.cancel();
        _backgroundStartTimer = null;
        _backgroundMusic.fadeOut();
      case ElevenTabletStage.firstDrawPick ||
          ElevenTabletStage.firstDrawReveal ||
          ElevenTabletStage.firstSubmit ||
          ElevenTabletStage.secondSubmit ||
          ElevenTabletStage.roundResult:
        // 인트로가 울리는 중이면 타이머가 곡을 시작합니다. 재접속처럼 인트로 없이
        // 진행 중인 판에 들어오면 바로 깝니다. 이미 재생 중이면 start는 무시됩니다.
        if (_backgroundStartTimer != null) return;
        _backgroundMusic.start(ElevenSounds.background);
    }
  }

  void _playSound(String asset) {
    if (mounted) SoundEffects.play(context, asset);
  }

  // ---------------------------------------------------------------------------
  // 연출 완료 → complete_phase
  // ---------------------------------------------------------------------------
  void _armPhaseCompletion(ElevenGameState game, ElevenTabletStage stage) {
    final revision = game.public.revision;
    _phaseClock.arm(
      game,
      stage,
      wait: _show.playing ? _show.remaining : ElevenDeskMotion.stillHold,
      isCurrent: () =>
          mounted &&
          _game.public.revision == revision &&
          resolveElevenTabletStage(_game).completesPhase,
      send: _controller.sendCompletePhase,
      onFired: () {
        if (mounted) setState(() {});
      },
    );
  }

  // ---------------------------------------------------------------------------
  // 마감 → timeout_turn (주 호출, 마감 약 1초 뒤)
  // ---------------------------------------------------------------------------
  void _armTimeout(ElevenGameState game, ElevenTabletStage stage) {
    final pub = game.public;
    final deadline = pub.turnDeadlineAt;
    final key = stage.hasDeadline && deadline != null
        ? (pub.startedAt, pub.round, pub.phase)
        : null;
    if (key == _timeoutKey) return;
    _timeoutKey = key;
    _timeoutTimer?.cancel();
    _timeoutCommand.cancel();
    if (key == null) return;
    final round = pub.round;
    final phase = pub.phase;
    bool isCurrent() =>
        mounted &&
        !_game.isFinished &&
        _game.public.round == round &&
        _game.public.phase == phase;
    final wait =
        ServerClock.remainingUntil(deadline!) +
        ElevenTiming.controllerTimeoutGrace;
    _timeoutTimer = Timer(wait, () {
      if (!isCurrent()) return;
      _timeoutCommand.run(
        key: key,
        isCurrent: isCurrent,
        send: () => _controller.sendTimeout(round: round, phase: phase),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // 상판 장면
  // ---------------------------------------------------------------------------
  void _syncShow(ElevenGameState game, ElevenTabletStage stage) {
    if (game.loading || stage == ElevenTabletStage.closing) return;
    // 처음 받은 상태는 보통 이미 진행 중인 판이라 연출을 건너뛴다. 단, 아직 아무도 뽑지
    // 않은 첫 선공 뽑기는 막 시작한 판이므로 시작 인트로와 카드 깔기를 보여 준다.
    final freshDraw =
        ElevenTiming.justStarted(game.public.startedAt) &&
        stage == ElevenTabletStage.firstDrawPick &&
        (game.public.draw?.picks.isEmpty ?? true);
    final animate = !_reduceMotion && (_seenSnapshot || freshDraw);
    _seenSnapshot = true;
    _show.sync(game, animate: animate);
  }

  void _onTick(Duration elapsed) {
    final step = elapsed - _lastTick;
    _lastTick = elapsed;
    _lateFrame = step > ElevenSounds.lateLimit;
    _show.advance(step.inMicroseconds / Duration.microsecondsPerSecond);
  }

  void _retryProgress() {
    if (_phaseCommand.needsRetry) _phaseCommand.retry();
    if (_timeoutCommand.needsRetry) _timeoutCommand.retry();
    if (_game.errorMessage != null) {
      unawaited(_controller.retryLastCommand());
    }
  }

  Future<void> _openSettings() async {
    await showElevenTabletSettings(
      context,
      provider: widget.provider,
      onRestartGame: () => unawaited(_controller.restartGame()),
      onEndGame: () => unawaited(_endAndExit()),
    );
  }

  /// 결과 화면 HOME과 설정의 '게임 종료'가 함께 쓰는 종료 흐름입니다.
  ///
  /// 이미 끝난 결과 화면이어도 서버에 종료를 보냅니다. 서버가 종료 사유를
  /// 수동 종료로 바꿔야 휴대폰도 결과 화면을 닫고 방으로 돌아갑니다. 서버
  /// 확정 뒤에는 [exitGameRoute]로 닫습니다. `maybePop()`은 맨 위 라우트
  /// 하나만 닫아 게임 화면에 갇힐 수 있습니다(라이어스 포커와 같은 흐름).
  /// 실패하면 결과 화면에 남고 재시도 안내로 다시 보낼 수 있습니다.
  Future<void> _endAndExit() async {
    if (_endingGame) return;
    setState(() => _endingGame = true);
    try {
      final ended = await _controller.endGame();
      if (ended && mounted) exitGameRoute(context);
    } finally {
      _endingGame = false;
      if (mounted) setState(() {});
    }
  }

  /// 결과 화면의 다시하기. 한 명만 눌러도 시작하고, 두 사람 버튼이 함께 잠긴다.
  Future<void> _restartFromResult() async {
    if (_leaving || _endingGame) return;
    setState(() => _leaving = true);
    var started = false;
    await UsageTelemetry.replay('eleven', () async {
      return started = await _controller.restartGame();
    });
    // 실패하면 다시 누를 수 있어야 한다. 성공하면 새 판 상태가 와서 풀린다.
    if (mounted && !started) setState(() => _leaving = false);
  }

  void _openRules() {
    unawaited(showElevenTabletRules(context, provider: widget.provider));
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
            style: ElevenNoirText.body(
              20,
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
    // 다시하기 응답을 기다리는 동안에는 지난 판의 준비 오류를 띄우지 않는다. 실패하면
    // [_leaving]이 풀려 그때 보인다.
    final needsRetry =
        _phaseCommand.needsRetry ||
        _timeoutCommand.needsRetry ||
        (game.errorMessage != null && !_leaving);
    return Scaffold(
      backgroundColor: MosiColorTheme.of(
        context,
      ).pick(MosiColorRole.darkSurface, ElevenNoirColors.table),
      body: GameRecoveryLayer(
        session: controller.recoverySession,
        request: GameRequestRecovery(
          visible: needsRetry,
          message: game.errorMessage,
          onRetry: _retryProgress,
        ),
        interruption: GameInterruptionRecovery(
          state: game.interruption,
          currentUid: _args!.uid,
          presentation: GameInterruptionPresentation.tabletController,
          isSubmitting: game.commandInFlight,
          failureMessage: game.errorMessage,
          onContinue: controller.excludeInterruptedPlayerAndContinue,
          onWaitMore: controller.waitMoreForInterruptedPlayer,
          onFinishNow: controller.endGame,
          onExpired: controller.expireInterruption,
        ),
        child: ElevenTabletBoardView(
          game: game,
          show: _show,
          closing: resolveElevenTabletStage(game) == ElevenTabletStage.closing,
          leaving: _leaving || _endingGame,
          onPick: (slot) => unawaited(controller.pickDrawTile(slot)),
          onRules: _openRules,
          onSettings: () => unawaited(_openSettings()),
          onRestart: () => unawaited(_restartFromResult()),
          onHome: () => unawaited(_endAndExit()),
        ),
      ),
    );
  }
}
