import 'package:flutter/foundation.dart';
import 'package:game_kit/gen/assets.gen.dart';

/// 앱에 넣어 둔 게임 표지와, 그 표지에서 시작하는 움직이는 미리보기입니다.
///
/// 영상의 첫 장면은 표지 그림과 같습니다. 표지를 바꿀 때는 영상도 함께 바꿔야
/// 커지는 순간 그림이 튀지 않습니다.
@immutable
class LobbyCoverArt {
  const LobbyCoverArt._({required this.image, this.preview});

  /// 멈춰 있을 때의 표지 그림입니다.
  final AssetGenImage image;

  /// 소리 없이 되풀이되는 미리보기 영상의 asset 경로입니다.
  ///
  /// 영상이 아직 없는 게임은 null이고, 눌러도 표지 그림이 그대로 커집니다.
  final String? preview;

  /// 표지가 아직 없는 게임은 null이며, 기존 표지를 그대로 씁니다.
  static LobbyCoverArt? of(String gameId) {
    final covers = Assets.images.covers;
    return switch (gameId) {
      'final_call' => LobbyCoverArt._(
        image: covers.lobbyFinalCallWebp,
        preview: covers.lobbyFinalCallMp4,
      ),
      'russian_roulette' => LobbyCoverArt._(
        image: covers.lobbyRussianRouletteWebp,
        preview: covers.lobbyRussianRouletteMp4,
      ),
      'yut' => LobbyCoverArt._(
        image: covers.lobbyYutWebp,
        preview: covers.lobbyYutMp4,
      ),
      'strategy_yut' => LobbyCoverArt._(
        image: covers.lobbyStrategyYutWebp,
        preview: covers.lobbyStrategyYutMp4,
      ),
      'heavy_thirteen' => LobbyCoverArt._(image: covers.lobbyHeavyThirteen),
      'mafia' => LobbyCoverArt._(image: covers.lobbyMafia),
      _ => null,
    };
  }

  /// 시작 화면을 가득 채우는 그림입니다. 표지가 없는 게임은 글자 없는 그림을 따로 씁니다.
  static AssetGenImage? startOf(String gameId) {
    final covers = Assets.images.covers;
    return switch (gameId) {
      'eleven' => covers.startEleven,
      'liars_poker' => covers.startLiarsPoker,
      _ => of(gameId)?.image,
    };
  }
}
