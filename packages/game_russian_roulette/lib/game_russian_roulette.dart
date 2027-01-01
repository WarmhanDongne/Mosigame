import 'package:flutter/widgets.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/session/game_play_registration.dart';
import 'package:game_kit/tutorial/game_tutorial.dart';
import 'package:game_russian_roulette/src/phone.dart';
import 'package:game_russian_roulette/src/service.dart';
import 'package:game_russian_roulette/src/tablet.dart';
import 'package:game_russian_roulette/src/tutorial.dart';

class RussianRouletteGame extends GuardedGameRegistration {
  const RussianRouletteGame();

  @override
  String get id => 'russian_roulette';

  @override
  String get title => GameLocale.select(
    ko: '러시안 룰렛',
    en: 'Russian Roulette',
    zhHans: '俄罗斯轮盘',
    zhHant: '俄羅斯輪盤',
  );

  @override
  List<int>? get supportedPlayerCounts => const [2, 3, 4, 5, 6, 7, 8];

  @override
  String get leaveFunctionName => 'game_russian_roulette_leave_game';

  @override
  GameTutorial get tutorial => const RussianRouletteTutorial();

  @override
  Future<void> startGame(String roomCode, {Map<String, Object?>? options}) =>
      RussianRouletteService().command.startGame(roomCode);

  @override
  Widget phone(GamePlayPhoneEntry entry) => RussianRoulettePhoneScreen(
    roomCode: entry.roomCode,
    provider: entry.provider,
    onExitRoom: entry.onExitRoom,
  );

  @override
  Widget tablet(GamePlayTabletEntry entry) => RussianRouletteTabletScreen(
    roomCode: entry.roomCode,
    provider: entry.provider,
    playerLayout: entry.layout,
  );
}
