import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:game_kit/core/assets/game_asset_store.dart';
import 'package:game_kit/core/constants/room_character.dart';
import 'package:game_kit/core/diagnostics/crash_reporting.dart';
import 'package:game_kit/recovery/services/required_image.dart';
import 'package:game_kit/sound/sound_effects.dart';

/// 게임은 준비할 목록만 제공하고 수명/메모리/실패 정책은 공유합니다.
class GameAssetPreloadPlan {
  const GameAssetPreloadPlan({
    required this.gameId,
    required this.images,
    required this.characterIds,
    this.effects = const [],
    this.narration = const [],
    this.batchSize = 4,
  }) : assert(batchSize > 0);
  final String gameId;
  final Iterable<ImageProvider> images;
  final Iterable<String> characterIds;
  final Iterable<String> effects;
  final Iterable<String> narration;
  final int batchSize;
}

Future<void> preloadGameAssets(
  BuildContext context,
  GameAssetPreloadPlan plan,
) async {
  try {
    await GameAssetStore.instance.prepareGame(plan.gameId);
  } catch (error, stack) {
    CrashReporting.recordError(error, stack, reason: '${plan.gameId} 에셋 준비');
  }
  if (!context.mounted) return;
  final sound = SoundEffects.of(context);
  if (sound != null) {
    unawaited(sound.preloadEffects(plan.effects, scope: plan.gameId));
    unawaited(
      sound.preloadEffects(plan.narration, solo: true, scope: plan.gameId),
    );
  }
  final images = <ImageProvider>{
    ...plan.images,
    for (final id in plan.characterIds.toSet())
      AssetImage(roomCharacterAssetPath(id)),
  }.toList(growable: false);
  for (var i = 0; i < images.length; i += plan.batchSize) {
    if (!context.mounted) return;
    final end = (i + plan.batchSize).clamp(0, images.length);
    await Future.wait(
      images
          .sublist(i, end)
          .map((image) => precacheRequiredImage(image, context)),
    );
  }
}
