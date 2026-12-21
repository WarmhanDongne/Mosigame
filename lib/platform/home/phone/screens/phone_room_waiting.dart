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
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/phone/widgets/phone_game_info.dart';
import 'package:project00/platform/home/phone/widgets/phone_game_kick_notice.dart';
import 'package:project00/platform/home/phone/widgets/phone_room_leave_transition.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:game_kit/widgets/game_exit_route.dart';
import 'package:game_kit/widgets/critical_network_guard.dart';
import 'package:game_kit/core/error/user_error_message.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/phone/widgets/rotate_hint.dart';
import 'package:project00/game_assets/game_asset_prepare.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/gamelist/widgets/game_metadata_badge.dart';
import 'package:project00/platform/home/room/models/room_player.dart';
import 'package:project00/platform/home/phone/widgets/phone_room_leave_button.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/phone/widgets/controller_reconnect_guard.dart';
import 'package:project00/platform/home/phone/widgets/lobby_reconnect_guard.dart';
import 'package:project00/platform/theme/platform_theme.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';
import 'package:project00/platform/widgets/platform_components.dart';
import 'package:project00/platform/widgets/platform_confirm_dialog.dart';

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
    final messenger = ScaffoldMessenger.of(context);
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
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
          ),
        );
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
      _openGameIfReady(roomCode);
    }, onError: _showStatusError);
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openGame(String roomCode, TemplateGame game) async {
    if (_isOpeningGame || !mounted) return;
    _isOpeningGame = true;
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('게임 파일을 다운로드하지 못했습니다.'.localized)),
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

    final gameScreen = game.buildPhoneScreen(
      roomCode: roomCode,
      provider: widget.provider,
      onExitRoom: () => widget.provider.leaveGame(game.id),
    );
    // 게임 안에서는 태블릿 룰북이 첫 플레이 튜토리얼을 엽니다.
    final tutorial = game.firstPlayTutorial;
    final uid = FirebaseBackend.auth.currentUser?.uid;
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
    final routeResult = Navigator.of(context).push<bool>(gameRoute);
    final leftRoom = await routeResult;
    await gameRoute.completed;

    _isOpeningGame = false;
    if (!mounted) return;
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

  /// `그룹 나가기`를 누르면 버튼 자리에서 확인 팝업을 띄우고, 나가기를 고를
  /// 때만 퇴장 요청을 보냅니다(나가기 A안). 연결 띠의 나가기는 연결 문제를
  /// 벗어나는 길이라 확인 없이 바로 나갑니다.
  Future<void> _confirmLeave(Rect? origin) async {
    if (_leaveStage == PhoneRoomLeaveStage.leaving || !mounted) return;
    final uid = FirebaseBackend.auth.currentUser?.uid;
    final me = widget.provider.players
        .where((player) => player.uid == uid)
        .firstOrNull;
    await showPlatformConfirmDialog(
      context: context,
      origin: origin,
      leading: MosiFace(characterId: me?.characterId, size: 64, ring: true),
      title: GameLocale.select(
        ko: '그룹에서 나갈까요?',
        en: 'Leave the room?',
        zhHans: '要离开房间吗？',
        zhHant: '要離開房間嗎？',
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
      confirmStyle: PlatformButtonStyle.danger,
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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            GameLocale.select(
              ko: '퇴장 결과가 아직 확인되지 않았어요. 나가기를 눌러 다시 확인할 수 있어요.',
              en: 'The leave result is still pending. Tap Leave again to retry.',
              zhHans: '尚未确认离开结果。可再次点击离开重试。',
              zhHant: '尚未確認離開結果。可再次點擊離開重試。',
            ),
          ),
        ),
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
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                GameLocale.select(
                  ko: '그룹에서 나가려면 화면 위쪽의 나가기를 눌러주세요.',
                  en: 'Use the leave button at the top to exit the room.',
                  zhHans: '如需离开房间，请点击上方的离开按钮。',
                  zhHant: '如需離開房間，請點擊上方的離開按鈕。',
                ),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      },
      child: LobbyConnectionBand(
        connectionChanges: _serverConnection,
        child: _buildBody(context),
      ),
    );
  }

  /// 아래 연결 띠가 듣는 서버 연결 상태입니다. 다시 그려도 같은 스트림을 씁니다.
  late final Stream<bool> _serverConnection = widget.provider
      .watchServerConnection();

  Widget _buildBody(BuildContext context) {
    final guarded = CriticalNetworkGuard(
      provider: widget.provider,
      // 연결이 끊긴 동안에도 띠의 나가기 버튼으로 방을 떠날 수 있습니다.
      showExitInBand: true,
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
            final players = widget.provider.players
                .where((player) => player.isActive)
                .toList(growable: false);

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
            final background = isArrangingSeats
                ? MosiSeatTheme.of(selectedGameId).table
                : hasSelectedGame
                ? _WaitingGameColors.of(selectedGameId).resolve(context).ground
                : PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.violet,
                  );
            final roomHeader =
                widget.headerForTesting ??
                _PhoneRoomHeader(
                  provider: widget.provider,
                  dark: true,
                  onPressed: (origin) => unawaited(_confirmLeave(origin)),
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
                    child: _PhoneSeatingView(
                      key: ValueKey(
                        isStarting ? 'phone-starting' : 'phone-seating',
                      ),
                      starting: isStarting,
                      showLandscapeIntro: isSeating && landscapeSetup,
                      provider: widget.provider,
                      header: roomHeader,
                    ),
                  )
                : _withTutorial(
                    // 로비 게임 상세에서 태블릿이 전체 보기를 누른 경우에도
                    // 방의 모든 휴대폰이 같은 튜토리얼로 전환됩니다.
                    enabled: hasSelectedGame,
                    gameId: selectedGameId,
                    startsGameAfterTutorial: false,
                    header: roomHeader,
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      body: SafeArea(
                        // 흰 시트와 참여자 바는 화면 아래 끝까지 이어집니다.
                        bottom: false,
                        child: Column(
                          children: [
                            roomHeader,
                            Expanded(
                              child: _PhoneWaitingTransition(
                                child: hasSelectedGame
                                    ? Column(
                                        key: const ValueKey(
                                          'phone-selected-game',
                                        ),
                                        children: [
                                          Expanded(
                                            child: _SelectedGameContent(
                                              provider: widget.provider,
                                            ),
                                          ),
                                          _WaitingPlayersBar(
                                            gameId: selectedGameId,
                                            myUid: FirebaseBackend
                                                .auth
                                                .currentUser
                                                ?.uid,
                                            players: players
                                                .where(
                                                  (player) => player.isPlayer,
                                                )
                                                .toList(growable: false),
                                          ),
                                        ],
                                      )
                                    : KeyedSubtree(
                                        key: const ValueKey(
                                          'phone-group-waiting',
                                        ),
                                        child: _GroupWaitingContent(
                                          provider: widget.provider,
                                          players: players,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
            final lightBars =
                SpecialDayThemeScope.of(context).enabled ||
                (isArrangingSeats
                    ? background.computeLuminance() < .4
                    : !hasSelectedGame ||
                          _WaitingGameColors.of(
                            selectedGameId,
                          ).resolve(context).darkGround);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: lightBars
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: SpecialDayThemeScope.of(context).enabled
                  ? SeasonalScene(scene: 'waiting', phone: true, child: content)
                  : PhoneBackgroundWipe(color: background, child: content),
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
              Text(
                'ROOM',
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text8,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
                  letterSpacing: 2,
                  height: 1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                code,
                style: MosiFonts.grotesk(
                  size: PlatformUiDimensions.text18,
                  color: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.navy,
                  ),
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

/// 게임을 고르기 전 대기실입니다. 위는 보라 바탕의 안내, 아래는 흰 시트에
/// 참여자와 그룹 게임을 둡니다(연결 끊김 화면과 같은 장면+시트 구성).
/// 게임을 고르기 전 대기화면입니다(대기 C안).
///
/// 위에는 태블릿이 고르는 모습, 아래 흰 시트에는 함께하는 사람과 그룹 게임이
/// 있습니다. 게임 표지를 누르면 위 그림이 접히며 시트가 넓어지고, 같은
/// 자리에서 그 게임의 설명으로 바뀝니다(통일안 화면 안 전환 280ms).
class _GroupWaitingContent extends StatefulWidget {
  const _GroupWaitingContent({required this.provider, required this.players});

  final RoomProvider provider;
  final List<RoomPlayer> players;

  @override
  State<_GroupWaitingContent> createState() => _GroupWaitingContentState();
}

class _GroupWaitingContentState extends State<_GroupWaitingContent> {
  String? _openGameId;

  void _open(GameInfo game) => setState(() => _openGameId = game.id);

  void _close() => setState(() => _openGameId = null);

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final players = widget.players;
    final finished = provider.isRoomFinished;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final playerCount = players.where((player) => player.isPlayer).length;
    // 목록이 다시 불러와져 열린 게임이 사라지면 설명도 닫힌 것으로 봅니다.
    final openGame = provider.groupGames
        .where((game) => game.id == _openGameId)
        .firstOrNull;
    final open = openGame != null;
    final sheetPadding = EdgeInsets.fromLTRB(20, 26, 24, 28 + bottomInset);
    return PopScope(
      // 설명이 열려 있으면 뒤로 가기는 설명만 닫습니다.
      canPop: !open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && open) _close();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: open ? 0 : 1),
            duration: MosiMotion.of(context, MosiTransitions.swap),
            curve: MosiMotion.curve,
            child: PhoneWaitingTabletPickingHero(
              title: finished ? '게임이 끝났어요'.localized : '게임 고르는 중…'.localized,
              message: finished
                  ? '태블릿에서 다음 게임을 고르는 중입니다'.localized
                  : '고르면 이 화면이 바로 시작 화면으로 바뀌어요'.localized,
              games: provider.groupGamesLoadStatus == RoomDataLoadStatus.loaded
                  ? provider.groupGames
                  : const [],
            ),
            builder: (context, shown, hero) => ClipRect(
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: shown,
                child: Opacity(opacity: shown, child: hero),
              ),
            ),
          ),
          Expanded(
            // 위쪽 테두리만 검은 선으로 보이도록 검은 판 위에 흰 판을 3px 내려 겹칩니다.
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: PlatformPaints.resolve(
                  MosiColorTheme.of(context),
                  MosiColors.ink,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  child: ColoredBox(
                    color: PlatformPaints.resolve(
                      MosiColorTheme.of(context),
                      MosiColors.white,
                    ),
                    child: MosiSwap(
                      forward: open,
                      child: openGame != null
                          ? PhoneGameInfoPanel(
                              key: ValueKey('waiting-game-info-${openGame.id}'),
                              game: openGame,
                              playerCount: playerCount,
                              onClose: _close,
                              padding: sheetPadding,
                            )
                          : ListView(
                              key: const ValueKey('waiting-sheet-list'),
                              padding: sheetPadding,
                              children: [
                                PhoneWaitingParticipantSummary(
                                  players: players,
                                  myUid: FirebaseBackend.auth.currentUser?.uid,
                                ),
                                const SizedBox(height: 28),
                                _SheetSectionTitle(
                                  title: '그룹이 보유 중인 게임'.localized,
                                  count:
                                      provider.groupGamesLoadStatus ==
                                          RoomDataLoadStatus.loaded
                                      ? GameLocale.select(
                                          ko: '${provider.groupGames.length}개',
                                          en: '${provider.groupGames.length}',
                                          zhHans:
                                              '${provider.groupGames.length} 款',
                                          zhHant:
                                              '${provider.groupGames.length} 款',
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                _GroupGamesContent(
                                  provider: provider,
                                  playerCount: playerCount,
                                  onOpen: _open,
                                ),
                                if (provider.errorMessage != null) ...[
                                  const SizedBox(height: 12),
                                  PlatformNotice(
                                    message: provider.errorMessage!.localized,
                                    style: PlatformNoticeStyle.danger,
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetSectionTitle extends StatelessWidget {
  const _SheetSectionTitle({required this.title, this.count});

  final String title;
  final String? count;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        title,
        style: MosiFonts.sans(
          size: PlatformUiDimensions.text18,
          weight: FontWeight.w700,
          color: PlatformPaints.resolve(
            MosiColorTheme.of(context),
            MosiColors.navy,
          ),
        ),
      ),
      if (count != null) ...[
        const SizedBox(width: 8),
        Text(
          count!,
          style: MosiFonts.grotesk(
            size: PlatformUiDimensions.text14,
            weight: FontWeight.w700,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.violet,
            ),
          ),
        ),
      ],
    ],
  );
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
          Text(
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
                                  child: Text(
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
                    Text(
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
                    Text(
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

/// 흰 시트 안의 크림색 안내 판입니다.
class _SheetPaper extends StatelessWidget {
  const _SheetPaper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    decoration: BoxDecoration(
      color: PlatformPaints.resolve(
        MosiColorTheme.of(context),
        MosiColors.paper,
      ),
      border: Border.all(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.ink,
        ),
        width: 2,
      ),
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}

class _GroupGamesContent extends StatelessWidget {
  const _GroupGamesContent({
    required this.provider,
    required this.playerCount,
    required this.onOpen,
  });

  final RoomProvider provider;

  /// 표지를 누르면 그 게임의 설명을 엽니다.
  final ValueChanged<GameInfo> onOpen;

  /// 지금 방의 플레이어 수입니다. 최소 인원보다 적은 게임은 흐리게 둡니다.
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.platformColors;
    if (provider.groupGamesLoadStatus == RoomDataLoadStatus.idle ||
        provider.groupGamesLoadStatus == RoomDataLoadStatus.loading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: MosiLoadingDots(
            size: 10,
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.lime,
            ),
          ),
        ),
      );
    }
    if (provider.groupGamesLoadStatus == RoomDataLoadStatus.failure) {
      return _SheetPaper(
        child: Column(
          children: [
            Text(
              provider.groupGamesError?.localized ??
                  GameLocale.select(
                    ko: '게임 목록을 불러오지 못했습니다.',
                    en: 'Could not load the game list.',
                    zhHans: '无法加载游戏列表。',
                    zhHant: '無法載入遊戲列表。',
                  ),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textMuted),
            ),
            const SizedBox(height: 12),
            MosiButton(
              label: '다시 시도'.localized,
              expand: false,
              background: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.lime,
              ),
              foreground: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.ink,
              ),
              height: PlatformUiDimensions.buttonHeight48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              onPressed: provider.retryGroupGames,
            ),
          ],
        ),
      );
    }
    if (provider.groupGames.isEmpty) {
      return _SheetPaper(
        child: Text(
          GameLocale.select(
            ko: '그룹이 보유한 게임이 없습니다.',
            en: 'This room has no games.',
            zhHans: '该房间没有游戏。',
            zhHant: '該房間沒有遊戲。',
          ),
          style: TextStyle(color: colors.textMuted),
        ),
      );
    }
    // 표지 4열입니다(대기 C안). 누르면 설명이 열리고, 인원이 모자란 게임은
    // 흐리게 두고 몇 명부터인지 적습니다.
    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 4;
        const spacing = 10.0;
        final cellWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 14,
          children: [
            for (final game in provider.groupGames)
              SizedBox(
                width: cellWidth,
                child: PhoneGameCoverTile(
                  key: ValueKey('waiting-game-tile-${game.id}'),
                  game: game,
                  playerCount: playerCount,
                  onTap: () => onOpen(game),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 선택한 게임의 선반 테마 색입니다. 위쪽은 게임 색 바탕, 아래 흰 시트는
/// 남색 글자를 쓰고 강조만 게임 색에서 가져옵니다.
class _WaitingGameColors {
  const _WaitingGameColors(this.theme);

  factory _WaitingGameColors.of(String? gameId) =>
      _WaitingGameColors(MosiGameArt.of(gameId ?? '').shelfTheme);

  _WaitingGameColors resolve(BuildContext context) =>
      _WaitingGameColors(theme.resolve(context));

  final MosiShelfTheme theme;

  Color get ground => theme.ground;

  /// 게임 색 바탕 위의 글자색입니다.
  Color get fg => theme.fg;
  bool get darkGround => theme.ground.computeLuminance() < .4;

  /// 흰 시트 위 글자색입니다.
  Color get ink => MosiColors.navy;
  Color get muted => MosiColors.muted;

  /// 흰 시트 위 강조색입니다. 밝은 게임 색은 흰 바탕에서 읽히지 않아 진한 색을 씁니다.
  Color get accent => darkGround ? theme.ground : theme.deep;
  Color get shadow => theme.deep;
  Color get button => theme.btnBg;
  Color get buttonFg => theme.btnFg;
}

/// 헤더를 고정하고 본문만 짧게 섞어 바꿉니다. 퇴장 중인 화면은 조작하지 않습니다.
class _PhoneWaitingTransition extends StatelessWidget {
  const _PhoneWaitingTransition({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MosiTransitions.swap,
      reverseDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MosiTransitions.swap,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 12 * (1 - animation.value)),
            child: child,
          ),
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [
          for (final child in previous)
            ExcludeFocus(
              child: ExcludeSemantics(child: IgnorePointer(child: child)),
            ),
          ?current,
        ],
      ),
      child: child,
    ),
  );
}

class _SelectedGameContent extends StatelessWidget {
  const _SelectedGameContent({required this.provider});

  final RoomProvider provider;

  @override
  Widget build(BuildContext context) {
    return _PhoneWaitingTransition(child: _content(context));
  }

  Widget _content(BuildContext context) {
    final id = provider.selectedGameId;
    final game =
        provider.selectedGame ??
        (provider.selectedGameLoadStatus != RoomDataLoadStatus.failure
            ? provider.groupGames.where((game) => game.id == id).firstOrNull
            : null);
    if (game != null) {
      return _SelectedGameDetails(
        key: ValueKey('phone-game-details-${game.id}'),
        gameInfo: game,
      );
    }

    if (provider.selectedGameLoadStatus == RoomDataLoadStatus.failure) {
      return Center(
        key: ValueKey('phone-game-error-$id'),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: PlatformPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  provider.selectedGameError?.localized ??
                      GameLocale.select(
                        ko: '게임 정보를 불러오지 못했습니다.',
                        en: 'Could not load game details.',
                        zhHans: '无法加载游戏信息。',
                        zhHant: '無法載入遊戲資訊。',
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                PlatformButton(
                  label: '다시 시도'.localized,
                  expand: false,
                  style: PlatformButtonStyle.secondary,
                  onPressed: provider.retrySelectedGame,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final colors = _WaitingGameColors.of(
      provider.selectedGameId,
    ).resolve(context);
    return Center(
      key: ValueKey('phone-game-loading-$id'),
      child: MosiLoadingDots(color: colors.fg, size: 10),
    );
  }
}

class _SelectedGameDetails extends StatelessWidget {
  const _SelectedGameDetails({super.key, required this.gameInfo});

  final GameInfo gameInfo;

  @override
  Widget build(BuildContext context) {
    final colors = _WaitingGameColors.of(gameInfo.id).resolve(context);
    final locale = Localizations.localeOf(context);
    final description = gameInfo.localizedDescription(locale).trim();
    return CustomScrollView(
      key: const ValueKey('selected-game-details'),
      slivers: [
        // 게임 선택 화면은 게임마다 내용만 바뀌고, 표지·정보·설명 배치는
        // 같은 템플릿을 씁니다. 표지 아래에는 한 줄 설명을 두어 긴 설명이
        // 오른쪽 정보와 부딪히지 않게 합니다.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final coverWidth = (constraints.maxWidth * 0.4).clamp(
                  110.0,
                  190.0,
                );
                final details = _SelectedGameSummary(gameInfo: gameInfo);
                final cover = MosiGameCover(
                  gameId: gameInfo.id,
                  width: coverWidth,
                  fallbackName: gameInfo.name,
                  fallbackImageUrl: gameInfo.imageUrl,
                  displayName: gameInfo.localizedName(locale),
                  englishName: gameInfo.englishName,
                  shadowColor: PlatformPaints.resolve(
                    MosiColorTheme.of(context),
                    MosiColors.ink,
                  ),
                );
                final poster = SizedBox(width: coverWidth, child: cover);
                final content = constraints.maxWidth < 330
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(child: poster),
                          const SizedBox(height: 18),
                          details,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          poster,
                          const SizedBox(width: 20),
                          Expanded(child: details),
                        ],
                      );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.button,
                        border: Border.all(
                          color: PlatformPaints.resolve(
                            MosiColorTheme.of(context),
                            MosiColors.ink,
                          ),
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        GameLocale.select(
                          ko: '그룹이 선택한 게임',
                          en: 'Selected by the room',
                          zhHans: '房间选择的游戏',
                          zhHant: '房間選擇的遊戲',
                        ),
                        style: MosiFonts.sans(
                          size: PlatformUiDimensions.text12,
                          weight: FontWeight.w700,
                          color: colors.buttonFg,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    content,
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      // 설명은 포스터 폭에 가두지 않고 전체 가로 영역을
                      // 사용해 말줄임 없이 기기 폭에 맞춰 줄바꿈합니다.
                      SizedBox(
                        width: double.infinity,
                        child: MosiBalancedText(
                          description,
                          key: const ValueKey('selected-game-description'),
                          maxLines: 3,
                          style: MosiFonts.sans(
                            color: colors.fg.withValues(alpha: .9),
                            size: PlatformUiDimensions.text22,
                            weight: FontWeight.w500,
                            height: 1.32,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
        // 규칙 시트 없이 게임 테마색 바탕이 참여자 줄까지 이어집니다.
        const SliverFillRemaining(hasScrollBody: false, child: SizedBox()),
      ],
    );
  }
}

class _SelectedGameSummary extends StatelessWidget {
  const _SelectedGameSummary({required this.gameInfo});

  final GameInfo gameInfo;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final displayName = gameInfo.localizedName(locale);
    final englishName = gameInfo.englishName;
    final colors = _WaitingGameColors.of(gameInfo.id).resolve(context);
    return Column(
      key: const ValueKey('selected-game-summary'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              displayName,
              key: const ValueKey('selected-game-name'),
              maxLines: 1,
              softWrap: false,
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text36,
                height: 1.08,
                weight: FontWeight.w800,
                color: colors.fg,
                letterSpacing: -1,
              ),
            ),
          ),
        ),
        if (englishName.toUpperCase() != displayName.toUpperCase())
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  englishName,
                  key: const ValueKey('selected-game-english-name'),
                  maxLines: 1,
                  softWrap: false,
                  style: MosiFonts.grotesk(
                    size: PlatformUiDimensions.text16,
                    weight: FontWeight.w700,
                    color: colors.darkGround ? colors.button : colors.shadow,
                    letterSpacing: 2.2,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 18),
        Row(
          key: const ValueKey('selected-game-metrics'),
          children: [
            if (gameInfo.playTime > 0)
              Expanded(
                child: GameMetadataBadge(
                  key: const ValueKey('selected-game-time'),
                  type: GameMetadataBadgeType.playTime,
                  value: '${gameInfo.playTime}',
                  color: colors.fg,
                ),
              ),
            if (gameInfo.playTime > 0 && gameInfo.minPlayers > 0)
              const SizedBox(width: 10),
            if (gameInfo.minPlayers > 0)
              Expanded(
                child: GameMetadataBadge(
                  key: const ValueKey('selected-game-player-count'),
                  type: GameMetadataBadgeType.players,
                  value: formatGamePlayerRangeValue(gameInfo),
                  color: colors.fg,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _WaitingPlayersBar extends StatelessWidget {
  const _WaitingPlayersBar({
    required this.gameId,
    required this.players,
    this.myUid,
  });

  final String gameId;
  final List<RoomPlayer> players;

  /// 이 휴대폰 사용자의 UID입니다. 내 얼굴 아래에 '나' 표시를 붙입니다.
  final String? myUid;

  @override
  Widget build(BuildContext context) {
    final colors = _WaitingGameColors.of(gameId).resolve(context);
    final reconnecting = players.where((player) => !player.isConnected).length;
    final nameHeight = MediaQuery.textScalerOf(context).scale(12) * 1.3;
    return Container(
      key: const Key('waiting-players-bar'),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: PlatformPaints.resolve(
          MosiColorTheme.of(context),
          MosiColors.white,
        ),
        border: Border(
          top: BorderSide(
            color: PlatformPaints.resolve(
              MosiColorTheme.of(context),
              MosiColors.ink,
            ),
            width: 3,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: GameLocale.select(
                      ko: '함께하는 사람 ',
                      en: 'Players ',
                      zhHans: '参与者 ',
                      zhHant: '參與者 ',
                    ),
                    children: [
                      TextSpan(
                        text: '${players.length}',
                        style: TextStyle(color: colors.accent),
                      ),
                    ],
                  ),
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text15,
                    weight: FontWeight.w700,
                    color: colors.ink,
                  ),
                ),
              ),
              if (reconnecting > 0) ...[
                const SizedBox(width: 8),
                Text(
                  GameLocale.select(
                    ko: '$reconnecting명 재연결 중',
                    en: '$reconnecting reconnecting',
                    zhHans: '$reconnecting 人正在重连',
                    zhHant: '$reconnecting 人正在重新連線',
                  ),
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text11,
                    color: colors.muted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (players.isEmpty)
            Text(
              '아직 참가자가 없습니다.'.localized,
              style: MosiFonts.sans(
                size: PlatformUiDimensions.text12,
                color: colors.muted,
              ),
            )
          else
            SizedBox(
              height: 76 + nameHeight,
              child: ListView.separated(
                key: const Key('waiting-players-scroll'),
                scrollDirection: Axis.horizontal,
                itemCount: players.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final player = players[index];
                  return Semantics(
                    key: ValueKey('waiting-player-${player.uid}'),
                    label: GameLocale.select(
                      ko: '${player.uid == myUid ? '나, ' : ''}${player.nickname}, ${player.isConnected ? '연결됨' : '재연결 중'}',
                      en: '${player.uid == myUid ? 'Me, ' : ''}${player.nickname}, ${player.isConnected ? 'connected' : 'reconnecting'}',
                      zhHans:
                          '${player.uid == myUid ? '我，' : ''}${player.nickname}，${player.isConnected ? '已连接' : '正在重连'}',
                      zhHant:
                          '${player.uid == myUid ? '我，' : ''}${player.nickname}，${player.isConnected ? '已連線' : '正在重新連線'}',
                    ),
                    excludeSemantics: true,
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        children: [
                          Stack(
                            key: ValueKey(
                              'waiting-player-avatar-${player.uid}',
                            ),
                            clipBehavior: Clip.none,
                            children: [
                              Opacity(
                                opacity: player.isConnected ? 1 : .45,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: player.isConnected
                                          ? colors.button
                                          : PlatformPaints.resolve(
                                              MosiColorTheme.of(context),
                                              MosiColors.navyFaint,
                                            ),
                                      width: 3,
                                    ),
                                  ),
                                  child: MosiFace(
                                    characterId: player.characterId,
                                    size: 56,
                                    ring: true,
                                  ),
                                ),
                              ),
                              if (player.uid == myUid)
                                Positioned(
                                  right: -4,
                                  bottom: -3,
                                  child: MosiPill(
                                    key: const Key('waiting-player-me-badge'),
                                    label: '나'.localized,
                                    color: colors.buttonFg,
                                    background: colors.button,
                                    fontSize: PlatformUiDimensions.text9,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text12,
                              weight: FontWeight.w700,
                              color: colors.ink,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

//=======================자리 정하는 동안 (휴대폰)==============================
class _PhoneSeatingView extends StatefulWidget {
  const _PhoneSeatingView({
    super.key,
    required this.provider,
    required this.header,
    this.starting = false,
    this.showLandscapeIntro = false,
  });

  final RoomProvider provider;
  final Widget header;

  /// 자리 배치가 끝나고 게임 화면을 여는 중인지입니다.
  final bool starting;

  /// 가로 전용 게임에서 자리 안내보다 먼저 휴대폰 회전 안내를 보여 줍니다.
  final bool showLandscapeIntro;

  @override
  State<_PhoneSeatingView> createState() => _PhoneSeatingViewState();
}

class _PhoneSeatingViewState extends State<_PhoneSeatingView>
    with SingleTickerProviderStateMixin {
  static const _rotateIntroDuration = Duration(milliseconds: 2400);

  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();
  Timer? _rotateIntroTimer;
  late bool _showRotateIntro = widget.showLandscapeIntro && !widget.starting;

  @override
  void initState() {
    super.initState();
    _scheduleRotateIntro();
  }

  @override
  void didUpdateWidget(covariant _PhoneSeatingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.starting || !widget.showLandscapeIntro) {
      _rotateIntroTimer?.cancel();
      if (_showRotateIntro) setState(() => _showRotateIntro = false);
    } else if (!oldWidget.showLandscapeIntro) {
      setState(() => _showRotateIntro = true);
      _scheduleRotateIntro();
    }
  }

  void _scheduleRotateIntro() {
    _rotateIntroTimer?.cancel();
    if (!_showRotateIntro) return;
    _rotateIntroTimer = Timer(_rotateIntroDuration, () {
      if (mounted) setState(() => _showRotateIntro = false);
    });
  }

  @override
  void dispose() {
    _rotateIntroTimer?.cancel();
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final gameId = provider.selectedGameId;
    final theme = MosiSeatTheme.of(gameId);
    final darkTable = theme.table.computeLuminance() < .4;
    final foreground = darkTable
        ? PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.white)
        : PlatformPaints.resolve(MosiColorTheme.of(context), MosiColors.navy);
    final soft = Color.lerp(foreground, theme.table, .25)!;
    final game = provider.selectedGame;
    final gameName =
        game?.localizedName(Localizations.localeOf(context)) ??
        GameLocale.select(ko: '게임', en: 'Game', zhHans: '游戏', zhHant: '遊戲');
    final uid = FirebaseBackend.auth.currentUser?.uid;
    final me = provider.players
        .where((player) => player.uid == uid)
        .firstOrNull;

    final title = widget.starting
        ? GameLocale.select(
            ko: '곧 게임이 시작해요',
            en: 'The game starts soon',
            zhHans: '游戏即将开始',
            zhHant: '遊戲即將開始',
          )
        : GameLocale.select(
            ko: '태블릿에서 자리를 맞추고 있어요',
            en: 'Arranging seats on the tablet',
            zhHans: '正在平板上调整座位',
            zhHant: '正在平板上調整座位',
          );
    final message = widget.starting
        ? GameLocale.select(
            ko: '휴대폰을 들고 태블릿 앞에서 기다려 주세요',
            en: 'Keep your phone with you and wait by the tablet',
            zhHans: '请拿好手机，在平板前等待',
            zhHant: '請拿好手機，在平板前等待',
          )
        : GameLocale.select(
            ko: '내 이름 카드가 내가 앉은 쪽에 오면 돼요',
            en: 'Move your name card to the side where you are sitting',
            zhHans: '将自己的姓名卡移到所坐的一侧',
            zhHant: '將自己的姓名卡移到所坐的一側',
          );

    Widget profileCard({
      required double width,
      required double faceSize,
      required double padding,
    }) => MosiBox(
      width: width,
      padding: EdgeInsets.all(padding),
      radius: 18,
      shadowOffset: 8,
      shadowColor: theme.deep,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: theme.deep,
                  offset: PlatformUiEffects.shadow5x5,
                ),
              ],
            ),
            child: MosiFace(characterId: me?.characterId, size: faceSize),
          ),
          const SizedBox(height: 8),
          Text(
            me?.nickname ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MosiFonts.sans(
              size: PlatformUiDimensions.text18,
              weight: FontWeight.w700,
              color: PlatformPaints.resolve(
                MosiColorTheme.of(context),
                MosiColors.navy,
              ),
            ),
          ),
        ],
      ),
    );

    Widget startingIndicator() => AnimatedBuilder(
      animation: _dots,
      builder: (context, _) {
        final active = (_dots.value * 3).floor();
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: GameLocale.select(
                  ko: '게임 화면을 여는 중이에요 ',
                  en: 'Opening the game ',
                  zhHans: '正在打开游戏 ',
                  zhHant: '正在開啟遊戲 ',
                ),
              ),
              for (var i = 0; i < 3; i++)
                TextSpan(
                  text: '·',
                  style: TextStyle(
                    color: soft.withValues(alpha: i == active ? 1 : 0.25),
                  ),
                ),
            ],
          ),
          style: MosiFonts.sans(size: PlatformUiDimensions.text13, color: soft),
        );
      },
    );

    Widget portraitContent() => Column(
      key: const ValueKey('phone-seating-portrait-content'),
      children: [
        widget.header,
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Column(
              children: [
                Text(
                  '$gameName · ${'대기실'.localized}',
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text14,
                    color: soft,
                  ),
                ),
                const SizedBox(height: 18),
                MosiBalancedText(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text24,
                    weight: FontWeight.w700,
                    color: foreground,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 36),
                profileCard(width: 240, faceSize: 104, padding: 22),
                const SizedBox(height: 18),
                MosiBalancedText(
                  message,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: MosiFonts.sans(
                    size: PlatformUiDimensions.text14,
                    color: soft,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.starting)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: startingIndicator(),
          ),
      ],
    );

    Widget landscapeContent() => Column(
      key: const ValueKey('phone-seating-landscape-content'),
      children: [
        widget.header,
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final faceSize = (constraints.maxHeight * .34).clamp(58.0, 88.0);
              final cardWidth = (constraints.maxWidth * .34).clamp(
                170.0,
                230.0,
              );
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$gameName · ${'대기실'.localized}',
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text13,
                              color: soft,
                            ),
                          ),
                          const SizedBox(height: 8),
                          MosiBalancedText(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text22,
                              weight: FontWeight.w700,
                              color: foreground,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 12),
                          MosiBalancedText(
                            message,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: MosiFonts.sans(
                              size: PlatformUiDimensions.text13,
                              color: soft,
                              height: 1.4,
                            ),
                          ),
                          if (widget.starting) ...[
                            const SizedBox(height: 10),
                            startingIndicator(),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    profileCard(
                      width: cardWidth,
                      faceSize: faceSize,
                      padding: 14,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkTable ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        // 바탕은 대기→소개→자리 배치에서 살아 있는 공통 레이어가 칠합니다.
        // 여기서 새 불투명 Scaffold를 만들면 상태 경계에서 한 프레임 튑니다.
        backgroundColor: Colors.transparent,
        body: CustomPaint(
          painter: _DotGridPainter(color: foreground.withValues(alpha: .07)),
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: MosiMotion.fade,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _showRotateIntro
                  ? Padding(
                      key: const ValueKey('phone-seating-rotate-hint'),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: PhoneRotateLandscapeHint(
                        color: foreground,
                        accent: theme.button,
                      ),
                    )
                  : MediaQuery.orientationOf(context) == Orientation.landscape
                  ? landscapeContent()
                  : portraitContent(),
            ),
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 15.0; y < size.height; y += 30) {
      for (var x = 15.0; x < size.width; x += 30) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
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
          child: Text(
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
