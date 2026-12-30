import 'package:flutter/widgets.dart';
import 'package:game_heavy_thirteen/game_copy.dart';
import 'package:game_heavy_thirteen/phone/phone_board.dart';
import 'package:game_heavy_thirteen/shared/models/game_state.dart';
import 'package:game_heavy_thirteen/shared/services/commands.dart';
import 'package:game_heavy_thirteen/tablet/tablet_board.dart';
import 'package:game_kit/session/game_play_registration.dart';

/// 무거운 13: 돌과 칩을 몰래 내고, 합이 13이 되지 않게 짐꾼 등에 쌓습니다.
class HeavyThirteenGame extends GamePlayRegistration {
  const HeavyThirteenGame();

  @override
  String get id => 'heavy_thirteen';
  @override
  String get title => HeavyCopy.title;
  @override
  String get leaveFunctionName => HeavyCommands.leave;
  @override
  List<int> get supportedPlayerCounts => HeavyRules.players;
  @override
  HeavyCommands get commands => const HeavyCommands();

  @override
  Widget phone(GamePlayPhoneEntry entry) => HeavyPhoneGame(
    commands: commands,
    roomCode: entry.roomCode,
    onExitRoom: entry.onExitRoom,
  );

  @override
  Widget tablet(GamePlayTabletEntry entry) => HeavyTabletGame(
    commands: commands,
    roomCode: entry.roomCode,
    provider: entry.provider,
    corners: HeavyTabletGame.cornersOf(entry.layout),
  );
}
