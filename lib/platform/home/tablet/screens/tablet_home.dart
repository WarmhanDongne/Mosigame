import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/localization/lobby_connection_band.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_kit/player_layouts/player_layout_factory.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/game_assets/game_asset_prepare.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/gamelist/service/game_list_service.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/widgets/room_recovery_retry_band.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/home/room/services/room_restore_to_waiting.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';
import 'package:project00/platform/home/tablet/tablet_game_tutorial.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_selection.dart';
import 'package:project00/platform/home/tablet/tablet_game_launcher.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_connector.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/widgets/app_startup_surface.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_host.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

//=======================태블릿 플랫폼 홈==============================
class TabletHome extends StatefulWidget {
  const TabletHome({
    super.key,
    required this.gameCatalog,
    this.roomProvider,
    this.gameProvider,
    this.storeProvider,
    this.onInitialViewReady,
  });

  final GameCatalog gameCatalog;
  final RoomProvider? roomProvider;
  final GameProvider? gameProvider;
  final GameProvider? storeProvider;
  final VoidCallback? onInitialViewReady;

  @override
  State<TabletHome> createState() => _TabletHomeState();
}

class _TabletHomeState extends State<TabletHome> with WidgetsBindingObserver {
  /// 공지의 '상점으로'처럼 바깥에서 새 로비 상점을 열 때 올리는 신호입니다.
  /// 로비는 이 값이 바뀌면 구를 위로 굴려 상점으로 갑니다.
  final ValueNotifier<int> _storeRequests = ValueNotifier<int>(0);

  /// 자리 배치·게임이 로비 위에 떠 있는지입니다(새 로비의 구 움직임).
  final ValueNotifier<bool> _seating = ValueNotifier<bool>(false);

  /// 아래 연결 띠가 듣는 서버 연결 상태입니다. 다시 그려도 같은 스트림을 씁니다.
  late final Stream<bool> _serverConnection = roomProvider
      .watchServerConnection();

  late final RoomProvider roomProvider =
      widget.roomProvider ?? RoomProvider(gameCatalog: widget.gameCatalog);
  // 태블릿은 로그인하지 않으므로 이 기기 계정의 게임은 섞지 않습니다.
  late final GameProvider gameProvider =
      widget.gameProvider ??
      GameProvider(service: GameService(usesAccountOwnership: false));
  late final GameProvider storeProvider =
      widget.storeProvider ??
      GameProvider(
        service: GameService(usesAccountOwnership: false),
        scope: GameListScope.store,
      );
  String? _selectedGameId;
  bool _isStarting = false;
  bool _isOpeningTutorial = false;
  late final TabletLobbySelection _selection = TabletLobbySelection(
    roomProvider,
  );
  StreamSubscription<String?>? _restoredGameStatusSubscription;
  String? _restoredStatusRoomCode;
  int _restoredStatusForegroundRevision = -1;
  String? _restoredGameStatus;
  Future<bool>? _restoredFinishedCleanup;
  bool _isOpeningRestoredGame = false;
  bool _checkingPreviousRoom = true;
  bool _initialViewReported = false;
  bool _returnDecisionBusy = false;
  RestorableSession _restorable = RestorableSession.none;

  @override
  void initState() {
    super.initState();
    //================태블릿 플랫폼 전체 화면=================
    // 자리 배치 직전에 viewport를 바꾸지 않도록 로비부터 같은 전체 화면을 씁니다.
    // 방이 없는 로비에서는 wakelock을 켜지 않아 기기 절전 설정을 따릅니다.
    unawaited(AppSystemUi.enterTabletPlatformFullscreen());
    //=======================초기 화면 방향 요청 금지==============================
    // 앱 첫 실행에서는 이 initState가 iOS scene 연결보다 먼저 호출될 수 있습니다.
    // 초기 태블릿 가로 고정은 main.dart가 lifecycle resumed 이후 한 번만 적용합니다.
    // 게임 종료 후 복원은 각 태블릿 게임 화면의 dispose가 담당합니다.
    //=======================controller 방 복구==============================
    // dispose나 lifecycle은 방 삭제 신호가 아닙니다. 저장된 session으로 기존
    // 방을 복구하고, background에서는 heartbeat만 멈춥니다.
    WidgetsBinding.instance.addObserver(this);
    roomProvider.addListener(_syncRestoredGame);
    _selection.addListener(_onSelectionChanged);
    unawaited(_restorePreviousControllerSession());
  }

