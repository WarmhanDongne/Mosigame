import 'package:flutter/widgets.dart';
import 'package:game_kit/session/game_play_registration.dart';
import 'package:game_mafia/game_copy.dart';
import 'package:game_mafia/phone/phone_board.dart';
import 'package:game_mafia/shared/models/game_state.dart';
import 'package:game_mafia/shared/services/commands.dart';
import 'package:game_mafia/tablet/tablet_board.dart';

/// 마피아: 밤에는 휴대폰으로 몰래 움직이고, 낮에는 이야기하고 투표해 마피아를 찾습니다.
class MafiaGame extends GamePlayRegistration {
  const MafiaGame();

  @override
  String get id => 'mafia';
  @override
  String get title => MafiaCopy.title;
  @override
  String get leaveFunctionName => MafiaCommands.leave;
  @override
  List<int> get supportedPlayerCounts => MafiaTiming.players;
  @override
  MafiaCommands get commands => const MafiaCommands();

  @override
  Widget phone(GamePlayPhoneEntry entry) => MafiaPhoneGame(
    commands: commands,
    roomCode: entry.roomCode,
    onExitRoom: entry.onExitRoom,
  );

  @override
  Widget tablet(GamePlayTabletEntry entry) => MafiaTabletGame(
    commands: commands,
    roomCode: entry.roomCode,
    provider: entry.provider,
    corners: MafiaTabletGame.cornersOf(entry.layout),
  );
}
