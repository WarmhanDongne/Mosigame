import 'package:game_kit/core/assets/game_asset_preloader.dart';
// [asset_preloader.dart] 게임 진입 전에 필요한
// 라이어스 포커 이미지·룰렛·효과음·음성 자산을 미리 준비하는 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_liars_poker/game_assets.dart';
import 'package:game_liars_poker/game_sounds.dart';
import 'package:game_liars_poker/gen/assets.gen.dart';

// ============================================================

/// 게임 화면에서 최초 표시될 게임 이미지와 방 캐릭터를 미리 디코딩합니다.
Future<void> preloadLiarsPokerAssets(
  BuildContext context, {
  required Iterable<String> characterIds,
}) {
  final assets = Assets.games.liarsPoker.images;
  final images = <GameImage>[
    ...assets.cards.values.game,
    ...assets.button.values.game,
    ...assets.icons.values.game,
    ...assets.modal.values.game,
    ...assets.other.values.game,
  ];
  return preloadGameAssets(
    context,
    GameAssetPreloadPlan(
      gameId: 'liars_poker',
      images: images.map((image) => image.provider()),
      characterIds: characterIds,
      effects: LiarsPokerSounds.preloadTargets,
      narration: LiarsPokerSounds.narrationTargets,
    ),
  );
}