  Future<void> _restorePreviousControllerSession() async {
    await roomProvider.restoreControllerRoom();
    if (!mounted) return;
    // 인증이 끝난 태블릿은 로비를 열기 전에 방을 준비합니다. 복구가 실패했거나
    // 저장된 세션이 남아 있으면 새 방을 만들지 않아 기존 방을 보호합니다.
    var createdRoom = false;
    if (roomProvider.roomCode == null &&
        roomProvider.errorMessage == null &&
        ControllerRoomSessionStore.instance.roomCode == null) {
      await roomProvider.createRoom();
      if (!mounted) return;
      createdRoom = roomProvider.roomCode != null;
    }
    final code = roomProvider.roomCode;
    if (code == null) {
      setState(() => _checkingPreviousRoom = false);
      return;
    }
    // 방금 만든 방에는 복구할 게임이 없으므로 게임 상태 확인을 기다리지 않습니다.
    if (createdRoom) {
      setState(() => _checkingPreviousRoom = false);
      return;
    }
    String? gameStatus;
    try {
      gameStatus = await roomProvider
          .watchGameStatus(code)
          .first
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
    } catch (_) {
      // The room connection is already restored. Keep it available as a group
      // decision even if the game-status read could not be classified.
    }
    if (!mounted || roomProvider.roomCode != code) return;
    final activeGame = gameStatus == 'playing';
    // 튜토리얼 도중 태블릿이 다시 시작되면 진행자 없는 튜토리얼이 방에 남아
    // 휴대폰이 그 안에 갇힙니다. 로비로 돌아올 때 먼저 닫습니다.
    if (!activeGame) unawaited(closeStaleRoomTutorial(code));
    setState(() {
      _restorable = activeGame
          ? RestorableSession.none
          : RestorableSession.waitingRoom;
      // 진행 중 게임이면 복귀 화면을 실제로 열 때까지 공지·점검 호스트를
      // 만들지 않습니다. 게임으로 가지 못해 로비 잔류가 확정되거나, 복귀한
      // 게임에서 다시 로비로 돌아온 뒤에만 아래 장벽을 해제합니다.
      if (!activeGame) _checkingPreviousRoom = false;
    });
    if (activeGame) unawaited(_openRestoredGameIfReady(code));
  }

  Future<void> _acceptPreviousSession() async {
    if (_returnDecisionBusy) return;
    setState(() => _returnDecisionBusy = true);
    setState(() {
      _restorable = RestorableSession.none;
      _returnDecisionBusy = false;
    });
  }

