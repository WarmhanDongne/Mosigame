// [tablet_lobby_return_guard.dart] 는 태블릿 게임 화면이 열려 있는 동안 서버가 방을
// 대기실로 되돌리면 안내를 잠시 보여 준 뒤 게임 화면을 닫는 공통 위젯이다.
//
// - [Platform] : 태블릿 홈
// - [Guard] : 결과 화면 인원 부족 로비 이동(#365)
//
// 즉, 게임마다 같은 처리를 넣지 않고 게임 라우트를 연 쪽에서 한 번 감싸기 위해 필요한 파일이다.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/game_flow/game_announcement.dart';
import 'package:game_kit/game_flow/game_flow_copy.dart';
import 'package:game_kit/shared/widgets/game_announcement_layer.dart';
import 'package:game_kit/widgets/game_route_exit.dart';
import 'package:project00/platform/home/room/providers/room_provider.dart';

/// 서버가 방을 대기실로 되돌렸는지입니다.
///
/// 결과 화면에서 참가자가 나가 다시 시작할 수 없는 인원이 되면 서버가 같은
/// 퇴장 트랜잭션에서 방 상태를 `waiting`으로 바꾸고 선택한 게임을 지웁니다.
/// 태블릿 게임 화면이 열려 있는 동안 이 상태가 되는 경로는 그것뿐입니다
/// (태블릿의 HOME·게임 종료는 게임 화면을 먼저 닫은 뒤 대기실로 되돌립니다).
bool isRoomReturnedToLobby(RoomProvider provider) =>
    provider.roomCode != null &&
    provider.roomStatus == 'waiting' &&
    !(provider.selectedGameId?.isNotEmpty ?? false);

/// 게임 화면 위에서 방이 대기실로 돌아가면 "인원 부족으로 로비로 이동합니다"를
/// [closeDelay] 동안 보여 준 뒤 게임 화면을 닫습니다.
///
/// 안내가 뜨면 게임 화면은 숨기고 입력도 막습니다. 다시 하기가 거부되어 실패
/// 안내가 떠 있어도, 방이 이미 대기실이면 그 안내 대신 로비 이동 안내만
/// 보입니다. 휴대폰은 같은 상태에서 바로 게임 화면을 닫습니다
/// (`ControllerReconnectGuard`).
class TabletLobbyReturnGuard extends StatefulWidget {
  const TabletLobbyReturnGuard({
    super.key,
    required this.listenable,
    required this.isReturnedToLobby,
    required this.child,
    this.onExit,
  });

  /// 안내를 보여 준 뒤 게임 화면을 닫기까지의 시간입니다.
  static const closeDelay = Duration(seconds: 1);

  /// 방 상태가 바뀔 때 알려 주는 대상입니다. 앱에서는 [RoomProvider]입니다.
  final Listenable listenable;

  /// 지금 방이 서버에 의해 대기실로 돌아간 상태인지입니다.
  final bool Function() isReturnedToLobby;

  final Widget child;

  /// 안내가 끝났을 때 부릅니다. 없으면 게임 라우트를 닫습니다.
  final VoidCallback? onExit;

  @override
  State<TabletLobbyReturnGuard> createState() => _TabletLobbyReturnGuardState();
}

class _TabletLobbyReturnGuardState extends State<TabletLobbyReturnGuard> {
  /// 게임 중 상태를 한 번이라도 봤는지입니다. 화면을 여는 순간의 낡은 값으로
  /// 닫히지 않게, 게임 중 상태를 본 뒤의 대기실 전환만 복귀로 봅니다.
  bool _observedGame = false;
  bool _returning = false;
  Timer? _exitTimer;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_handleChange);
    _handleChange();
  }

  @override
  void didUpdateWidget(covariant TabletLobbyReturnGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_handleChange);
      widget.listenable.addListener(_handleChange);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_handleChange);
    _exitTimer?.cancel();
    super.dispose();
  }

  void _handleChange() {
    if (_returning) return;
    final returned = widget.isReturnedToLobby();
    if (!returned) {
      _observedGame = true;
      return;
    }
    if (!_observedGame) return;
    _returning = true;
    _exitTimer = Timer(TabletLobbyReturnGuard.closeDelay, _exit);
    if (mounted) setState(() {});
  }

  void _exit() {
    if (!mounted) return;
    final onExit = widget.onExit;
    if (onExit != null) {
      onExit();
    } else {
      exitGameRoute(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Visibility(
          visible: !_returning,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: widget.child,
        ),
        if (_returning)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                key: const ValueKey('tablet-lobby-return-notice'),
                color: Colors.black,
                child: GameAnnouncementLayer(
                  announcement: GameAnnouncement.persistent(
                    id: 'insufficient-players-return-to-lobby',
                    text: GameFlowCopy.insufficientPlayersReturnToLobby,
                    blocksInteraction: true,
                  ),
                  // 게임 중 인원 부족 종료 안내와 같은 모양입니다.
                  style: const GameAnnouncementStyle(
                    fontFamily: null,
                    fontSize: 28,
                    gameStartFontSize: 58,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                    shadows: [Shadow(color: Colors.black, blurRadius: 12)],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
