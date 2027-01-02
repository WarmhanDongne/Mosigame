import 'dart:async';

import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/core/layout/app_system_ui.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/phone/screens/phone_room_waiting.dart';
import 'package:project00/platform/home/phone/widgets/phone_flow_transition.dart';
import 'package:project00/platform/home/newgui/phone/parts/phone_scanner_view.dart';
import 'package:project00/platform/home/newgui/phone/phone_lobby_connector.dart';
import 'package:project00/platform/home/phone/widgets/session_return_prompt.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';
import 'package:project00/platform/home/room/services/player_room_session_store.dart';
import 'package:project00/platform/home/room/services/room_common.dart';
import 'package:project00/platform/localization/lobby_connection_band.dart';
import 'package:game_kit/template_game.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/widgets/app_startup_surface.dart';
import 'package:project00/platform/announcements/widgets/platform_announcement_host.dart';
import 'package:project00/platform/profile/services/phone_profile_setup.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';
import 'package:project00/platform/theme/special_day_theme_widgets.dart';

class PhoneHome extends StatefulWidget {
  const PhoneHome({
    super.key,
    required this.gameCatalog,
    this.roomProvider,
    this.games,
    this.profileSetupUser,
  });

  final GameCatalog gameCatalog;
  final RoomProvider? roomProvider;

  /// 예전 보유 게임 책장용 입력입니다. 휴대폰 로비가 스캐너 화면으로 바뀌어
  /// 지금은 쓰지 않지만, 기존 호출부를 깨지 않도록 남겨 둡니다.
  final Future<List<GameInfo>>? games;

  /// 첫 실행 프로필 설정 여부를 판단할 계정입니다. 테스트에서 바꿔 끼웁니다.
  /// 없으면 지금 로그인한 Firebase 계정을 씁니다.
  final User? Function()? profileSetupUser;

  @override
  State<PhoneHome> createState() => _PhoneHomeState();
}

class _PhoneHomeState extends State<PhoneHome> {
  late final RoomProvider _restoredRoomProvider =
      widget.roomProvider ?? RoomProvider(gameCatalog: widget.gameCatalog);
  StreamSubscription<bool>? _connectionSubscription;

  /// 아래 연결 띠가 듣는 서버 연결 상태입니다. 다시 그려도 같은 스트림을 씁니다.
  late final Stream<bool> _serverConnection = _restoredRoomProvider
      .watchServerConnection();
  bool _restoreInFlight = false;
  bool _waitingRoomOpen = false;
  bool _checkingPreviousRoom = true;
  bool _returnNavigationPending = false;
  bool _detectionInFlight = false;
  bool _detectionFailed = false;

  /// 돌아갈 수 있는 대기실 세션입니다. 진행 중 게임은 확인 뒤 자동 복귀합니다.
  RestorableSession _restorable = RestorableSession.none;
  PlayerRoomSession? _previousSession;

  /// 돌아가기를 눌렀지만 방에 닿지 못했습니다.
  bool _returnFailed = false;

  /// 이 앱 실행에서 사용자가 이미 복귀를 거절했습니다.
  ///
  /// 거절하면 저장 세션을 지우므로 보통은 다시 뜨지 않지만, 지우기 전에
  /// `.info/connected` 복구가 겹치면 안내가 한 번 더 뜰 수 있습니다.
  bool _declined = false;

  /// 이번 실행에서 첫 실행 프로필 설정을 이미 확인했거나 띄웠습니다.
  bool _profileSetupChecked = false;

  /// 처음 들어온 사람이라 새 로비에서 프로필을 정해야 합니다.
  bool _profileSetupRequired = false;

  /// 방에서 돌아오면 로비가 새로 만들어지므로 마지막 QR은 여기서 기억합니다.
  final PhoneScanMemory _scanMemory = PhoneScanMemory();

