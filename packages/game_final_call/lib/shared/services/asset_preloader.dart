import 'package:game_kit/core/assets/game_asset_preloader.dart';
// [game_loading.dart] 는 파이널콜에서 사용하는 게임 진입 전 로딩과 준비 흐름을 관리하는 파일이다.
//
// - [Package] : 파이널콜
// - [Loading] : 게임 진입 전 로딩과 준비 흐름을 관리함
//
// 즉, 화면과 서버가 준비되기 전에 게임이 시작되지 않게 처리하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_final_call/game_assets.dart';
import 'package:game_final_call/game_sounds.dart';
import 'package:game_final_call/gen/assets.gen.dart';

// ============================================================

// ---------------------------------------------------------------------------
// Final Call 에셋 사전 준비
// ---------------------------------------------------------------------------
/// 게임 화면에서 최초 표시될 이미지와 방 캐릭터를 미리 디코딩합니다.
///
/// Liar's Poker의 `preloadLiarsPokerAssets`와 같은 규약입니다. 하지 않으면
/// 분배 직후 손패·배경이 처음 디코딩되며 한 프레임 번쩍입니다.
///
/// 배경음악은 반복 재생이라 `GameBackgroundMusic` 전용 플레이어가 스트리밍으로
/// 처리하며 여기서 준비하지 않습니다.
Future<void> preloadFinalCallAssets(
  BuildContext context, {
  required Iterable<String> characterIds,
  bool isPhone = false,
}) {
  final images = <GameImage>[
    if (isPhone) Assets.games.finalCall.images.modal.modalImageDoor.game,
  ];
  return preloadGameAssets(
    context,
    GameAssetPreloadPlan(
      gameId: 'final_call',
      images: images.map((image) => image.provider()),
      characterIds: characterIds,
      effects: FinalCallSounds.preloadTargets,
      narration: FinalCallSounds.narrationTargets,
    ),
  );
}
