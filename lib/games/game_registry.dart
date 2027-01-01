import 'package:game_kit/template_game.dart';
import 'package:game_final_call/game_final_call.dart';
import 'package:game_liars_poker/game_liars_poker.dart';
import 'package:game_heavy_thirteen/game_heavy_thirteen.dart';
import 'package:game_mafia/game_mafia.dart';
import 'package:game_yut/game_yut.dart';
import 'package:game_russian_roulette/game_russian_roulette.dart';
import 'package:game_eleven/game_eleven.dart';

final class GameRegistry implements GameCatalog {
  const GameRegistry();

  @override
  List<TemplateGame> get games => const [
    LiarsPokerGame(),
    FinalCallGame(),
    YutGame(),
    StrategyYutGame(),
    RussianRouletteGame(),
    ElevenGame(),
    HeavyThirteenGame(),
    MafiaGame(),
  ];

  @override
  TemplateGame? find(String id) {
    for (final game in games) {
      if (game.id == id) return game;
    }
    return null;
  }
}
