import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/game_visual_scope.dart';
import 'package:project00/platform/localization/lobby_connection_band.dart';

import 'dart:async';

import 'package:project00/platform/home/store/store_motion.dart';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/recovery/services/controller_room_session_store.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_kit/player_layouts/player_layout_factory.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:project00/game_assets/game_asset_prepare.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/provider/game_list_provider.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/widgets/room_recovery_retry_band.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/home/room/services/room_restore_to_waiting.dart';
import 'package:project00/platform/home/store/screens/tablet_store_screen.dart';
import 'package:project00/platform/home/tablet/screens/tablet_game_detail.dart';
import 'package:project00/platform/sound/lobby_music.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_shelf.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_return_guard.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_game_detail_header.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_layout.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_logo_menu.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_lobby_content_transition.dart';
import 'package:project00/platform/home/tablet/tablet_lobby_selection.dart';
import 'package:project00/platform/home/tablet/tablet_game_launcher.dart';
import 'package:project00/platform/home/tablet/widgets/tablet_room_panel.dart';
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

class _TabletHomeState extends State<TabletHome>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final AnimationController _storeExit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  late final AnimationController _gameExit = AnimationController(
    vsync: this,
    duration: MosiTransitions.swap,
  );
  bool _isOpeningStore = false;

  /// 아래 연결 띠가 듣는 서버 연결 상태입니다. 다시 그려도 같은 스트림을 씁니다.
  late final Stream<bool> _serverConnection = roomProvider
      .watchServerConnection();

  /// 선반에서 고른 책 자리를 잽니다. 게임을 시작하면 이 책이 열립니다.
  final GlobalKey _selectedCoverKey = GlobalKey();
  Rect? _lastSelectedCoverRect;

  late final RoomProvider roomProvider =
      widget.roomProvider ?? RoomProvider(gameCatalog: widget.gameCatalog);
  late final GameProvider gameProvider = widget.gameProvider ?? GameProvider();
  late final GameProvider storeProvider =
      widget.storeProvider ?? GameProvider(scope: GameListScope.store);
  String? _selectedGameId;
  bool _isDetailOpen = false;
  bool _isStarting = false;
  int _insufficientPlayersFeedback = 0;
  int _tooManyPlayersFeedback = 0;
  late final TabletLobbySelection _selection = TabletLobbySelection(
    roomProvider,
  );
  bool _onlyPlayable = false;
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
        _isOpeningStore ||
        _isStarting ||
        _isDetailOpen) {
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
        _isOpeningStore ||
        _isStarting ||
        _isDetailOpen ||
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
      // 결과 화면에서 인원이 부족해져 서버가 방을 대기실로 되돌리면 로비로 돌아갑니다.
      builder: (_) => GameVisualScope(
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
    _storeExit.dispose();
    _gameExit.dispose();
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  void _openDetail(GameInfo game) {
    if (_isStarting || _isOpeningStore) return;
    _lastSelectedCoverRect = _selectedCoverRect() ?? _lastSelectedCoverRect;
    setState(() {
      _selectedGameId = game.id;
      _isDetailOpen = true;
    });
    // 게임을 고르면 휴대폰이 그 게임의 튜토리얼 문을 엽니다. 태블릿 재시작 등으로
    // 진행자 없이 남은 튜토리얼이 있으면 휴대폰이 그 안으로 들어가므로 먼저 닫습니다.
    final roomCode = roomProvider.roomCode;
    if (roomCode != null) unawaited(closeStaleRoomTutorial(roomCode));
    _selection.show(game);
  }

  Future<void> _openTutorial(GameInfo game) async {
    if (_isStarting || _isOpeningStore) return;
    final tutorial = widget.gameCatalog.find(game.id)?.tutorial;
    final roomCode = roomProvider.roomCode;
    final players = [
      for (final player in roomProvider.players)
        if (player.isActive && player.isPlayer)
          TutorialPlayer(
            uid: player.uid,
            nickname: player.nickname,
            characterId: player.characterId,
            seatIndex: player.seatIndex,
          ),
    ];
    if (tutorial == null || roomCode == null || players.isEmpty || !mounted) {
      return;
    }
    await showSharedRoomGameTutorial(
      context: context,
      roomCode: roomCode,
      tutorial: tutorial,
      players: players,
    );
  }

  Future<void> _closeDetail() async {
    if (_isStarting || _isOpeningStore) return;
    setState(() => _isDetailOpen = false);
    final cleared = await _selection.close();
    if (!mounted || cleared) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          roomProvider.errorMessage?.localized ??
              GameLocale.select(
                ko: '게임 선택을 해제하지 못했습니다.',
                en: 'Could not clear the game selection.',
                zhHans: '无法取消游戏选择。',
                zhHant: '無法取消遊戲選擇。',
              ),
        ),
      ),
    );
  }

  GameInfo? get _currentGame {
    if (_isDetailOpen) return _selection.game;
    final games = roomProvider.roomCode != null
        ? roomProvider.groupGames
        : gameProvider.games;
    for (final game in games) {
      if (game.id == _selectedGameId) return game;
    }
    return games.firstOrNull;
  }

  Future<void> _startSelectedGame(BuildContext lobbyContext) async {
    if (_isStarting || _isOpeningStore) return;
    final game = _currentGame;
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
        onLaunched: () {
          _isDetailOpen = false;
          _selection.didLaunch();
        },
        onTransitionStarted: _exitLobbyForGame,
        onTransitionReturning: _returnLobbyFromGame,
        onInsufficientPlayers: () {
          if (mounted) {
            setState(() => _insufficientPlayersFeedback += 1);
          }
        },
        onTooManyPlayers: () {
          if (mounted) {
            setState(() => _tooManyPlayersFeedback += 1);
          }
        },
        // 선반에서 시작했다면 그 책이 열리며 자리 배치로 넘어갑니다.
        // 상세 화면에서도 직전에 보였던 책 자리에서 같은 전환을 시작합니다.
        originRect: () => _selectedCoverRect() ?? _lastSelectedCoverRect,
      );
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  Rect? _selectedCoverRect() {
    final coverContext = _selectedCoverKey.currentContext;
    if (coverContext == null) return null;
    final box = coverContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    // 홀덤처럼 선반에서 scale된 표지도 보이는 크기 그대로 이어져야 첫
    // frame에서 커졌다가 중앙으로 이동하는 튐이 생기지 않습니다.
    return Rect.fromPoints(
      box.localToGlobal(Offset.zero),
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
  }

  void _exitLobbyForGame() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _gameExit.value = 1;
      return;
    }
    unawaited(_gameExit.forward());
  }

  void _returnLobbyFromGame() {
    if (!mounted) return;
    // 게임이 켜 둔 wakelock만 해제하고 viewport는 그대로 유지합니다.
    unawaited(AppSystemUi.enterTabletPlatformFullscreen());
    if (MediaQuery.disableAnimationsOf(context)) {
      _gameExit.value = 0;
      return;
    }
    unawaited(_gameExit.reverse());
  }

  int _maxSlots(GameInfo game) {
    final counts = roomProvider.gameCatalog
        .find(game.id)
        ?.supportedPlayerCounts;
    if (counts != null && counts.isNotEmpty) {
      return counts.reduce((a, b) => a > b ? a : b);
    }
    return game.maxPlayers > 0 ? game.maxPlayers : RoomLimits.defaultMaxPlayers;
  }

  Future<void> _openStore() async {
    if (_isOpeningStore || _isStarting) return;
    _isOpeningStore = true;
    final season = SpecialDayThemeScope.of(context);
    // 통일안 화면 이동: 상점도 기본 대각 와이프로 엽니다.
    final selected = await Navigator.of(context).push<String>(
      MosiPageRoute<String>(
        builder: (_) => LobbyMusic(
          track: LobbyTracks.storeForSeason(season),
          child: TabletStoreScreen(
            gameProvider: storeProvider,
            onEntitlementsChanged: gameProvider.fetchGames,
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() {
        _selectedGameId = selected;
        _onlyPlayable = false;
      });
    }
    _isOpeningStore = false;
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
    final art = MosiGameArt.of(_selectedGameId ?? 'liars_poker');
    final roomTheme = art.shelfTheme.resolve(context);
    // 설명보기를 열면 로비 상세 전용색으로, 선반에서는 선반 색으로 칠합니다.
    final theme = (_isDetailOpen ? art.lobbyDetailTheme : art.shelfTheme)
        .resolve(context);
    // 오른쪽 방 패널은 설명 보기와 무관하게 로비에서 보던 모양을 유지합니다.
    final roomActionColors = resolveTabletLobbyActionColors(context, roomTheme);
    final detail = _isDetailOpen ? _selection.game : null;
    final season = SpecialDayThemeScope.of(context);
    final seasonal = season.enabled;
    return PlatformAnnouncementHost(
      onOpenStore: _openStore,
      child: LobbyMusic(
        track: LobbyTracks.lobbyForSeason(season),
        ambientEffect: LobbyTracks.lobbyEffectForSeason(season),
        child: PopScope(
          canPop: !_isDetailOpen && !_isStarting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _isDetailOpen) unawaited(_closeDetail());
          },
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: theme.ground),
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
                  scene: detail == null ? 'lobby' : 'detail',
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: TabletLobbyLayout(
                // 선반 화면은 왼쪽 위 로고 메뉴(프로필·게임 방법·언어·상점)를
                // 본문 위에 얹습니다. 오른쪽 방 패널은 화면 끝에 붙은 판입니다.
                corner: detail != null
                    ? null
                    : StoreExit(
                        progress: _storeExit,
                        offset: const Offset(-2, 0),
                        child: _LobbyGameExit(
                          progress: _gameExit,
                          offset: const Offset(-MosiTransitions.swapShift, 0),
                          child: IgnorePointer(
                            ignoring: _isStarting,
                            child: TabletLobbyLogoMenu(
                              foreground: theme.fg,
                              onOpenStore: _openStore,
                              storeEnabled: false,
                            ),
                          ),
                        ),
                      ),
                // 선반 화면은 로고 메뉴가 왼쪽 위에 있어 머리줄을 두지 않습니다.
                header: detail == null
                    ? null
                    : StoreExit(
                        progress: _storeExit,
                        offset: const Offset(0, -2),
                        child: _LobbyGameExit(
                          progress: _gameExit,
                          offset: const Offset(0, -MosiTransitions.swapShift),
                          child: IgnorePointer(
                            ignoring: _isStarting,
                            child: TabletGameDetailHeader(
                              theme: theme,
                              onBack: () => unawaited(_closeDetail()),
                            ),
                          ),
                        ),
                      ),
                content: StoreExit(
                  progress: _storeExit,
                  offset: const Offset(-1.15, 0.2),
                  child: _LobbyGameExit(
                    progress: _gameExit,
                    offset: const Offset(-MosiTransitions.swapShift, 0),
                    child: IgnorePointer(
                      ignoring: _isStarting,
                      child: TabletLobbyContentTransition(
                        child: detail == null
                            ? TabletGameShelf(
                                key: const ValueKey('lobby-shelf'),
                                gameProvider: gameProvider,
                                roomProvider: roomProvider,
                                selectedGameId: _selectedGameId,
                                theme: theme,
                                onlyPlayable: _onlyPlayable,
                                onOnlyPlayableChanged: (value) =>
                                    setState(() => _onlyPlayable = value),
                                onSelect: (game) =>
                                    setState(() => _selectedGameId = game.id),
                                onOpenDetail: _openDetail,
                                selectedCoverKey: _selectedCoverKey,
                              )
                            : TabletGameDetailContent(
                                key: ValueKey('lobby-detail-${detail.id}'),
                                game: detail,
                                roomProvider: roomProvider,
                                onOpenTutorial:
                                    widget.gameCatalog
                                            .find(detail.id)
                                            ?.tutorial ==
                                        null
                                    ? null
                                    : () => unawaited(_openTutorial(detail)),
                              ),
                      ),
                    ),
                  ),
                ),
                roomPanel: StoreExit(
                  progress: _storeExit,
                  offset: const Offset(1.2, 0.15),
                  child: _LobbyGameExit(
                    progress: _gameExit,
                    offset: const Offset(MosiTransitions.swapShift, 0),
                    child: IgnorePointer(
                      ignoring: _isStarting,
                      child: Builder(
                        builder: (lobbyContext) => TabletRoomPanel(
                          key: const ValueKey('lobby-room-panel'),
                          provider: roomProvider,
                          deep: roomTheme.deep,
                          // 흰 덮개 위 마름모는 게임 색입니다(바탕이 어두운 게임은 버튼 색).
                          coverGemColor:
                              roomTheme.ground ==
                                  PlatformPaints.resolve(
                                    MosiColorTheme.of(context),
                                    MosiColors.navy,
                                  )
                              ? roomTheme.btnBg
                              : roomTheme.ground,
                          startBackground: roomActionColors.background,
                          startForeground: roomActionColors.foreground,
                          cardColor:
                              roomTheme.panel ??
                              PlatformPaints.resolve(
                                MosiColorTheme.of(context),
                                MosiColors.white,
                              ),
                          buttonShadow: roomTheme.btnShadow,
                          maxSlots: detail == null ? null : _maxSlots(detail),
                          // 시작 요청 중에는 버튼만 눌린 채 "게임 준비 중"을 보입니다.
                          // 버튼 크기·위치는 그대로라 책 전환의 출발점이 흔들리지
                          // 않습니다.
                          startLoading: _isStarting,
                          insufficientPlayersFeedback:
                              _insufficientPlayersFeedback,
                          tooManyPlayersFeedback: _tooManyPlayersFeedback,
                          onStart: () =>
                              unawaited(_startSelectedGame(lobbyContext)),
                        ),
                      ),
                    ),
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

/// 선택한 책만 route 위에 남겨 두고 로비의 나머지 블록을 화면 바깥으로
/// 빠르게 흩어지게 합니다. 복귀할 때는 같은 controller를 역재생합니다.
class _LobbyGameExit extends StatelessWidget {
  const _LobbyGameExit({
    required this.progress,
    required this.offset,
    required this.child,
  });

  final Animation<double> progress;
  final Offset offset;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    child: child,
    builder: (context, child) {
      // 통일안 화면 안 전환: 밀림 + 페이드만 씁니다. 나갈 땐 가속, 돌아올 땐
      // 감속하도록 값에 easeIn을 겁니다.
      final t = MosiTransitions.exitCurve.transform(progress.value);
      return IgnorePointer(
        ignoring: t > 0,
        child: Opacity(
          opacity: 1 - t,
          child: FractionalTranslation(translation: offset * t, child: child),
        ),
      );
    },
  );
}
