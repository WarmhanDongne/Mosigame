// [player_layout_skin.dart] 는 자리 배치 편집기의 겉모습만 바꿔 끼우는 약속이다.
//
// - [Package] : 게임 공통 기반
// - [PlayerLayout] : 태블릿의 플레이어 자리 배치와 편집 규칙을 관리함
//
// 즉, 끌기·맞바꾸기는 그대로 두고 플랫폼이 자기 디자인으로 화면을
// 그릴 수 있게 하기 위해 필요한 파일이다.

// ========================[ import ]==========================
import 'package:flutter/widgets.dart';
import 'package:game_kit/player_layouts/player_slot_positions.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/models/player_layout.dart';

// ============================================================

/// 위쪽 줄에 필요한 값입니다. 콜백이 null이면 잠깐 누를 수 없는 상태입니다.
@immutable
class PlayerLayoutTopBarData {
  const PlayerLayoutTopBarData({
    required this.hint,
    required this.playerCount,
    required this.mode,
    required this.showModes,
    this.onBack,
    this.onMode,
  });

  final String hint;
  final int playerCount;
  final SeatLayoutMode mode;
  final bool showModes;
  final VoidCallback? onBack;
  final ValueChanged<SeatLayoutMode>? onMode;
}

/// 이름 카드 한 장에 필요한 값입니다.
@immutable
class PlayerLayoutCardData {
  const PlayerLayoutCardData({
    required this.player,
    required this.seatNumber,
    required this.size,
    required this.selected,
    required this.dragging,
    this.team,
    this.teamSeatNumber = 0,
  });

  final PlayerLayoutPlayer player;
  final int seatNumber;
  final Size size;
  final bool selected;
  final bool dragging;

  /// 팀 게임이면 이 자리가 속한 팀입니다.
  final MosiSeatTeamSide? team;
  final int teamSeatNumber;
}

/// 자리 배치 화면의 겉모습입니다. 좌석 계산과 조작은 편집기가 맡습니다.
abstract class PlayerLayoutSkin {
  const PlayerLayoutSkin();

  /// 화면 전체 바탕색입니다.
  Color get baseColor;

  /// 자리 바꾸기 안내 화살표 색입니다.
  Color get tourColor;

  /// 배경을 깔고 그 위에 [stage]를 올립니다. 아래 조각들은 모두 이 안에서 그려집니다.
  Widget buildCanvas(BuildContext context, Widget stage);

  /// 이름 카드가 움직이는 판의 자리입니다.
  Rect boardRect(Size viewport, EdgeInsets safe);

  Size cardSize(Size boardSize, int playerCount);

  /// 설정 완료 버튼이 판의 오른쪽·아래에서 떨어지는 거리입니다.
  Offset doneInset(Size boardSize);

  /// 공용 좌석 좌표(카드 왼쪽 위, 0~1)를 이 디자인에 맞게 다듬습니다. 순서는
  /// 게임의 자리 번호이므로 바꾸지 않습니다.
  List<Offset> arrangeSlots({
    required List<Offset> positions,
    required SeatLayoutMode mode,
    required Size boardSize,
    required Size cardSize,
  }) => positions;

  Widget buildTopBar(BuildContext context, PlayerLayoutTopBarData data);
  Widget buildCard(BuildContext context, PlayerLayoutCardData data);
  Widget buildDoneButton(BuildContext context, VoidCallback? onPressed);

  /// 설정 완료를 누른 뒤 화면을 다 가리기까지의 시간입니다.
  Duration get startDuration;

  /// 설정 완료를 누르면 화면 맨 위에 올리는 시작 연출입니다. [progress]가 1이면
  /// 화면 전체를 가려야 하고, 준비에 실패하면 거꾸로 돌아갑니다. 서버가 게임을 준비하는
  /// 동안에는 1에서 멈춰 있으므로, 확정한 자리([layout])로 기다리는 모습을 그립니다.
  Widget buildStart(
    BuildContext context,
    Animation<double> progress,
    PlayerLayoutModel layout,
  );

  /// 팀 게임에서 양쪽 팀 카드 위에 붙는 이름입니다.
  Widget buildTeamHeading(BuildContext context, MosiSeatTeamSide team);
}

/// 자리마다 이름 카드의 왼쪽 위 좌표(0~1)입니다. 순서는 게임의 자리 번호입니다.
///
/// 자리 배치 화면과, 그 자리를 그대로 이어받는 시작 화면이 함께 씁니다.
List<Offset> seatSlotPositions({
  required int playerCount,
  required SeatLayoutMode mode,
  required Size boardSize,
  required Size cardSize,
  PlayerLayoutSkin? skin,
  SeatingCardPositionsBuilder? sidesBuilder,
  bool teams = false,
}) {
  final sides = mode == SeatLayoutMode.sides;
  final build = sides
      ? sidesBuilder ?? sideSeatingCardTopLeftPositions
      : seatingCardTopLeftPositions;
  final base = build(
    playerCount: playerCount,
    boardSize: boardSize,
    cardSize: cardSize,
  );
  // 게임이 직접 정한 면 좌표는 규칙이므로 스킨이 다듬지 않습니다.
  final positions = skin == null || (sides && sidesBuilder != null)
      ? base
      : skin.arrangeSlots(
          positions: base,
          mode: mode,
          boardSize: boardSize,
          cardSize: cardSize,
        );
  // 서버의 전략 윷 팀 규칙은 짝수 좌석=청군, 홀수 좌석=백군입니다.
  // 일반 4인 원형 자리의 아래 두 위치만 바꿔 각 팀을 좌우에 모읍니다.
  // 면 자리는 짝수·홀수가 이미 마주 앉아 있어 그대로 둡니다.
  return teams && playerCount == 4 && !sides
      ? [positions[0], positions[1], positions[3], positions[2]]
      : positions;
}
