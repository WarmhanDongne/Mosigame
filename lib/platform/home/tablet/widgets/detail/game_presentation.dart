import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'game_detail_previews.dart';
import 'game_cinematic.dart';

enum ShelfAccent { primary, secondary, gold }

/// 플랫폼 표시 등록부. 게임 규칙/실행 registry와 분리된 화면 조립 설정입니다.
class GamePresentation {
  const GamePresentation({
    required this.preview,
    required this.parts,
    this.cinematic,
    this.partsBackground,
    this.yutStoreDetail = false,
    this.tutorialForeground = Colors.white,
    this.shelfAccent = ShelfAccent.secondary,
  });
  final Widget Function() preview;
  final Widget Function(int? playerCount) parts;
  final Widget Function()? cinematic;
  final Color Function({MosiColorTheme mosiTheme})? partsBackground;
  final bool yutStoreDetail;
  final Color tutorialForeground;
  final ShelfAccent shelfAccent;
}

abstract final class GamePresentationCatalog {
  static GamePresentation? find(String id) => entries[id];
  static const entries = <String, GamePresentation>{
    'liars_poker': GamePresentation(
      preview: GamePreviewBuilders.liars,
      parts: GamePartsBuilders.liars,
      cinematic: GameCinematicBuilders.liars,
      partsBackground: GamePartsBuilders.liarsBackground,
      shelfAccent: ShelfAccent.primary,
    ),
    'final_call': GamePresentation(
      preview: GamePreviewBuilders.finalCall,
      parts: GamePartsBuilders.finalCall,
      cinematic: GameCinematicBuilders.finalCall,
      partsBackground: GamePartsBuilders.finalCallBackground,
      tutorialForeground: MosiColors.ink,
    ),
    'mafia': GamePresentation(
      preview: GamePreviewBuilders.mafia,
      parts: GamePartsBuilders.mafia,
    ),
    'holdem': GamePresentation(
      preview: GamePreviewBuilders.holdem,
      parts: GamePartsBuilders.holdem,
    ),
    'yut': GamePresentation(
      preview: GamePreviewBuilders.yutClassic,
      parts: GamePartsBuilders.yutClassic,
      yutStoreDetail: true,
    ),
    'strategy_yut': GamePresentation(
      preview: GamePreviewBuilders.yutStrategy,
      parts: GamePartsBuilders.yutStrategy,
      yutStoreDetail: true,
    ),
    'strategy_yut_edition': GamePresentation(
      preview: GamePreviewBuilders.yutEdition,
      parts: GamePartsBuilders.yutEdition,
      yutStoreDetail: true,
    ),
    'russian_roulette': GamePresentation(
      preview: GamePreviewBuilders.roulette,
      parts: GamePartsBuilders.rouletteGame,
      cinematic: GameCinematicBuilders.roulette,
      partsBackground: GamePartsBuilders.rouletteBackground,
      tutorialForeground: MosiColors.ink,
      shelfAccent: ShelfAccent.gold,
    ),
    'eleven': GamePresentation(
      preview: GamePreviewBuilders.elevenGame,
      parts: GamePartsBuilders.elevenGame,
      cinematic: GameCinematicBuilders.eleven,
      partsBackground: GamePartsBuilders.elevenBackground,
    ),
  };
}
