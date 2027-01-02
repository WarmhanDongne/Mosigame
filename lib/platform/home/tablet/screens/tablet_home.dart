import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_game_start_gate.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/platform/home/room/services/room_view_service.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/localization/lobby_connection_band.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';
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
import 'package:project00/platform/home/room/services/room_restore_to_waiting.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';
import 'package:project00/platform/home/tablet/tablet_game_tutorial.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_keeper.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_selection.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_trouble_band.dart';
import 'package:project00/platform/home/tablet/tablet_game_launcher.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_connector.dart';
import 'package:project00/platform/widgets/app_startup_surface.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_host.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/theme/lobby_motion_tokens.dart';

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
  /// 태블릿이 보는 게임을 휴대폰에 알립니다.
  final RoomViewService _views = RoomViewService();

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

  /// 방과 게임 목록이 빠지면 스스로 다시 받아 옵니다.
  late final TabletLobbyKeeper _keeper = TabletLobbyKeeper(
    rooms: roomProvider,
    games: gameProvider,
    store: storeProvider,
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
      // 방 연결은 이미 복원됐습니다. 게임 상태를 읽지 못해도 자기 방의 로비를
      // 엽니다. 진행 중이면 뒤이어 오는 상태 구독이 게임을 엽니다.
    }
    if (!mounted || roomProvider.roomCode != code) return;
    final activeGame = gameStatus == 'playing';
    // 튜토리얼 도중 태블릿이 다시 시작되면 진행자 없는 튜토리얼이 방에 남아
    // 휴대폰이 그 안에 갇힙니다. 로비로 돌아올 때 먼저 닫습니다.
    if (!activeGame) unawaited(closeStaleRoomTutorial(code));
    // 진행 중 게임이면 복귀 화면을 실제로 열 때까지 공지·점검 호스트를
    // 만들지 않습니다. 게임으로 가지 못해 로비 잔류가 확정되거나, 복귀한
    // 게임에서 다시 로비로 돌아온 뒤에만 아래 장벽을 해제합니다.
    if (activeGame) {
      unawaited(_openRestoredGameIfReady(code));
      return;
    }
    // 대기 중인 방은 이 태블릿이 소유한 방이므로 묻지 않고 바로 돌아갑니다.
    setState(() => _checkingPreviousRoom = false);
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
      MosiAlert.show(
        context,
        '진행 중인 게임을 열려면 앱을 업데이트해 주세요.'.localized,
        kind: MosiAlertKind.failed,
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
      MosiAlert.show(
        context,
        '게임 파일을 다운로드하지 못했습니다.'.localized,
        kind: MosiAlertKind.failed,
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
    final startName =
        roomProvider.selectedGame?.localizedName(
          Localizations.maybeLocaleOf(context) ?? const Locale('ko'),
        ) ??
        game.title;
    final gameRoute = GameExitMaterialPageRoute<void>(
      builder: (_) => GameVisualScope(
        // 결과 화면에서 인원이 부족해져 서버가 방을 대기실로 되돌리면 로비로 돌아갑니다.
        child: TabletLobbyReturnGuard(
          listenable: roomProvider,
          isReturnedToLobby: () => isRoomReturnedToLobby(roomProvider),
          child: TabletGameStartGate(
            skin: LobbySeatSkin(
              game: LobbyGameView(
                id: game.id,
                name: startName,
                players: '',
                playTime: 0,
              ),
              sidesBuilder: game.layoutSeatPositionsBuilder,
              people: roomProvider,
            ),
            layout: layout,
            roomCode: roomCode,
            child: game.buildTabletScreen(
              playerLayout: layout,
              provider: roomProvider,
              roomCode: roomCode,
            ),
          ),
        ),
      ),
    );
    Navigator.of(context).push(gameRoute);
    // 게임이 덮고 있는 동안 이 홈은 로비를 그리지 않으므로, 게임 화면이 다
    // 들어온 때 시작 로고를 직접 걷습니다.
    gameRoute.animation?.addStatusListener((status) {
      if (status == AnimationStatus.completed) _reportInitialViewReady();
    });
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

  /// 처음 보여 줄 화면(로비·복귀 선택·복원한 게임)이 준비됐음을 한 번만 알려
  /// 시작 로고를 걷습니다.
  void _reportInitialViewReady() {
    if (_initialViewReported || widget.onInitialViewReady == null) return;
    _initialViewReported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onInitialViewReady?.call();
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
    _views.dispose();
    WidgetsBinding.instance.removeObserver(this);
    roomProvider.removeListener(_syncRestoredGame);
    unawaited(_restoredGameStatusSubscription?.cancel());
    // 화면 dispose는 명시적 방 종료가 아닙니다. heartbeat만 정리하고 방과
    // controller session은 재접속 유예시간 동안 서버에 유지합니다.
    unawaited(roomProvider.pauseControllerPresence());
    _selection.removeListener(_onSelectionChanged);
    _selection.dispose();
    _keeper.dispose();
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
    MosiAlert.show(context, notice, kind: MosiAlertKind.failed);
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
    _reportInitialViewReady();
    // 이전 방 확인이 끝난 로비에서만 방을 새로 만듭니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keeper.start();
    });
    final season = SpecialDayThemeScope.of(context);
    // 새 로비는 한 가지 바탕 위에 키 컬러만 바뀝니다. 행사 기간에도 마찬가지입니다.
    final lobbyGround = LobbyProtoStyle.canvasTint;
    return PlatformAnnouncementHost(
      onOpenStore: _openStore,
      child: LobbyMusic(
        track: LobbyTracks.lobbyForSeason(season),
        ambientEffect: LobbyTracks.lobbyEffectForSeason(season),
        child: PopScope(
          canPop: !_isStarting,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: lobbyGround),
            duration: LobbyMotion.move,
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
                    TabletLobbyTroubleBand(keeper: _keeper),
                  ],
                ),
              ),
              child: Scaffold(
                backgroundColor: ground,
                body: child ?? const SizedBox.shrink(),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: IgnorePointer(
                ignoring: _isStarting || _isOpeningTutorial,
                child: ExcludeFocus(
                  excluding: _isStarting || _isOpeningTutorial,
                  child: NewGuiTabletLobby(
                    key: const ValueKey('new-gui-tablet-lobby'),
                    gameProvider: gameProvider,
                    roomProvider: roomProvider,
                    storeProvider: storeProvider,
                    selectedGameId: _selectedGameId,
                    starting: _isStarting,
                    onSelect: (game) =>
                        setState(() => _selectedGameId = game.id),
                    onStart: (game) =>
                        unawaited(_startSelectedGame(context, selected: game)),
                    onOpenTutorial: (game) => unawaited(_openTutorial(game)),
                    openStoreRequests: _storeRequests,
                    seating: _seating,
                    onViewGame: (view) =>
                        _views.send(roomProvider.roomCode ?? '', view),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