  @override
  void initState() {
    super.initState();
    //================상태바 표시=================
    unawaited(AppSystemUi.showPlatformSystemBars());
    // 앱 첫 화면의 방향은 iOS scene이 resumed 된 뒤 main.dart에서 적용합니다.
    // 게임 종료 후 세로 복원은 휴대폰 게임 화면과 대기 화면이 담당합니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _connectionSubscription = _restoredRoomProvider
          .watchServerConnection()
          .listen(
            (connected) {
              if (connected && (_checkingPreviousRoom || _detectionFailed)) {
                unawaited(_detectPreviousRoom());
              }
            },
            // 연결 상태 스트림 오류가 unhandled exception으로 앱을 멈추지
            // 않게 합니다. 복원은 아래의 직접 호출로 한 번은 시도됩니다.
            onError: (_) {},
          );
      unawaited(_detectPreviousRoom());
    });
  }

  /// 돌아갈 세션이 있는지 **서버에 쓰지 않고** 확인만 합니다.
  ///
  /// 진행 중 게임은 자동 복귀하고, 진행 전 대기실만 사용자에게 복귀 여부를 묻습니다.
  Future<void> _detectPreviousRoom() async {
    if (_restoreInFlight ||
        _waitingRoomOpen ||
        _detectionInFlight ||
        _declined ||
        !mounted) {
      return;
    }
    if (_restoredRoomProvider.isLeaving) return;
    if (_restoredRoomProvider.isInRoom) {
      setState(() {
        _checkingPreviousRoom = true;
        _returnNavigationPending = true;
      });
      await _openWaitingRoom();
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;

    _detectionInFlight = true;
    setState(() {
      _checkingPreviousRoom = true;
      _detectionFailed = false;
    });
    try {
      final previous = _loadPreviousSession();
      final restorable = await _restoredRoomProvider.detectRestorableSession();
      if (!mounted || _declined) return;
      if (restorable == RestorableSession.activeGame) {
        // 진행 중 게임은 사용자가 이미 참가 중인 세션입니다. 로비에 선택 화면을
        // 만들지 않고 같은 membership·자리·손패를 복원해 게임으로 돌아갑니다.
        setState(() {
          _restorable = RestorableSession.none;
          _returnNavigationPending = true;
        });
        unawaited(_acceptReturn(automatic: true));
      } else {
        // 화면에 보여 줄 방 코드와 그 방에서 쓰던 내 캐릭터입니다.
        final session = restorable == RestorableSession.none
            ? null
            : await previous;
        if (!mounted || _declined) return;
        setState(() {
          _previousSession = session;
          _returnFailed = false;
          _restorable = restorable;
        });
      }
    } catch (_) {
      if (mounted && !_declined) setState(() => _detectionFailed = true);
    } finally {
      _detectionInFlight = false;
      if (mounted && !_returnNavigationPending) {
        setState(() => _checkingPreviousRoom = false);
      }
    }
  }

  /// 읽지 못해도 돌아갈 수 있으므로 방 코드 없이 묻습니다.
  Future<PlayerRoomSession?> _loadPreviousSession() async {
    try {
      return await PlayerRoomSessionStore.instance.load();
    } on Object {
      return null;
    }
  }

  /// 이름이 없는 게스트 계정이면 로비 위에 닉네임 → 캐릭터 설정 창을 띄웁니다.
  ///
  /// 이전 방 확인이 끝나고 로비가 보일 때 한 번만 확인합니다. 두 단계를 마쳐야
  /// 서버에 함께 저장되므로, 중간에 앱을 끄면 다음 실행에 다시 1단계부터 뜹니다.
  /// 태블릿 로비에는 이 호출이 없어 휴대폰에서만 뜹니다.
  Future<void> _maybeShowProfileSetup() async {
    if (_profileSetupChecked) return;
    _profileSetupChecked = true;
    User? user;
    try {
      user = widget.profileSetupUser != null
          ? widget.profileSetupUser!()
          : FirebaseBackend.auth.currentUser;
    } catch (_) {
      return;
    }
    if (!await PhoneProfileSetup.needsSetup(user)) return;
    if (!mounted ||
        _waitingRoomOpen ||
        _restoreInFlight ||
        ModalRoute.of(context)?.isCurrent != true) {
      // 로비가 가려졌으면 다음에 로비로 돌아왔을 때 다시 확인합니다.
      _profileSetupChecked = false;
      return;
    }
    // 새 로비의 두 단계 설정 창(닫을 수 없음)을 띄웁니다.
    setState(() => _profileSetupRequired = true);
  }

  /// 진행 중 게임은 자동으로, 대기실은 사용자가 선택한 뒤 참가자를 되살립니다.
  Future<void> _acceptReturn({bool automatic = false}) async {
    if (_restoreInFlight || _waitingRoomOpen || !mounted) return;
    // 라우트 확인을 복원 호출보다 먼저 합니다. restorePlayerRoom()은 서버에
    // 참가자를 다시 만들고 heartbeat를 시작하므로, 결과를 버릴 상황이면 애초에
    // 부르지 않아야 합니다.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    setState(() {
      _restoreInFlight = true;
      _checkingPreviousRoom = true;
      _returnNavigationPending = true;
      _returnFailed = false;
    });
    final started = Stopwatch()..start();
    var restored = false;
    try {
      restored = await _restoredRoomProvider.restorePlayerRoom();
    } catch (_) {
      /* retain the saved membership */
    }
    final seating = SessionReturnPrompt.seating - started.elapsed;
    if (restored && !automatic && seating > Duration.zero) {
      // 내 캐릭터가 자리에 다 앉은 뒤에 대기실을 엽니다.
      await Future<void>.delayed(seating);
    }
    if (!mounted) return;
    setState(() {
      _restoreInFlight = false;
      if (!restored) {
        _returnFailed = !automatic;
        _returnNavigationPending = false;
        _checkingPreviousRoom = false;
        if (automatic) _detectionFailed = true;
      }
    });
    if (!restored) return;
    await _openWaitingRoom();
  }

  Future<void> _declineReturn() async {
    setState(() {
      _declined = true;
      _restoreInFlight = true;
    });
    // 명시적 복귀 거절은 기존 퇴장 의도를 처리한 뒤 저장 세션을 정리합니다.
    try {
      await _restoredRoomProvider.declineRestorableSession();
      if (mounted) setState(() => _restorable = RestorableSession.none);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _declined = false;
        _detectionFailed = true;
      });
      MosiAlert.show(
        context,
        GameLocale.select(
          ko: '퇴장 결과를 확인하지 못했습니다. 연결 복구 후 다시 확인합니다.',
          en: 'Could not confirm that you left. It will be checked after reconnecting.',
          zhHans: '无法确认退出结果。恢复连接后将再次确认。',
          zhHant: '無法確認退出結果。恢復連線後將再次確認。',
        ),
        kind: MosiAlertKind.failed,
      );
    } finally {
      if (mounted) setState(() => _restoreInFlight = false);
    }
  }

  Future<void> _openWaitingRoom() async {
    if (_waitingRoomOpen ||
        !mounted ||
        !_restoredRoomProvider.isInRoom ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _waitingRoomOpen = true;
    await Navigator.of(context).push<void>(
      PhoneFlowRoute<void>(
        builder: (_) => PhoneRoomWaiting(provider: _restoredRoomProvider),
      ),
    );
    _waitingRoomOpen = false;
    if (mounted) {
      setState(() {
        _restorable = RestorableSession.none;
        _returnNavigationPending = false;
        _checkingPreviousRoom = false;
      });
    }
  }

  /// 직접 입장한 대기실에서 돌아오면 방 상태를 다시 확인합니다.
  void _handleJoinFinished() {
    // 방금 직접 입장했다면 묻지 않고 그 방을 씁니다. 새로 들어간 방을 두고
    // '돌아가시겠어요?'를 묻는 것은 말이 되지 않습니다.
    _declined = false;
    if (mounted) unawaited(_detectPreviousRoom());
  }

  @override
  void dispose() {
    _connectionSubscription?.cancel();
    if (widget.roomProvider == null) _restoredRoomProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 행사가 바뀌면 바탕색도 다시 읽습니다.
    SpecialDayThemeScope.of(context);
    final lobbyBackground = LobbyProtoStyle.canvasTint;
    final white = context.mosiColor(MosiColors.white);
    // 복귀 버튼을 누른 뒤에는 서버 복원이 끝나 대기실 route가 화면을 덮을 때까지
    // 같은 안내를 유지합니다. 초기화 배경으로 교체하면 시즌 키 컬러(빨강)가
    // 대기실로 넘어가기 직전에 한 프레임 드러납니다.
    if (_restorable != RestorableSession.none) {
      return SessionReturnPrompt(
        isBusy: _restoreInFlight,
        failed: _returnFailed,
        roomCode: _previousSession?.roomCode,
        characterId: _previousSession?.characterId,
        onReturn: () => unawaited(_acceptReturn()),
        onDecline: () => unawaited(_declineReturn()),
      );
    }
    if (_checkingPreviousRoom) return const AppStartupSurface();
    if (_detectionFailed) {
      return AppStartupSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MosiText(
              '이전 게임을 확인하지 못했어요.'.localized,
              style: TextStyle(color: white),
            ),
            const SizedBox(height: 16),
            MosiButton(
              label: '다시 시도'.localized,
              onPressed: () => unawaited(_detectPreviousRoom()),
            ),
          ],
        ),
      );
    }
    if (!_profileSetupChecked && !_waitingRoomOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_maybeShowProfileSetup());
      });
    }
    final lobby = PlatformAnnouncementHost(
      child: ListenableBuilder(
        listenable: _restoredRoomProvider,
        builder: (context, child) => LobbyConnectionBand(
          connectionChanges: _restoredRoomProvider.isInRoom
              ? _serverConnection
              : null,
          child: child!,
        ),
        child: Scaffold(
          backgroundColor: lobbyBackground,
          // 키보드가 올라와도 화면을 줄이지 않고, 적는 칸만 그 위로 올립니다.
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            top: false,
            bottom: false,
            // 휴대폰은 방에 참여하는 기기라 보유 게임 책장 대신 시안의 QR·방
            // 코드 화면을 보여 줍니다. 보유 게임 책장은 태블릿 로비에만 둡니다.
            child: NewGuiPhoneLobby(
              gameCatalog: widget.gameCatalog,
              roomProvider: _restoredRoomProvider,
              busy: _restoreInFlight || _waitingRoomOpen,
              onJoinFinished: _handleJoinFinished,
              scanMemory: _scanMemory,
              requireProfileSetup: _profileSetupRequired,
              onProfileSetupDone: () =>
                  setState(() => _profileSetupRequired = false),
            ),
          ),
        ),
      ),
    );
    // 휴대폰은 참가용 로비이므로 모든 시즌에서 로비 BGM·폭죽 효과음을
    // 재생하지 않습니다. 시즌 음악은 태블릿 로비에서만 관리합니다.
    return lobby;
  }
}
