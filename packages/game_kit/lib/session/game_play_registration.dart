// [game_play_registration.dart] 는 새 디자인 게임을 플랫폼에 등록하는 공통 부분을 모은 파일이다.
import 'package:flutter/widgets.dart';
import 'package:game_kit/core/layout/app_orientation.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/models/game_room_context.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';
import 'package:game_kit/recovery/widgets/critical_network_guard.dart';
import 'package:game_kit/session/game_play_session.dart';
import 'package:game_kit/shared/widgets/game_route_exit.dart';
import 'package:game_kit/template_game.dart';

typedef GamePlayPhoneEntry = ({
  String roomCode,
  GameRoomContext provider,
  Future<bool> Function() onExitRoom,
});
typedef GamePlayTabletEntry = ({
  String roomCode,
  GameRoomContext provider,
  PlayerLayoutModel layout,
});

/// 두 기기 화면을 끊김 안내로 감싸고, 나갈 때 위에 뜬 창까지 함께 닫는 게임입니다.
///
/// 게임은 이름·인원·시작 명령과 두 화면([phone], [tablet])만 채웁니다. 시작 명령이
/// 공용 형식이면 [GamePlayRegistration]을 씁니다.
abstract class GuardedGameRegistration extends TemplateGame {
  const GuardedGameRegistration();

  Widget phone(GamePlayPhoneEntry entry);
  Widget tablet(GamePlayTabletEntry entry);

  @override
  int? get fixedPlayerCount => null;
  @override
  PhoneGameOrientation get phoneOrientation =>
      PhoneGameOrientation.portraitOnly;

  @override
  Stream<String?> watchStatus(String roomCode) => GamePlayQueries()
      .watchStatus(roomCode)
      .map((event) => event.snapshot.value as String?);

  @override
  Widget buildPhoneScreen({
    required String roomCode,
    required GameRoomContext provider,
    required Future<bool> Function() onExitRoom,
  }) => Builder(
    builder: (context) => CriticalNetworkGuard(
      provider: provider,
      onExit: () => exitGameRoute(context),
      child: phone((
        roomCode: roomCode,
        provider: provider,
        onExitRoom: onExitRoom,
      )),
    ),
  );

  @override
  Widget buildTabletScreen({
    required PlayerLayoutModel playerLayout,
    required GameRoomContext provider,
    required String roomCode,
  }) => Builder(
    builder: (context) => CriticalNetworkGuard(
      provider: provider,
      exitLabel: GameLocale.select(
        ko: '대기실로',
        en: 'To lobby',
        zhHans: '返回大厅',
        zhHant: '返回大廳',
      ),
      onExit: () => exitGameRoute(context),
      child: tablet((
        roomCode: roomCode,
        provider: provider,
        layout: playerLayout,
      )),
    ),
  );
}

/// [GamePlayCommands]로 시작하는 게임입니다.
abstract class GamePlayRegistration extends GuardedGameRegistration {
  const GamePlayRegistration();

  GamePlayCommands get commands;

  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options}) =>
      GamePlayCommandService().startGame(commands, roomCode);
}
