// [hand_order.dart] 는 ELEVEN 휴대폰 손패를 어떤 순서로 늘어놓을지 정하는 파일이다.
//
// - [Package] : ELEVEN
// - [State] : 색깔순(기본)·숫자순·내 순서와 타일 가운데 좌표
//
// 보기 순서만 다루고 서버에는 보내지 않는다. 시안 SortLab3의 규칙을 그대로 옮겼다.

// ========================[ import ]==========================
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';

// ============================================================

enum ElevenHandSort { color, number, mine }

@immutable
class ElevenHandOrder {
  const ElevenHandOrder({this.sort = ElevenHandSort.color, this.mine});

  final ElevenHandSort sort;

  /// 끌어서 만든 순서. 한 번도 끌지 않았으면 null입니다.
  final List<int>? mine;

  static const byColor = [0, 2, 4, 6, 8, 11, 1, 3, 5, 7, 9];
  static const byNumber = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11];

  List<int> get tiles => switch (sort) {
    ElevenHandSort.color => byColor,
    ElevenHandSort.number => byNumber,
    ElevenHandSort.mine => mine ?? byColor,
  };

  /// 정렬 버튼: 숫자순 → 색깔순 → (만들어 둔 것이 있으면) 내 순서 → 숫자순.
  ElevenHandOrder next() => ElevenHandOrder(
    sort: switch (sort) {
      ElevenHandSort.number => ElevenHandSort.color,
      ElevenHandSort.color when mine != null => ElevenHandSort.mine,
      _ => ElevenHandSort.number,
    },
    mine: mine,
  );

  /// 끌어서 놓은 순서를 받습니다. 바뀐 것이 없으면 정렬도 그대로 둡니다.
  ElevenHandOrder dropped(List<int> order) => listEquals(order, tiles)
      ? this
      : ElevenHandOrder(
          sort: ElevenHandSort.mine,
          mine: List.unmodifiable(order),
        );

  /// [order]에서 [tile]을 [index]번째 자리로 옮긴 순서입니다.
  static List<int> moved(List<int> order, int tile, int index) => [...order]
    ..remove(tile)
    ..insert(index, tile);

  /// [index]번째 타일의 가운데 x. 색깔순일 때만 흑과 백 사이가 더 벌어집니다.
  static double centerX(int index, {required bool grouped}) => grouped
      ? ElevenRoomLayout.tileFirstGrouped +
            index * ElevenRoomLayout.tilePitch +
            (index > 5 ? ElevenRoomLayout.tileGroupGap : 0)
      : ElevenRoomLayout.tileFirstEven + index * ElevenRoomLayout.tilePitch;

  /// 끌고 있는 손가락 x에서 가장 가까운 자리입니다.
  static int slotAt(double x) =>
      ((x - ElevenRoomLayout.tileFirstEven) / ElevenRoomLayout.tilePitch)
          .round()
          .clamp(0, byColor.length - 1);

  /// 놓여 있는 [tile]의 가운데 자리(844×390 좌표)입니다.
  Offset centerOf(int tile) => Offset(
    centerX(tiles.indexOf(tile), grouped: sort == ElevenHandSort.color),
    ElevenRoomLayout.tileY,
  );
}
