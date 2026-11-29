part of '../game_screen.dart';

extension _PortraitGameView on _LiarsPokerPhoneGameScreenState {
  Widget _buildPortraitScreen(
    LiarsPokerController? controller, {
    required PhoneGamePlayer? turnPlayer,
    required bool showHeader,
    required bool showControls,
    required bool showFoldPrompt,
    required bool showPenaltyHandOverlay,
    required bool hideHandDuringPenalty,
    required GameAnnouncement? announcement,
    required PhoneGameRegions regions,
  }) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _PortraitGameLayout.fromSize(
            Size(constraints.maxWidth, constraints.maxHeight),
            bottomSafeArea: MediaQuery.paddingOf(context).bottom,
          );
          final isPersistent =
              announcement?.kind == GameAnnouncementKind.persistent;

          return Stack(
            children: [
              // 조건부 레이어가 추가·삭제되어도 손패 State가 다른 Positioned로
              // 재사용되지 않도록 모든 레이어에 역할별 고유 key를 유지합니다.
              const Positioned.fill(
                key: ValueKey('portrait-background-slot'),
                child: _PhoneGameBackground(),
              ),
              // 카드 분배 전 '태블릿을 봐 주세요!' 안내. 손패가 들어와 덮을 수
              // 있게 손패 영역 가운데에 두고, 손패 레이어보다 먼저 쌓습니다.
              _buildTruthCountHintLayer(
                controller,
                key: const ValueKey('portrait-truth-count-hint-slot'),
                top: layout.handTop,
                height: layout.handHeight,
              ),
              if (showHeader)
                Positioned(
                  key: const ValueKey('portrait-header-slot'),
                  top: layout.headerTop,
                  left: layout.horizontalPadding,
                  right: layout.horizontalPadding,
                  child: PhoneGameTopBar(
                    isLandscape: false,
                    leadingWidget: _buildMyProfilePlate(
                      controller,
                      isLandscape: false,
                    ),
                    entryAnimation: controller?.recoverySession.canSend == false
                        ? null
                        : _controlsEntryController,
                    onSettingPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => const PhoneSettingsDialog(),
                      );
                    },
                    onTipPressed: _showRules,
                    onOutPressed: () => unawaited(_showExitModal()),
                    onTipPressedAt: _showRules,
                    onOutPressedAt: (origin) =>
                        unawaited(_showExitModal(origin: origin)),
                  ),
                ),
              // 서버 deadline을 표시할 뿐 로컬에서 턴 결과를 판정하지 않습니다.
              if (regions.showTimer &&
                  showHeader &&
                  !widget.showSpectatorTopBar &&
                  controller != null &&
                  controller.turnDeadlineAt != null &&
                  !controller.isInitialLoading &&
                  controller.phase != 'dealing' &&
                  controller.phase != 'penalty' &&
                  controller.isMyTurn &&
                  _timeoutNotice == null)
                Positioned(
                  key: const ValueKey('portrait-timer-slot'),
                  top: layout.timerTop,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ControlEntryAnimation(
                      animation: _controlsEntryController,
                      style: ControlEntryStyle.header,
                      begin: 0,
                      end: 0.76,
                      child: PhoneTimer(
                        expiresAt: controller.turnDeadlineAt!,
                        onTimeout: () => _handleTurnTimeout(controller),
                      ),
                    ),
                  ),
                ),
              // 서버 권한 상태에 따라 LIAR/SUBMIT 조작을 활성화합니다.
              if (showControls)
                Positioned(
                  key: const ValueKey('portrait-turn-action-slot'),
                  top: layout.actionTop,
                  left: layout.horizontalPadding,
                  right: 0,
                  child: TurnActionSwitcher(
                    isLandscape: false,
                    portraitControlHeight: layout.actionHeight,
                    showLiarButton: controller?.isMyTurn ?? true,
                    turnPlayer: turnPlayer,
                    liarButton: _buildGameActionButton(
                      controller,
                      isLandscape: false,
                      portraitHeight: layout.actionHeight,
                    ),
                  ),
                ),
              // dealing에서는 ROUND/Table 안내 뒤 손패 공개 연출을 실행합니다.
              if (regions.showHand && !hideHandDuringPenalty)
                Positioned(
                  key: const ValueKey('portrait-hand-slot'),
                  top: layout.handTop,
                  left: 0,
                  right: 0,
                  height: layout.handHeight,
                  child: RepaintBoundary(
                    child: _buildHand(
                      controller,
                      isLandscape: false,
                      // 손패 영역은 화면 정중앙보다 조금 위에 있으므로 그만큼
                      // 내려 ROUND·기준 카드 문구를 화면 가운데에 놓습니다.
                      announcementCenterOffset: Offset(
                        0,
                        layout.announcementCenterOffsetY,
                      ),
                      dimmed: showFoldPrompt || showPenaltyHandOverlay,
                    ),
                  ),
                ),
              // LIAR 판정 문구와 벌칙 결과는 같은 중앙 슬롯에서 전환합니다.
              if (showPenaltyHandOverlay && controller != null)
                Positioned.fill(
                  key: const ValueKey('portrait-penalty-stage-slot'),
                  child: _PenaltyStageSwitcher(
                    verdictMessage: controller.liarVerdictMessage,
                    verdictPending: controller.isLiarVerdictPending,
                    player: controller.penaltyStatusPlayer,
                    result: controller.visiblePenaltyResult,
                  ),
                ),
              // 잔여카드 보유 생존자가 정확히 한 명일 때만 손패를 잠그고
              // LIAR/FOLD를 표시합니다. 단순한 "마지막 미제출자"가 아닙니다.
              if (showFoldPrompt && controller != null)
                Positioned(
                  key: const ValueKey('portrait-two-player-pass-slot'),
                  top: layout.handTop,
                  left: 0,
                  right: 0,
                  height: layout.handHeight,
                  child: _FoldPrompt(
                    enabled: controller.canFoldLastCardChallenge,
                    onPressed: () =>
                        unawaited(controller.foldLastCardChallenge()),
                  ),
                ),
              // 문구 레이어는 포인터를 가로채지 않으며 같은 슬롯을 유지합니다.
              Positioned.fill(
                key: const ValueKey('portrait-announcement-slot'),
                child: GameAnnouncementLayer(
                  announcement: announcement,
                  alignment: isPersistent
                      ? Alignment.topCenter
                      : Alignment.center,
                  padding: isPersistent
                      ? EdgeInsets.fromLTRB(
                          layout.messagePadding,
                          layout.statusTop,
                          layout.messagePadding,
                          0,
                        )
                      : const EdgeInsets.symmetric(horizontal: 32),
                  style: _announcementStyle(
                    announcement,
                    isLandscape: false,
                    statusFontSize: layout.statusFontSize,
                    isMyTurn: controller?.isMyTurn ?? false,
                  ),
                  onCompleted: (completed) {
                    if (completed.kind == GameAnnouncementKind.gameStart) {
                      _handleGameStartCompleted();
                    }
                  },
                ),
              ),
              // 시간 초과 안내는 타이머가 있던 자리에 뜹니다(라이어스 '라' 안).
              _buildTimeoutNoticeLayer(
                key: const ValueKey('portrait-timeout-notice-slot'),
                textTop: layout.timerTop,
              ),
              // 손패가 완전히 펼쳐진 뒤 실제 화면 위에서 조작할 자리만 밝히고
              // 나머지는 어둡게 덮습니다. 가장 위에 두어 다른 문구도 함께
              // 어두워지고, 안내 대상과 설명만 또렷하게 남습니다.
              if (_tourRunning &&
                  regions.showHand &&
                  !hideHandDuringPenalty &&
                  !showFoldPrompt &&
                  !showPenaltyHandOverlay)
                GameActionTour(
                  key: const ValueKey('portrait-action-tour-slot'),
                  startDelay: LiarsPokerPhoneTiming.actionTourStartDelay,
                  onFinished: _finishActionTour,
                  steps: [
                    GameTourStep(
                      rect: Rect.fromLTWH(
                        6,
                        layout.handTop - 8,
                        constraints.maxWidth - 12,
                        layout.handHeight + 16,
                      ),
                      radius: 24,
                      caption: LiarsPokerCopy.tourHand,
                      captionTop: layout.timerTop + 48,
                      hold: LiarsPokerPhoneTiming.actionTourHold,
                    ),
                    GameTourStep(
                      rect: Rect.fromLTWH(
                        layout.horizontalPadding - 6,
                        layout.actionTop - 8,
                        constraints.maxWidth -
                            layout.horizontalPadding * 2 +
                            12,
                        layout.actionHeight + 8,
                      ),
                      radius: 22,
                      caption: LiarsPokerCopy.tourAction,
                      captionTop: layout.timerTop + 48,
                      hold: LiarsPokerPhoneTiming.actionTourHold,
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
