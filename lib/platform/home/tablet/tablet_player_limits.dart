import 'package:game_kit/template_game.dart';
import 'package:project00/platform/home/gamelist/models/game_info.dart';
import 'package:project00/platform/home/room/services/room_common.dart';

/// 게임을 시작할 수 있는 인원입니다.
///
/// 시작 검사([launchTabletGame])와 로비 시작 버튼이 같은 규칙을 쓰도록 한곳에
/// 둡니다. [counts]가 있으면 그 인원 수에서만 시작할 수 있습니다.
typedef TabletPlayerLimits = ({int min, int max, List<int>? counts});

/// 기본 윷놀이는 예전 패키지가 고정 인원을 알려도 2–4명 범위를 씁니다. 전략
/// 변형은 정해진 4인 규칙을 그대로 둡니다.
TabletPlayerLimits tabletPlayerLimits(GameInfo game, GameCatalog catalog) {
  final yut = game.id == 'yut';
  return (
    min: yut
        ? 2
        : game.minPlayers > 0
        ? game.minPlayers
        : 2,
    max: yut
        ? 4
        : game.maxPlayers > 0
        ? game.maxPlayers
        : RoomLimits.defaultMaxPlayers,
    counts: yut ? null : catalog.find(game.id)?.supportedPlayerCounts,
  );
}
