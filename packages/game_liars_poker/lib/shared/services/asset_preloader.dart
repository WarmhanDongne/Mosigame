import 'package:game_kit/core/assets/game_asset_preloader.dart';
// [asset_preloader.dart] 게임 진입 전에 필요한
// 라이어스 포커 이미지·룰렛·효과음·음성 자산을 미리 준비하는 파일이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_liars_poker/game_assets.dart';
import 'package:game_liars_poker/game_sounds.dart';
import 'package:game_liars_poker/gen/assets.gen.dart';

// ============================================================

/// Liar's Poker 로딩 화면에 표시할 전략 팁입니다.
///
/// 실제 규칙과 어긋나면 안내가 아니라 혼란이 되므로, 규칙이 바뀌면 태블릿
/// 룰북(`tablet/widgets/rulebook.dart`)의 대표 카드 목록과 함께 고칩니다.
const liarsPokerLoadingTips = <String>[
  '모든 제출은 진실 카드라고 주장합니다. 거짓 카드를 섞을 수 있습니다.',
  '각자 5장을 받고, 3장은 끝까지 공개하지 않습니다.',
  '한 번에 3장까지 낼 수 있습니다. 많이 낼수록 들켰을 때 잃는 것도 커집니다.',
  '룰렛에서 살아남아도 다음 룰렛은 더 불리해집니다. 두 번은 피하세요.',
  '세 번째 룰렛은 12칸 중 11칸이 탈락입니다. 그 전에 승부를 보세요.',
  'LIAR는 확신이 들 때만 외치세요. 틀리면 내가 룰렛을 돌립니다.',
  '진실·거짓 카드의 전체 장수와 내 손패를 함께 보면 상대를 의심할 근거가 생깁니다.',
  '상대가 낸 장수를 세어 두면 손패가 언제 바닥나는지 보입니다.',
  '카드가 남은 사람이 나 혼자가 되면 FOLD로 의심을 접을 수 있습니다.',
  '남은 사람이 둘뿐일 때 LIAR 판정에 실패하면 룰렛이 한 단계 불리해집니다.',
  '망설임 없이 바로 낸 카드가 언제나 진실은 아닙니다.',
  '같은 방식으로만 속이면 패턴이 읽힙니다. 진실도 섞어 내세요.',
  '상대가 나를 정직한 사람으로 여기게 만들면 결정적인 순간에 통합니다.',
  '손패를 먼저 비워도 승리가 아닙니다. 마지막까지 살아남아야 이깁니다.',
];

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
