import 'package:flutter/material.dart';
import 'package:game_kit/firebase/firebase_backend.dart';
import 'package:game_kit/player_layouts/player_layout_model.dart';
import 'package:game_kit/recovery/models/game_recovery_context.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:project00/platform/home/newgui/common/game_start_gate.dart';
import 'package:project00/platform/home/newgui/tablet/tablet_lobby_seat_skin.dart';
import 'package:project00/platform/theme/game_start_tokens.dart';

/// 태블릿 게임 화면을 준비될 때까지 시작 화면으로 덮습니다.
///
/// 새로 시작할 때와, 하던 게임으로 돌아올 때 모두 씁니다.
class TabletGameStartGate extends StatelessWidget {
  const TabletGameStartGate({
    super.key,
    required this.skin,
    required this.layout,
    required this.roomCode,
    required this.child,
    this.session,
  });

  final LobbySeatSkin skin;
  final PlayerLayoutModel layout;
  final String roomCode;
  final Widget child;

  /// 미리보기와 테스트에서만 넘깁니다.
  final GameRecoverySession? session;

  @override
  Widget build(BuildContext context) {
    final session =
        this.session ??
        GameRecoverySession.forRoom(
          roomCode,
          FirebaseBackend.auth.currentUser?.uid ?? '',
        );
    return GameStartGate(
      session: session,
      limit: GameStartSpec.tabletLimit,
      showsFailure: true,
      loading: (context, stage) => skin.startLoading(
        layout,
        stage: stage,
        onRetry: () => session.retry?.call(),
        // 게임 화면을 닫으면 여는 쪽이 방을 대기 상태로 되돌립니다.
        onLobby: () => exitGameRoute(context),
      ),
      child: child,
    );
  }
}