  Future<void> _declinePreviousSession() async {
    if (_returnDecisionBusy) return;
    setState(() => _returnDecisionBusy = true);
    var previousRoomClosed = false;
    await roomProvider.closeControllerRoom();
    if (!mounted) return;
    if (roomProvider.roomCode != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              roomProvider.errorMessage?.localized ??
                  '기존 방을 종료하지 못했어요. 다시 시도해 주세요.'.localized,
            ),
          ),
        );
    } else {
      previousRoomClosed = true;
      // 기존 방 종료가 서버에서 확인된 뒤에만 새 방을 만듭니다. 생성까지 같은
      // 처리 중 상태를 유지해 종료·생성 요청이 중복 실행되지 않게 합니다.
      await roomProvider.createRoom();
      if (!mounted) return;
      if (roomProvider.roomCode == null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                roomProvider.errorMessage?.localized ??
                    '새 방을 만들지 못했어요. 다시 시도해 주세요.'.localized,
              ),
            ),
          );
      }
    }
    setState(() {
      if (previousRoomClosed) {
        // 새 방이 준비된 뒤 복귀 선택 화면을 닫고 새 초대 코드를 바로 보여 줍니다.
        // 생성이 실패해도 이미 닫힌 예전 방으로 돌아가라는 안내는 남기지 않습니다.
        _restorable = RestorableSession.none;
      }
      _returnDecisionBusy = false;
    });
  }

  void _syncRestoredGame() {
    final code = roomProvider.roomCode;
    if (code == null) {
      _restoredStatusRoomCode = null;
      _restoredStatusForegroundRevision = -1;
      _restoredGameStatus = null;
      unawaited(_restoredGameStatusSubscription?.cancel());
      _restoredGameStatusSubscription = null;
      return;
    }
    final foregroundRevision = roomProvider.foregroundRefreshRevision;
    if (_restoredStatusRoomCode == code &&
        _restoredStatusForegroundRevision == foregroundRevision) {
      _restoreFinishedRoomIfReady(code);
      return;
    }
    _restoredStatusRoomCode = code;
    _restoredStatusForegroundRevision = foregroundRevision;
    _restoredGameStatus = null;
    unawaited(_restoredGameStatusSubscription?.cancel());
    _restoredGameStatusSubscription = roomProvider.watchGameStatus(code).listen(
      (status) {
        if (roomProvider.roomCode != code || _restoredStatusRoomCode != code) {
          return;
        }
        _restoredGameStatus = status;
        if (status == 'playing' && !_checkingPreviousRoom) {
          if (_restorable != RestorableSession.none && mounted) {
            setState(() => _restorable = RestorableSession.none);
          }
          unawaited(_openRestoredGameIfReady(code));
        }
        if (status == 'finished') _restoreFinishedRoomIfReady(code);
      },
      onError: (_) {},
    );
  }

  void _restoreFinishedRoomIfReady(String roomCode) {
    if (_restoredFinishedCleanup != null ||
        roomProvider.roomCode != roomCode ||
        _restoredGameStatus != 'finished' ||
        !roomProvider.isRoomFinished ||
        !roomProvider.isAppForeground ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        _isOpeningRestoredGame ||
        _isStarting) {
      return;
    }
    final cleanup = restoreFinishedRoomOnControllerHome(
      provider: roomProvider,
      gameStatus: _restoredGameStatus,
      isControllerHomeCurrent:
          mounted && ModalRoute.of(context)?.isCurrent == true,
      isOpeningGame: _isOpeningRestoredGame,
    );
    _restoredFinishedCleanup = cleanup;
    unawaited(
      cleanup.whenComplete(() {
        if (identical(_restoredFinishedCleanup, cleanup)) {
          _restoredFinishedCleanup = null;
        }
      }),
    );
  }

  Future<void> _openRestoredGameIfReady(String roomCode) async {
    if (_isOpeningRestoredGame ||
        _isStarting ||
        !roomProvider.isAppForeground ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final gameId = roomProvider.selectedGameId;
    final game = gameId == null ? null : widget.gameCatalog.find(gameId);
    // 이 빌드가 모르는 게임(스토어 배포 후 추가된 게임)이면 재시도해도
    // 영원히 열 수 없습니다. 무한 재시도 대신 복원을 포기하고 안내합니다.
    if (gameId != null && game == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('진행 중인 게임을 열려면 앱을 업데이트해 주세요.'.localized)),
        );
      _finishInitialRoomRecovery();
      return;
    }
    if (game == null || roomProvider.players.isEmpty) {
      unawaited(
        Future<void>.delayed(
          const Duration(milliseconds: 150),
          () => _openRestoredGameIfReady(roomCode),
        ),
      );
      return;
    }

    _isOpeningRestoredGame = true;
    try {
      if (!await prepareGameAssetsForRecovery(game, context)) {
        _isOpeningRestoredGame = false;
        await roomProvider.closeControllerRoom();
        _finishInitialRoomRecovery();
        return;
      }
    } catch (error, stack) {
      CrashReporting.recordError(error, stack, reason: '태블릿 복구 게임 에셋 확인');
      _isOpeningRestoredGame = false;
      if (!mounted) return;
      _finishInitialRoomRecovery();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('게임 파일을 다운로드하지 못했습니다.'.localized)),
        );
      return;
    }
    if (!mounted ||
        !roomProvider.isAppForeground ||
        roomProvider.roomCode != roomCode) {
      _isOpeningRestoredGame = false;
      _finishInitialRoomRecovery();
      return;
    }

    final players = [...roomProvider.players]
      ..sort((left, right) => left.seatIndex.compareTo(right.seatIndex));
    final savedSeats = players.map((player) => player.seatIndex).toSet();
    final hasValidSavedSeats =
        savedSeats.length == players.length &&
        savedSeats.every((seat) => seat >= 0 && seat < players.length);
    final savedSeatLayout = await roomProvider.getSavedSeatLayout();
    if (!mounted || roomProvider.roomCode != roomCode) {
      _isOpeningRestoredGame = false;
      _finishInitialRoomRecovery();
      return;
    }
    final restoredMode =
        savedSeatLayout?.matches(players.map((player) => player.uid)) == true
        ? savedSeatLayout?.mode
        : null;
    final layout = hasValidSavedSeats
        ? PlayerLayoutModel(
            seatLayoutMode: restoredMode,
            players: List.unmodifiable(
              players.map(
                (player) => PlayerLayoutPlayer(
                  uid: player.uid,
                  nickname: player.nickname,
                  characterId: player.characterId,
                  seatIndex: player.seatIndex,
                ),
              ),
            ),
          )
        : PlayerLayoutFactory.create(players).withSeatLayoutMode(restoredMode);

    //================상태바 표시=================
    unawaited(AppSystemUi.enterGameFullscreen());
    unawaited(AppOrientation.lockTabletGameLandscape());
    final cleanupTarget = await roomProvider.captureGameTarget();
    if (!mounted) return;
    final gameRoute = GameExitMaterialPageRoute<void>(
      builder: (_) => GameVisualScope(
        // 결과 화면에서 인원이 부족해져 서버가 방을 대기실로 되돌리면 로비로 돌아갑니다.
        child: TabletLobbyReturnGuard(
          listenable: roomProvider,
          isReturnedToLobby: () => isRoomReturnedToLobby(roomProvider),
          child: game.buildTabletScreen(
            playerLayout: layout,
            provider: roomProvider,
            roomCode: roomCode,
          ),
        ),
      ),
    );
    Navigator.of(context).push(gameRoute);
    gameRoute.completed.then((_) {
      _isOpeningRestoredGame = false;
      _finishInitialRoomRecovery();
      unawaited(AppSystemUi.enterTabletPlatformFullscreen());
      // 복구 경로로 연 게임도 닫힐 때 방을 대기 상태로 되돌립니다(P-02).
      unawaited(
        restoreRoomToWaiting(
          roomProvider,
          expectedTarget: cleanupTarget,
          captured: true,
        ),
      );
    });
  }

  /// 초기 복귀가 게임 화면으로 이어지지 않았거나, 복귀한 게임에서 다시 로비로
  /// 돌아왔을 때 공지·점검 표시를 허용합니다.
  void _finishInitialRoomRecovery() {
    if (!mounted || !_checkingPreviousRoom) return;
    setState(() => _checkingPreviousRoom = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        unawaited(AppSystemUi.enterTabletPlatformFullscreen());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    roomProvider.removeListener(_syncRestoredGame);
    unawaited(_restoredGameStatusSubscription?.cancel());
    // 화면 dispose는 명시적 방 종료가 아닙니다. heartbeat만 정리하고 방과
    // controller session은 재접속 유예시간 동안 서버에 유지합니다.
    unawaited(roomProvider.pauseControllerPresence());
    _selection.removeListener(_onSelectionChanged);
    _selection.dispose();
    if (widget.roomProvider == null) roomProvider.dispose();
    if (widget.gameProvider == null) gameProvider.dispose();
    if (widget.storeProvider == null) storeProvider.dispose();
    _storeRequests.dispose();
    _seating.dispose();
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openTutorial(GameInfo game) async {
    if (_isStarting || _isOpeningTutorial) return;
    setState(() => _isOpeningTutorial = true);
    String? notice;
    try {
      notice = await openLobbyTutorial(
        context: context,
        provider: roomProvider,
        game: game,
        ensureSelection: () {
          _selection.show(game);
          return _selection.prepare();
        },
      );
    } finally {
      if (mounted) {
        // 방의 게임 선택은 그대로 두고, 로비가 다시 자유롭게 고르게 합니다.
        _selection.didLaunch();
        setState(() => _isOpeningTutorial = false);
      }
    }
    if (notice == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(notice)));
  }

  GameInfo? get _currentGame {
    final games = roomProvider.roomCode != null
        ? roomProvider.groupGames
        : gameProvider.games;
    for (final game in games) {
      if (game.id == _selectedGameId) return game;
    }
    return games.firstOrNull;
  }

  Future<void> _startSelectedGame(
    BuildContext lobbyContext, {
    GameInfo? selected,
  }) async {
    if (_isStarting) return;
    final game = selected ?? _currentGame;
    if (game == null || roomProvider.roomCode == null) return;
    setState(() => _isStarting = true);
    _selection.show(game);
    try {
      await launchTabletGame(
        context: lobbyContext,
        game: game,
        provider: roomProvider,
        ensureSelection: _selection.prepare,
        isCurrent: () =>
            mounted &&
            roomProvider.isAppForeground &&
            _selection.game?.id == game.id,
        onLaunched: _selection.didLaunch,
        onTransitionStarted: _exitLobbyForGame,
        onTransitionReturning: _returnLobbyFromGame,
      );
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  void _exitLobbyForGame() {
    if (!mounted) return;
    _seating.value = true;
  }

  void _returnLobbyFromGame() {
    if (!mounted) return;
    _seating.value = false;
    // 게임이 켜 둔 wakelock만 해제하고 viewport는 그대로 유지합니다.
    unawaited(AppSystemUi.enterTabletPlatformFullscreen());
  }

  /// 새 로비 상점을 엽니다.
  Future<void> _openStore() async {
    if (_isStarting || !mounted) return;
    // 로비가 다시 그려진 뒤 신호를 올려야 새 로비가 받아서 상점으로 굴립니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _storeRequests.value += 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingPreviousRoom) return const AppStartupSurface();
    if (!_initialViewReported && widget.onInitialViewReady != null) {
      _initialViewReported = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onInitialViewReady?.call();
      });
    }
    if (_restorable != RestorableSession.none) {
      return SessionReturnPrompt(
        // 진행 중 게임은 위 복원 단계에서 자동으로 열리므로 이 화면에는
        // 진행 전 대기실 세션만 도달합니다.
        session: RestorableSession.waitingRoom,
        isBusy: _returnDecisionBusy,
        declineLabel: '기존 방 종료',
        returnLabel: '그룹으로 돌아가기',
        onReturn: () => unawaited(_acceptPreviousSession()),
        onDecline: () => unawaited(_declinePreviousSession()),
      );
    }
    final season = SpecialDayThemeScope.of(context);
    final seasonal = season.enabled;
    // 새 로비 시안은 화이트→연보라 캔버스로 통일합니다. 특별일 연출이 켜진
    // 경우에만 고른 게임 색과 시즌 장면이 바탕을 소유합니다.
    final lobbyGround = seasonal
        ? MosiGameArt.of(
            _selectedGameId ?? 'liars_poker',
          ).shelfTheme.resolve(context).ground
        : PlatformPaints.lobbyCanvas;
    return PlatformAnnouncementHost(
      onOpenStore: _openStore,
      child: LobbyMusic(
        track: LobbyTracks.lobbyForSeason(season),
        ambientEffect: LobbyTracks.lobbyEffectForSeason(season),
        child: PopScope(
          canPop: !_isStarting,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: lobbyGround),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOut,
            builder: (context, ground, child) => ListenableBuilder(
              listenable: roomProvider,
              builder: (context, body) => LobbyConnectionBand(
                // An idle lobby can let RTDB sleep; only an adopted room requires it.
                connectionChanges: roomProvider.isInRoom
                    ? _serverConnection
                    : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    body!,
                    // 진행 기기의 방 연결 복구가 실패하면 여기서 다시 시도합니다.
                    RoomRecoveryRetryBand(provider: roomProvider),
                  ],
                ),
              ),
              child: Scaffold(
                backgroundColor: seasonal ? Colors.transparent : ground,
                body: SeasonalScene(
                  scene: 'lobby',
                  // 새 로비 시안은 자체 상단 영역을 사용하므로 시즌 배경의
                  // 전구 줄을 겹치지 않습니다.
                  showStringLights: false,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: IgnorePointer(
                ignoring: _isStarting || _isOpeningTutorial,
                child: NewGuiTabletLobby(
                  key: const ValueKey('new-gui-tablet-lobby'),
                  gameProvider: gameProvider,
                  roomProvider: roomProvider,
                  storeProvider: storeProvider,
                  selectedGameId: _selectedGameId,
                  starting: _isStarting,
                  onSelect: (game) => setState(() => _selectedGameId = game.id),
                  onStart: (game) =>
                      unawaited(_startSelectedGame(context, selected: game)),
                  onOpenTutorial: (game) => unawaited(_openTutorial(game)),
                  openStoreRequests: _storeRequests,
                  seating: _seating,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
