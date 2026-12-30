import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_game_start_loading.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:project00/platform/localization/lobby_connection_band.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/phone/widgets/phone_game_kick_notice.dart';
import 'package:project00/platform/home/phone/widgets/phone_room_leave_transition.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:game_kit/widgets/critical_network_guard.dart';
import 'package:game_kit/core/error/user_error_message.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:game_kit/template_game.dart';
import 'package:project00/game_assets/game_asset_prepare.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/phone/widgets/phone_room_leave_button.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_seat_connector.dart';
import 'package:project00/platform/home/newgui/phone/phone_room_wait_connector.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/phone/widgets/controller_reconnect_guard.dart';
import 'package:project00/platform/home/phone/widgets/lobby_reconnect_guard.dart';
import 'package:project00/platform/widgets/platform_confirm_dialog.dart';
import 'package:project00/platform/home/newgui/common/lobby_modal.dart';
import 'package:project00/platform/home/collection/lobby_settlement.dart';
import 'package:project00/platform/home/collection/play_settlement_watcher.dart';
import 'package:project00/platform/home/newgui/phone/phone_settle_screen.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/profile/providers/profile_update_controller.dart';

class PhoneRoomWaiting extends StatefulWidget {
  const PhoneRoomWaiting({
    super.key,
    required this.provider,
    this.headerForTesting,
  });

  final RoomProvider provider;
  @visibleForTesting
  final Widget? headerForTesting;

  @override
  State<PhoneRoomWaiting> createState() => _PhoneRoomWaitingState();
}

class _PhoneRoomWaitingState extends State<PhoneRoomWaiting>
    with TickerProviderStateMixin {
  StreamSubscription<String?>? _gameStatusSubscription;
  String? _subscribedRoomCode;
  int _subscribedForegroundRevision = -1;
  String? _latestGameStatus;
  bool _isOpeningGame = false;
  PhoneGameOrientation? _roomOrientation;
  Route<void>? _settlementRoute;

  /// 게임을 열 때의 기록이 늦으면 정산을 기다리게 하지 않습니다.
  static const _settlementReadLimit = Duration(seconds: 3);
  PlaySettlementWatcher? _settlementWatcher;

  /// 이번에 연 게임에서 승부가 난 판이 있는지입니다.
  bool _hasResult = false;
  bool _isHandlingForcedExit = false;
  OverlayEntry? _forcedExitOverlay;
  final Set<OverlayEntry> _removedForcedExitOverlays = <OverlayEntry>{};
  PhoneRoomLeaveStage _leaveStage = PhoneRoomLeaveStage.idle;
  String? _leaveError;
  late final AnimationController _leaveTransition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final AnimationController _forcedExitTransition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  @override
  void initState() {
    super.initState();
    // 파이널콜처럼 휴대폰 가로 전용인 게임은 자리 배치가 시작되는 순간부터
    // 게임 방향을 이어받습니다. 그 밖의 대기실은 기존처럼 세로입니다.
    _syncRoomOrientation();
    widget.provider.addListener(_onRoomProviderChanged);
    // 마운트 시점에 이미 추방/방 종료 상태면 핸들러가 ModalRoute.of를
    // 호출하므로, initState 완료 전에 실행하지 않고 첫 프레임 뒤로 미룹니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onRoomProviderChanged();
    });
  }

  Future<void> _lockPlatformPortrait() => AppOrientation.lockPlatformPortrait();

  void _syncRoomOrientation() {
    if (_isOpeningGame) return;
    final gameId = widget.provider.selectedGameId;
    final game = gameId == null
        ? null
        : widget.provider.gameCatalog.find(gameId);
    final preparingGame =
        widget.provider.roomStatus == 'seating' ||
        widget.provider.roomStatus == 'playing';
    final next = preparingGame && game != null
        ? game.phoneOrientation
        : PhoneGameOrientation.portraitOnly;
    if (_roomOrientation == next) return;
    _roomOrientation = next;
    if (next == PhoneGameOrientation.landscapeOnly) {
      unawaited(AppSystemUi.enterGameFullscreen());
      unawaited(AppOrientation.applyPhoneGame(next));
      return;
    }
    unawaited(AppSystemUi.showPlatformSystemBars());
    unawaited(_lockPlatformPortrait());
  }

  void _onRoomProviderChanged() {
    _syncRoomOrientation();
    _syncGameStatusSubscription();

    final wasKicked = widget.provider.wasKicked;
    final wasRoomClosed = widget.provider.wasRoomClosed;

    if ((wasKicked || wasRoomClosed) && !_isHandlingForcedExit) {
      if (!mounted) return;
      _isHandlingForcedExit = true;
      final terminationReason = widget.provider.roomTerminationReason;
      unawaited(
        _handleForcedExit(
          wasKicked: wasKicked,
          terminationReason: terminationReason,
        ),
      );
    }
  }

  Future<void> _handleForcedExit({
    required bool wasKicked,
    required RoomTerminationReason? terminationReason,
  }) async {
    if (!mounted) return;
    // 대기실 강퇴는 기존의 짧은 홈 복귀 안내를 유지하고, 실제 게임 route가
    // 열려 있을 때만 게임 전용 5초 안내를 보여 줍니다.
    if (wasKicked && _isOpeningGame) {
      await _handleGameKickExit();
      return;
    }
    final message = wasKicked
        ? GameLocale.select(
            ko: '방에서 추방되었습니다.',
            en: 'You were removed from the room.',
            zhHans: '你已被移出房间。',
            zhHant: '你已被移出房間。',
          )
        : terminationReason == RoomTerminationReason.closed
        ? GameLocale.select(
            ko: '방장이 방을 종료했습니다.',
            en: 'The host closed the room.',
            zhHans: '房主已关闭房间。',
            zhHant: '房主已關閉房間。',
          )
        : GameLocale.select(
            ko: '방을 찾을 수 없습니다',
            en: 'Room not found',
            zhHans: '找不到房间',
            zhHant: '找不到房間',
          );
    final transitionTitle = wasKicked
        ? GameLocale.select(
            ko: '방에서 나왔어요',
            en: 'You left the room',
            zhHans: '你已离开房间',
            zhHant: '你已離開房間',
          )
        : GameLocale.select(
            ko: '방이 종료되었어요',
            en: 'The room has closed',
            zhHans: '房间已关闭',
            zhHant: '房間已關閉',
          );
    final transitionSubtitle = GameLocale.select(
      ko: '홈으로 돌아갑니다',
      en: 'Returning home',
      zhHans: '正在返回首页',
      zhHant: '正在返回首頁',
    );
    final alert = MosiAlert.maybeOf(context);
    final navigator = Navigator.of(context);
    final motion = MosiMotion.of(context, const Duration(milliseconds: 320));
    final routeExitMotion = MosiMotion.of(context, MosiMotion.exit);
    _forcedExitTransition.value = 0;

    late final OverlayEntry overlay;
    overlay = OverlayEntry(
      builder: (_) => Material(
        key: const Key('phone-room-forced-exit-overlay'),
        type: MaterialType.transparency,
        child: AbsorbPointer(
          child: PhoneRoomLeaveTransition(
            stage: PhoneRoomLeaveStage.leaving,
            progress: _forcedExitTransition,
            // 홈과 같은 바탕을 먼저 완전히 칠해 여러 route를 닫는 동안
            // 기본 canvas가 한 프레임 드러나지 않게 합니다.
            gameId: null,
            transitionTitle: transitionTitle,
            transitionSubtitle: transitionSubtitle,
            onRetry: () {},
            onReturn: () {},
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    _forcedExitOverlay = overlay;
    Overlay.of(context, rootOverlay: true).insert(overlay);

    try {
      if (motion == Duration.zero) {
        _forcedExitTransition.value = 1;
      } else {
        await _forcedExitTransition
            .animateTo(1, duration: motion)
            .orCancel
            .catchError((_) {});
      }
      if (!mounted) return;
      widget.provider.acknowledgeRoomExit();
      unawaited(AppSystemUi.showPlatformSystemBars());
      // 게임 화면 위에서 추방되어도 최상단 overlay는 유지됩니다. 홈까지
      // route를 정리한 뒤 걷어 중간 화면이나 빈 canvas가 보이지 않게 합니다.
      navigator.popUntil((route) => route.isFirst);
      alert?.showMessage(message, kind: MosiAlertKind.news);
      if (routeExitMotion > Duration.zero) {
        await Future<void>.delayed(routeExitMotion);
      }
    } finally {
      _removeForcedExitOverlay(overlay);
    }
  }

  Future<void> _handleGameKickExit() async {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final routeExitMotion = MosiMotion.of(context, MosiMotion.exit);
    final completed = Completer<void>();

    late final OverlayEntry overlay;
    overlay = OverlayEntry(
      builder: (_) => PhoneGameKickNotice(
        onReturnToLobby: () {
          if (!completed.isCompleted) completed.complete();
        },
      ),
    );
    _forcedExitOverlay = overlay;
    Overlay.of(context, rootOverlay: true).insert(overlay);

    try {
      await completed.future;
      if (!mounted) return;
      widget.provider.acknowledgeRoomExit();
      unawaited(AppSystemUi.showPlatformSystemBars());
      unawaited(_lockPlatformPortrait());
      navigator.popUntil((route) => route.isFirst);
      if (routeExitMotion > Duration.zero) {
        await Future<void>.delayed(routeExitMotion);
      }
    } finally {
      _removeForcedExitOverlay(overlay);
    }
  }

  /// 강퇴 안내는 타이머·라우트 dispose·강퇴 스트림이 같은 프레임에 끝낼 수
  /// 있습니다. OverlayEntry.mounted는 remove 직후 한 프레임 동안 true일 수
  /// 있으므로 mounted만 확인하면 두 번째 remove가 발생합니다.
  void _removeForcedExitOverlay(OverlayEntry overlay) {
    if (!_removedForcedExitOverlays.add(overlay)) return;
    if (overlay.mounted) overlay.remove();
    if (identical(_forcedExitOverlay, overlay)) {
      _forcedExitOverlay = null;
    }
  }

  void _syncGameStatusSubscription() {
    final roomCode = widget.provider.roomCode;

    if (roomCode == null) {
      unawaited(_gameStatusSubscription?.cancel());
      _gameStatusSubscription = null;
      _subscribedRoomCode = null;
      _subscribedForegroundRevision = -1;
      _latestGameStatus = null;
      return;
    }

    final foregroundRevision = widget.provider.foregroundRefreshRevision;
    if (_subscribedRoomCode == roomCode &&
        _subscribedForegroundRevision == foregroundRevision &&
        _gameStatusSubscription != null) {
      _openGameIfReady(roomCode);
      return;
    }

    unawaited(_gameStatusSubscription?.cancel());
    _subscribedRoomCode = roomCode;
    _subscribedForegroundRevision = foregroundRevision;
    _latestGameStatus = null;
    _gameStatusSubscription = widget.provider.watchGameStatus(roomCode).listen((
      status,
    ) {
      final changed = _latestGameStatus != status;
      _latestGameStatus = status;
      // 게임 시작 안내 화면으로 바꾸려면 상태가 바뀔 때 다시 그립니다.
      if (changed && mounted) setState(() {});
      if (changed && status == 'finished') unawaited(_noteResult(roomCode));
      _openGameIfReady(roomCode);
    }, onError: _showStatusError);
  }

  /// 게임이 끝나면 승부가 났는지 적어 둡니다. 다시 하기로 여러 판을 했으면 한 판만
  /// 승부가 나도 정산할 기록이 있습니다.
  Future<void> _noteResult(String roomCode) async {
    bool settled;
    try {
      final reason = await widget.provider.readFinishReason(roomCode);
      settled = reason == 'winner' || reason == 'draw';
    } on Object {
      // 읽지 못하면 승부가 난 것으로 보고 서버 기록을 기다립니다.
      settled = true;
    }
    if (settled) _hasResult = true;
  }

  /// `selectedGame`과 `game/public/status`는 서로 다른 RTDB 경로이므로 도착
  /// 순서가 보장되지 않습니다. 두 값 중 어느 것이 먼저 와도 마지막 값을 보관했다가
  /// 모두 준비되는 순간 한 번만 게임 화면을 엽니다.
  void _openGameIfReady(String roomCode) {
    if (_latestGameStatus != 'playing' ||
        _isOpeningGame ||
        widget.provider.isLeaving ||
        !widget.provider.isAppForeground ||
        !mounted) {
      return;
    }
    // 방이 이미 끝났으면 낡은 playing 값입니다. 종료된 게임을 다시 열지 않습니다.
    if (widget.provider.isRoomFinished) return;
    final selectedGameId = widget.provider.selectedGameId;
    if (selectedGameId == null) return;
    final game = widget.provider.gameCatalog.find(selectedGameId);
    if (game == null) return;
    unawaited(_openGame(roomCode, game));
  }

  void _showStatusError(Object error) {
    if (!mounted) return;
    // 퇴장하면 내 참가자 노드가 사라져 game/public/status 읽기 권한도 함께
    // 사라집니다. 정상 퇴장으로 끝난 구독의 오류는 사용자 오류가 아닙니다.
    if (widget.provider.isLeaving || widget.provider.roomCode == null) return;
    final message = userErrorMessage(
      error,
      context: UserErrorContext.roomSubscription,
    );
    if (message == null) return;
    MosiAlert.show(context, message, kind: MosiAlertKind.failed);
  }

  Future<void> _openGame(String roomCode, TemplateGame game) async {
    if (_isOpeningGame || !mounted) return;
    _isOpeningGame = true;
    _closeSettlement();
    _hasResult = false;
    _roomOrientation = game.phoneOrientation;

    try {
      if (!await prepareGameAssetsForRecovery(game, context)) {
        _isOpeningGame = false;
        await widget.provider.leaveGame(game.id);
        return;
      }
    } catch (error, stack) {
      CrashReporting.recordError(error, stack, reason: '휴대폰 게임 에셋 확인');
      _isOpeningGame = false;
      if (!mounted) return;
      MosiAlert.show(
        context,
        '게임 파일을 다운로드하지 못했습니다.'.localized,
        kind: MosiAlertKind.failed,
      );
      return;
    }
    if (!mounted ||
        !widget.provider.isAppForeground ||
        widget.provider.roomCode != roomCode ||
        widget.provider.selectedGameId != game.id) {
      _isOpeningGame = false;
      return;
    }

    // 휴대폰 방향은 게임 등록 정보가 단일 기준입니다. 새 게임에서 화면마다
    // 임의로 방향을 정하지 말고 TemplateGame.phoneOrientation을 선언하세요.
    unawaited(AppSystemUi.enterGameFullscreen());
    unawaited(AppOrientation.applyPhoneGame(game.phoneOrientation));

    final uid = FirebaseBackend.auth.currentUser?.uid;
    final gameName =
        widget.provider.selectedGame?.localizedName(
          Localizations.maybeLocaleOf(context) ?? const Locale('ko'),
        ) ??
        game.title;
    final gameScreen = GameStartGate(
      session: GameRecoverySession.forRoom(roomCode, uid ?? ''),
      limit: GameStartSpec.phoneLimit,
      loading: (_, stage) => PhoneGameStartLoading(
        game: LobbyGameView(
          id: game.id,
          name: gameName,
          players: '',
          playTime: 0,
        ),
        room: widget.provider,
        uid: uid,
        stage: stage,
      ),
      child: game.buildPhoneScreen(
        roomCode: roomCode,
        provider: widget.provider,
        onExitRoom: () => widget.provider.leaveGame(game.id),
      ),
    );
    // 게임 안 태블릿 룰북이 여는 튜토리얼(게임마다 첫 플레이 또는 요약)을 모두 알아봅니다.
    final tutorial = game.firstPlayTutorial;
    final gameWithTutorial = tutorial == null || uid == null
        ? gameScreen
        : GameTutorialPhoneGate(
            key: ValueKey('game-tutorial-gate-$roomCode-${game.id}'),
            roomCode: roomCode,
            uid: uid,
            tutorial: tutorial,
            extraTutorials: [?game.tutorial],
            startsGameAfterTutorial: false,
            inactiveOrientation: game.phoneOrientation,
            players: [
              for (final player in widget.provider.players)
                if (player.isActive && player.isPlayer)
                  TutorialPlayer(
                    uid: player.uid,
                    nickname: player.nickname,
                    characterId: player.characterId,
                    seatIndex: player.seatIndex,
                  ),
            ],
            child: gameScreen,
          );
    final gameRoute = GameExitMaterialPageRoute<bool>(
      builder: (gameContext) => CriticalNetworkGuard(
        provider: widget.provider,
        blockChildInput: false,
        exitLabel: '게임과 그룹 나가기'.localized,
        onExit: () => unawaited(
          _leaveGameFromReconnect(gameContext: gameContext, game: game),
        ),
        child: ControllerReconnectGuard(
          provider: widget.provider,
          child: GameVisualScope(child: gameWithTutorial),
        ),
      ),
    );
    final settlement = uid == null ? null : PlaySettlementWatcher(uid: uid);
    final routeResult = Navigator.of(context).push<bool>(gameRoute);
    final leftRoom = await routeResult;
    await gameRoute.completed;

    _isOpeningGame = false;
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (leftRoom == true) {
      // 참여 코드·닉네임·방 대기 경로를 모두 닫아 휴대폰 홈으로 이동합니다.
      //================상태바 표시=================
      unawaited(AppSystemUi.showPlatformSystemBars());
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    // 화면 전환을 회전 응답보다 먼저 끝내 퇴장 성공 후 이전 화면에 갇히지
    // 않게 합니다. 방향 복원은 플랫폼 채널 응답을 기다리지 않습니다.
    _roomOrientation = null;
    _syncRoomOrientation();
    if (settlement != null) {
      unawaited(
        _showSettlement(
          settlement,
          gameName,
          navigator: navigator,
          leftRoom: leftRoom == true,
        ),
      );
    }
  }

  /// 게임에서 나오면 내 기록을 보여 줍니다. 태블릿이 '로비로 나가기'를 누른 때와
  /// 휴대폰에서 혼자 나온 때([leftRoom]) 모두입니다.
  ///
  /// 승부가 났으면 서버 기록을 기다리는 화면부터 띄우고, 아니면 지금까지의 기록만
  /// 보여 줍니다. 그사이 다른 게임이 열렸으면 띄우지 않습니다.
  Future<void> _showSettlement(
    PlaySettlementWatcher watcher,
    String gameName, {
    required NavigatorState navigator,
    required bool leftRoom,
  }) async {
    final hasResult = _hasResult;
    final before = await watcher
        .unchanged(
          gameName,
          hasResult ? LobbyGameOutcome.waiting : LobbyGameOutcome.unranked,
        )
        .timeout(_settlementReadLimit, onTimeout: () => null);
    if (before == null || !navigator.mounted) return watcher.cancel();
    if (!leftRoom &&
        (!mounted ||
            _isOpeningGame ||
            _isHandlingForcedExit ||
            widget.provider.roomCode == null ||
            _leaveStage != PhoneRoomLeaveStage.idle ||
            !(ModalRoute.of(context)?.isCurrent ?? false))) {
      return watcher.cancel();
    }
    final uid = FirebaseBackend.auth.currentUser?.uid;
    // builder는 여러 번 불릴 수 있으므로 기다리기는 밖에서 한 번만 시작합니다.
    final result = hasResult ? watcher.finish(gameName) : null;
    final route = PhoneFlowRoute<void>(
      builder: (_) => PhoneSettleScreen(
        play: before,
        result: result,
        characterId: ProfileUpdateController.instance.characterIdFor(uid),
      ),
    );
    if (!leftRoom) {
      _settlementWatcher = watcher;
      _settlementRoute = route;
    }
    await navigator.push<void>(route);
    watcher.cancel();
    if (identical(_settlementWatcher, watcher)) _settlementWatcher = null;
    if (identical(_settlementRoute, route)) _settlementRoute = null;
  }

  void _closeSettlement() {
    _settlementWatcher?.cancel();
    _settlementWatcher = null;
    final route = _settlementRoute;
    _settlementRoute = null;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
  }

  Future<void> _leaveGameFromReconnect({
    required BuildContext gameContext,
    required TemplateGame game,
  }) async {
    final left = await widget.provider.leaveGame(game.id);
    if (!gameContext.mounted || !left) return;
    Navigator.of(gameContext).pop(true);
  }

  /// 연결 띠의 나가기입니다. 기기에서는 바로 홈으로 가고 서버 퇴장은 연결 뒤에
  /// 보냅니다. 그사이 연결이 돌아왔다면 일반 퇴장과 같습니다.
  Future<void> _leaveRoomWhileDisconnected() async {
    if (_leaveStage == PhoneRoomLeaveStage.leaving || !mounted) return;
    if (widget.provider.isServerConnected) {
      await _leaveRoomWithTransition();
      return;
    }
    final left = await widget.provider.leaveRoomDeferred();
    if (!left || !mounted) return;
    unawaited(AppSystemUi.showPlatformSystemBars());
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// `나가기`를 누르면 확인 팝업을 띄우고, 나가기를 고를
  /// 때만 퇴장 요청을 보냅니다(나가기 A안). 연결 띠의 나가기는 연결 문제를
  /// 벗어나는 길이라 확인 없이 바로 나갑니다.
  Future<void> _confirmLeave() async {
    if (_leaveStage == PhoneRoomLeaveStage.leaving || !mounted) return;
    final uid = FirebaseBackend.auth.currentUser?.uid;
    final me = widget.provider.players
        .where((player) => player.uid == uid)
        .firstOrNull;
    await showPlatformConfirmDialog(
      context: context,
      badge: LobbyModalBadge.avatar(
        assetPath: roomCharacterById(me?.characterId).assetPath,
      ),
      title: GameLocale.select(
        ko: '그룹에서 나갈까요?',
        en: 'Leave the room?',
        zhHans: '要离开房间吗？',
        zhHant: '要離開房間嗎？',
      ),
      message: GameLocale.select(
        ko: '나가면 태블릿의 참여자 목록에서 빠져요.',
        en: "You'll be removed from the player list on the tablet.",
        zhHans: '离开后，你会从平板上的玩家列表中移除。',
        zhHant: '離開後，你會從平板上的玩家列表中移除。',
      ),
      cancelLabel: GameLocale.select(
        ko: '머무르기',
        en: 'Stay',
        zhHans: '留下',
        zhHant: '留下',
      ),
      confirmLabel: GameLocale.select(
        ko: '나가기',
        en: 'Leave',
        zhHans: '离开',
        zhHant: '離開',
      ),
      // 나가기를 누르면 팝업을 닫지 않고 같은 카드가 진행 카드로 바뀝니다.
      // 팝업이 접히는 동안 다른 진행 카드가 새로 떠오르면 두 카드가 겹쳐
      // 튀어 보였습니다.
      pendingTitle: GameLocale.select(
        ko: '그룹에서 나가는 중이에요',
        en: 'Leaving the room',
        zhHans: '正在离开房间',
        zhHant: '正在離開房間',
      ),
      pendingMessage: GameLocale.select(
        ko: '끝나면 홈으로 돌아가요',
        en: "You'll return home when it's done",
        zhHans: '完成后将返回首页',
        zhHant: '完成後將返回首頁',
      ),
      onConfirm: () => _leaveRoomWithTransition(inDialog: true),
    );
  }

  /// 퇴장 요청을 보내고 결과에 따라 홈으로 가거나 실패 안내를 띄웁니다.
  ///
  /// [inDialog]이면 확인 팝업이 진행 카드를 대신 보여 주므로 대기실 위의
  /// 진행 카드를 띄우지 않습니다. 실패 안내에서 다시 시도할 때는 팝업이
  /// 없으므로 대기실 위에 진행 카드를 띄웁니다.
  Future<bool> _leaveRoomWithTransition({bool inDialog = false}) async {
    if (_leaveStage == PhoneRoomLeaveStage.leaving || !mounted) return false;
    setState(() {
      _leaveStage = PhoneRoomLeaveStage.leaving;
      _leaveError = null;
    });
    final motion = MosiMotion.of(context, MosiMotion.appear);
    final transition = inDialog
        ? null
        : _leaveTransition.animateTo(1, duration: motion);
    bool left;
    try {
      left = await widget.provider.leaveRoom();
    } catch (_) {
      left = false;
    }
    await transition?.orCancel.catchError((_) {});
    if (!mounted) return left;
    if (left) {
      unawaited(AppSystemUi.showPlatformSystemBars());
      Navigator.of(context).popUntil((route) => route.isFirst);
      // 위젯 테스트처럼 대기실 자체가 첫 route면 popUntil로 제거되지 않습니다.
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _leaveTransition.value = 0;
        setState(() => _leaveStage = PhoneRoomLeaveStage.idle);
      }
      return true;
    }

    setState(() {
      _leaveStage = PhoneRoomLeaveStage.failed;
      _leaveError = widget.provider.errorMessage;
    });
    await _leaveTransition
        .animateBack(0, duration: motion)
        .orCancel
        .catchError((_) {});
    return false;
  }

  void _dismissLeaveFailure() {
    if (_leaveStage != PhoneRoomLeaveStage.failed) return;
    setState(() {
      _leaveStage = PhoneRoomLeaveStage.idle;
      _leaveError = null;
    });
    MosiAlert.show(
      context,
      GameLocale.select(
        ko: '퇴장 결과가 아직 확인되지 않았어요. 나가기를 눌러 다시 확인할 수 있어요.',
        en: 'The leave result is still pending. Tap Leave again to retry.',
        zhHans: '尚未确认离开结果。可再次点击离开重试。',
        zhHant: '尚未確認離開結果。可再次點擊離開重試。',
      ),
      kind: MosiAlertKind.failed,
    );
  }

  /// 게임이 튜토리얼을 주면 자리 배치 대기 화면을 튜토리얼 문으로 감쌉니다.
  Widget _withTutorial({
    required bool enabled,
    required String? gameId,
    required Widget header,
    required Widget child,
    bool startsGameAfterTutorial = true,
    PhoneGameOrientation? inactiveOrientation,
  }) {
    final game = gameId == null
        ? null
        : widget.provider.gameCatalog.find(gameId);
    // 기본은 게임 시작 전 자동 진행(첫 플레이) 튜토리얼이고, 로비 상세에서
    // 태블릿이 여는 요약 튜토리얼도 함께 알아봅니다.
    final tutorial = game?.firstPlayTutorial;
    final uid = FirebaseBackend.auth.currentUser?.uid;
    final roomCode = widget.provider.roomCode;
    if (!enabled || tutorial == null || uid == null || roomCode == null) {
      return child;
    }
    return GameTutorialPhoneGate(
      key: ValueKey('tutorial-gate-$roomCode-$gameId'),
      roomCode: roomCode,
      uid: uid,
      tutorial: tutorial,
      extraTutorials: [?game?.tutorial],
      startsGameAfterTutorial: startsGameAfterTutorial,
      inactiveOrientation: inactiveOrientation,
      header: header,
      players: [
        for (final player in widget.provider.players)
          if (player.isPlayer)
            TutorialPlayer(
              uid: player.uid,
              nickname: player.nickname,
              characterId: player.characterId,
              seatIndex: player.seatIndex,
            ),
      ],
      child: child,
    );
  }

  @override
  void dispose() {
    widget.provider.removeListener(_onRoomProviderChanged);
    _gameStatusSubscription?.cancel();
    _settlementWatcher?.cancel();
    final forcedExitOverlay = _forcedExitOverlay;
    _forcedExitOverlay = null;
    if (forcedExitOverlay != null) {
      _removeForcedExitOverlay(forcedExitOverlay);
    }
    _forcedExitTransition.dispose();
    _leaveTransition.dispose();
    if (_roomOrientation == PhoneGameOrientation.landscapeOnly) {
      unawaited(AppSystemUi.showPlatformSystemBars());
      unawaited(_lockPlatformPortrait());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 시스템 뒤로가기로 이 화면만 닫히면 사용자는 로비에 있는데 서버에는
    // 참가자로 남습니다. 그 뒤 홈의 저장 세션 복원이 대기 화면을 다시 띄워
    // 방을 나온 것도 들어간 것도 아닌 상태가 됩니다. 나가려면 `그룹 나가기`를
    // 써야 하므로 뒤로가기는 삼킵니다(P-02).
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !mounted) return;
        MosiAlert.show(
          context,
          GameLocale.select(
            ko: '그룹에서 나가려면 화면 위쪽의 나가기를 눌러주세요.',
            en: 'Use the leave button at the top to exit the room.',
            zhHans: '如需离开房间，请点击上方的离开按钮。',
            zhHant: '如需離開房間，請點擊上方的離開按鈕。',
          ),
          kind: MosiAlertKind.news,
        );
      },
      child: LobbyConnectionBand(
        connectionChanges: _serverConnection,
        child: _buildBody(context),
      ),
    );
  }

  /// 연결 알림이 듣는 서버 연결 상태입니다. 다시 그려도 같은 스트림을 씁니다.
  late final Stream<bool> _serverConnection = widget.provider
      .watchServerConnection();

  Widget _buildBody(BuildContext context) {
    final guarded = CriticalNetworkGuard(
      provider: widget.provider,
      // 연결이 끊긴 동안에도 알림의 나가기 버튼으로 방을 떠날 수 있습니다.
      showExit: true,
      exitLabel: '나가기',
      onExit: () => unawaited(_leaveRoomWhileDisconnected()),
      child: LobbyReconnectGuard(
        provider: widget.provider,
        child: AnimatedBuilder(
          animation: widget.provider,
          builder: (context, _) {
            final selectedGameId = widget.provider.selectedGameId;
            // 게임이 끝난 방은 selectedGame이 그대로 남습니다. 종료 경로 어디에서도
            // 지우지 않기 때문입니다. 그 값만 보고 그리면 게임 소개가
            // 영원히 남아 대기실로 돌아오지 못합니다(P-02).
            //
            // 태블릿이 정리하기 전에도 화면이 갇히지 않도록 방 상태를 우선합니다.
            final hasSelectedGame =
                selectedGameId != null &&
                selectedGameId.isNotEmpty &&
                !widget.provider.isRoomFinished;

            // 태블릿이 자리를 맞추는 동안에는 시안의 '자리 정하는 동안' 화면을
            // 보여 줍니다. 헤더(나가기)는 그대로 둡니다.
            final isSeating =
                hasSelectedGame && widget.provider.roomStatus == 'seating';
            // 태블릿에서 시작한 뒤 게임 화면이 열릴 때까지는 게임 규칙 대신
            // 곧 시작한다는 안내를 보여 줍니다.
            final isStarting =
                hasSelectedGame &&
                (widget.provider.roomStatus == 'playing' ||
                    _latestGameStatus == 'playing');
            final isArrangingSeats = isSeating || isStarting;
            final selectedTemplate = selectedGameId == null
                ? null
                : widget.provider.gameCatalog.find(selectedGameId);
            final landscapeSetup =
                selectedTemplate?.phoneOrientation ==
                PhoneGameOrientation.landscapeOnly;
            final roomHeader =
                widget.headerForTesting ??
                _PhoneRoomHeader(
                  provider: widget.provider,
                  dark: true,
                  onPressed: (_) => unawaited(_confirmLeave()),
                );
            final content = isArrangingSeats
                ? _withTutorial(
                    // 자리 배치가 끝나 튜토리얼이 열리면 대기 화면 대신 튜토리얼을 봅니다.
                    enabled: isSeating && !isStarting,
                    gameId: selectedGameId,
                    header: roomHeader,
                    inactiveOrientation: landscapeSetup
                        ? PhoneGameOrientation.landscapeOnly
                        : null,
                    child: NewGuiPhoneRoomSeat(
                      key: const ValueKey('new-gui-phone-room-seat'),
                      provider: widget.provider,
                      myUid: FirebaseBackend.auth.currentUser?.uid,
                      starting: isStarting,
                      showLandscapeIntro: isSeating && landscapeSetup,
                      onLeave: (_) => unawaited(_confirmLeave()),
                    ),
                  )
                : _withTutorial(
                    // 로비 게임 상세에서 태블릿이 전체 보기를 누른 경우에도
                    // 방의 모든 휴대폰이 같은 튜토리얼로 전환됩니다.
                    enabled: hasSelectedGame,
                    gameId: selectedGameId,
                    startsGameAfterTutorial: false,
                    header: roomHeader,
                    // 대기·고른 게임 안내는 시안의 대기 화면이 맡습니다. 시즌 배경
                    // 대신 로비와 같은 밝은 바탕을 쓰고, 나가기는 기존 확인 흐름으로
                    // 이어집니다.
                    child: NewGuiPhoneRoomWait(
                      key: const ValueKey('new-gui-phone-room-wait'),
                      provider: widget.provider,
                      myUid: FirebaseBackend.auth.currentUser?.uid,
                      onLeave: (_) => unawaited(_confirmLeave()),
                    ),
                  );
            // 대기·자리 배치 화면은 밝은 바탕을 스스로 그리므로 시즌 장면이나
            // 게임 색 배경을 씌우지 않습니다.
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.dark,
              child: content,
            );
          },
        ),
      ),
    );
    return PhoneRoomLeaveTransition(
      stage: _leaveStage,
      progress: _leaveTransition,
      presentation: PhoneRoomLeavePresentation.card,
      gameId: widget.provider.selectedGameId,
      errorMessage: _leaveError?.localized,
      onRetry: () => unawaited(_leaveRoomWithTransition()),
      onReturn: _dismissLeaveFailure,
      child: guarded,
    );
  }
}

class _PhoneRoomHeader extends StatelessWidget {
  const _PhoneRoomHeader({
    required this.provider,
    required this.onPressed,
    this.dark = false,
  });

  final RoomProvider provider;
  final ValueChanged<Rect?> onPressed;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final code = provider.roomCode;
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: dark
            ? Colors.transparent
            : PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ),
        border: dark
            ? null
            : Border(
                bottom: BorderSide(
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                  width: 3,
                ),
              ),
      ),
      child: Row(
        children: [
          PhoneRoomLeaveButton(provider: provider, onPressed: onPressed),
          const Spacer(),
          if (code != null) ...[
            _PhoneRoomCode(
              code: code,
              color: provider.selectedGameId?.isNotEmpty == true
                  ? MosiGameArt.of(provider.selectedGameId!).shelfTheme.btnBg
                  : PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.sun,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 작은 ROOM 라벨과 코드를 하나의 색 배지로 묶습니다.
class _PhoneRoomCode extends StatelessWidget {
  const _PhoneRoomCode({required this.code, required this.color});

  final String code;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // 어두운 게임 배지(예: ELEVEN) 위에서는 흰 글자, 밝은 배지 위에서는 남색 글자를 씁니다.
    final textColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? MosiColors.white
        : MosiColors.navy;
    return Semantics(
      label: GameLocale.select(
        ko: '방 코드 ${code.split('').join(' ')}',
        en: 'Room code ${code.split('').join(' ')}',
        zhHans: '房间码 ${code.split('').join(' ')}',
        zhHant: '房間碼 ${code.split('').join(' ')}',
      ),
      excludeSemantics: true,
      child: AnimatedContainer(
        key: const ValueKey('phone-room-code-badge'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : MosiMotion.state,
        curve: MosiMotion.curve,
        width: 94,
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.ink,
            ),
            width: 2,
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MosiText(
                'ROOM',
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text8,
                  color: textColor,
                  letterSpacing: 2,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              MosiText(
                code,
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text18,
                  color: textColor,
                  letterSpacing: 1.5,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 보라 바탕 위에 기울어진 태블릿 그림과 안내 문구를 둡니다.
///
/// 태블릿 화면 속 그룹 게임 표지가 차례로 떠오르고, 손가락이 그 표지를
/// 톡톡 누르는 모습으로 "태블릿에서 고르는 중"임을 보여 줍니다.
class PhoneWaitingTabletPickingHero extends StatefulWidget {
  const PhoneWaitingTabletPickingHero({
    super.key,
    required this.title,
    required this.message,
    required this.games,
  });

  final String title;
  final String message;
  final List<GameInfo> games;

  @override
  State<PhoneWaitingTabletPickingHero> createState() =>
      _PhoneWaitingTabletPickingHeroState();
}

class _PhoneWaitingTabletPickingHeroState
    extends State<PhoneWaitingTabletPickingHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  int _highlight = 0;

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      // 손가락이 한 번 누를 때마다 다음 표지로 넘어갑니다.
      setState(() => _highlight++);
      _controller.forward(from: 0);
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.isAnimating) _controller.stop();
    final games = widget.games.take(3).toList(growable: false);
    final count = games.isEmpty ? 3 : games.length;
    final highlighted = _highlight % count;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 270,
              height: 178,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 10,
                    top: 8,
                    child: Transform.rotate(
                      angle: -4 * math.pi / 180,
                      child: Container(
                        key: const Key('phone-waiting-tablet-frame'),
                        width: 250,
                        height: 150,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          // 기기 아트는 시즌 키 컬러와 별도인 검정 전용 팔레트를
                          // 사용해 몸체·화면·그림자가 함께 빨갛게 변하지 않습니다.
                          color: PlatformPaints.waitingTabletFrame,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: PlatformPaints.waitingTabletShadow,
                              offset: PlatformUiEffects.shadow0x8,
                            ),
                          ],
                        ),
                        child: Container(
                          key: const Key('phone-waiting-tablet-screen'),
                          decoration: BoxDecoration(
                            color: PlatformPaints.waitingTabletScreen,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < count; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                _PickingCover(
                                  game: games.isEmpty ? null : games[i],
                                  highlighted: i == highlighted,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // 고르는 표지 쪽으로 손가락이 따라가며 톡톡 누릅니다.
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    left: 135 + (highlighted - (count - 1) / 2) * 60 - 4,
                    top: 118,
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final tap = math.sin(_controller.value * math.pi);
                        return Transform.translate(
                          offset: Offset(-4 * tap, -10 * tap),
                          child: child,
                        );
                      },
                      child: Icon(
                        Icons.touch_app_rounded,
                        size: 44,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.white,
                        ),
                        shadows: [
                          Shadow(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.ink,
                            ),
                            offset: Offset(2, 2),
                          ),
                          Shadow(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.ink,
                            ),
                            offset: Offset(-1.5, -1),
                          ),
                          Shadow(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.ink,
                            ),
                            offset: Offset(1.5, -1),
                          ),
                          Shadow(
                            color: PlatformPaints.resolve(
                              MosiColorTheme.of(context),
                              MosiColors.ink,
                            ),
                            offset: Offset(-1, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          MosiText(
            widget.title,
            textAlign: TextAlign.center,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text22,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.white,
              ),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          _WaitingStatusBanner(message: widget.message, center: true),
        ],
      ),
    );
  }
}

/// 태블릿 그림 속 작은 게임 표지입니다. 고르는 표지는 노란 테두리로 떠오릅니다.
class _PickingCover extends StatelessWidget {
  const _PickingCover({required this.game, required this.highlighted});

  final GameInfo? game;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final game = this.game;
    final cover = game == null
        ? Container(
            width: 52,
            height: 70,
            decoration: BoxDecoration(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                PlatformPaints.whiteAlpha33,
              ),
              borderRadius: BorderRadius.circular(6),
            ),
          )
        : MosiGameCover(
            gameId: game.id,
            width: 52,
            shadow: 0,
            fallbackName: game.name,
            fallbackImageUrl: game.imageUrl,
            displayName: game.localizedName(Localizations.localeOf(context)),
            englishName: game.englishName,
          );
    return AnimatedScale(
      duration: MosiMotion.appear,
      curve: MosiMotion.curve,
      scale: highlighted ? 1.12 : 1,
      child: AnimatedSlide(
        duration: MosiMotion.appear,
        curve: MosiMotion.curve,
        offset: Offset(0, highlighted ? -.1 : 0),
        child: AnimatedContainer(
          duration: MosiMotion.appear,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: highlighted
                  ? PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.sun,
                    )
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: cover,
        ),
      ),
    );
  }
}

/// 흰 시트 맨 위의 참여자 요약입니다. 실제 입장한 얼굴과 이름만 표시합니다.
class PhoneWaitingParticipantSummary extends StatelessWidget {
  const PhoneWaitingParticipantSummary({
    super.key,
    required this.players,
    required this.myUid,
  });

  final List<RoomPlayer> players;
  final String? myUid;

  @override
  Widget build(BuildContext context) {
    final faces = players.toList(growable: false);
    final names = [
      for (final player in players)
        player.uid == myUid
            ? GameLocale.select(
                ko: '${player.nickname}(나)',
                en: '${player.nickname} (me)',
                zhHans: '${player.nickname}（我）',
                zhHant: '${player.nickname}（我）',
              )
            : player.nickname,
    ].join(', ');
    const size = 48.0;
    const step = 36.0;
    final slots = faces.length;
    return Semantics(
      container: true,
      label: GameLocale.select(
        ko: '참여자 ${players.length}명: $names',
        en: '${players.length} players: $names',
        zhHans: '${players.length} 名玩家：$names',
        zhHant: '${players.length} 名玩家：$names',
      ),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final naturalWidth = slots == 0 ? 0.0 : size + (slots - 1) * step;
          // 이름 영역을 최소 100px 남기고, 작은 휴대폰에서는 얼굴 사이의
          // 겹침 간격만 줄여 실제 참가자 얼굴을 모두 유지합니다.
          final availableFaceWidth = constraints.hasBoundedWidth
              ? math.max(size, constraints.maxWidth - 112)
              : naturalWidth;
          final faceWidth = slots == 0
              ? 0.0
              : math.min(naturalWidth, availableFaceWidth);
          final faceStep = slots <= 1 ? 0.0 : (faceWidth - size) / (slots - 1);
          return Row(
            children: [
              SizedBox(
                width: faceWidth,
                height: size,
                child: Stack(
                  children: [
                    for (final (i, player) in faces.indexed.toList().reversed)
                      Positioned(
                        left: i * faceStep,
                        child: Stack(
                          key: ValueKey(
                            'phone-waiting-participant-${player.uid}',
                          ),
                          clipBehavior: Clip.none,
                          children: [
                            MosiFace(
                              characterId: player.characterId,
                              size: size,
                              ring: true,
                            ),
                            if (player.uid == myUid)
                              Positioned(
                                right: -2,
                                bottom: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: PlatformPaints.resolve(
                                      MosiColorTheme.of(context),
                                      MosiColors.lime,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.ink,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                  child: MosiText(
                                    '나'.localized,
                                    style: MosiFonts.sans(
                                      size: PlatformUiDimensions.text10,
                                      weight: FontWeight.w700,
                                      color: PlatformPaints.resolve(
                                        MosiColorTheme.of(context),
                                        MosiColors.ink,
                                      ),
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MosiText(
                      players.isEmpty ? '아직 참여자가 없습니다.'.localized : names,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MosiFonts.sans(
                        size: PlatformUiDimensions.text16,
                        weight: FontWeight.w700,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.navy,
                        ),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    MosiText(
                      GameLocale.select(
                        ko: '${players.length}명 참여 중',
                        en: '${players.length} joined',
                        zhHans: '${players.length} 人已加入',
                        zhHant: '${players.length} 人已加入',
                      ),
                      style: MosiFonts.sans(
                        size: PlatformUiDimensions.text12,
                        color: PlatformPaints.resolve(
                          MosiColorTheme.of(context),
                          MosiColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 보라 바탕 위에서 깜빡이는 점과 함께 기다리는 중임을 알립니다.
class _WaitingStatusBanner extends StatefulWidget {
  const _WaitingStatusBanner({required this.message, this.center = false});

  final String message;

  /// 가운데 정렬된 안내(태블릿 그림 아래)에서 씁니다.
  final bool center;

  @override
  State<_WaitingStatusBanner> createState() => _WaitingStatusBannerState();
}

class _WaitingStatusBannerState extends State<_WaitingStatusBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: widget.center ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: widget.center
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final activeIndex = (_controller.value * 3).floor().clamp(0, 2);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                3,
                (index) => Container(
                  key: ValueKey('waiting-dot-$index'),
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: index == activeIndex
                        ? PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.sun,
                          )
                        : PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.white,
                          ).withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        Flexible(
          fit: widget.center ? FlexFit.loose : FlexFit.tight,
          child: MosiText(
            widget.message,
            style: MosiFonts.sans(
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                PlatformPaints.bookLavender,
              ),
              size: widget.center ? 13 : 14,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
