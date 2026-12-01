// seat_positions.dart: ELEVEN 자리 배치 화면의 이름 카드 위치를 계산합니다.
//
// - [Package] : ELEVEN
// - [PlayerLayout] : 공용 자리 배치 편집기에 넘기는 게임별 좌석 좌표
//
// 시안: Claude Design 'ELEVEN · 화면 디자인 (복구본)'의 SeatEleven(가로)·
// SeatElevenPortrait(세로). 두 이름 카드가 테이블 위·아래에 같은 간격으로 놓입니다.

// ========================[ import ]==========================
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:game_kit/mosi_ui/mosi_game_art.dart';
import 'package:game_kit/player_layouts/services/player_slot_positions.dart';

// ============================================================

/// 시안의 이름 카드–테이블 간격입니다(가로 1194×834 화면 기준).
const double elevenSeatTableGap = 44;

/// 시안 가로 화면의 콘텐츠 판 높이(834 - 상단 줄 72)에서 나온 테이블 지름입니다.
/// 간격을 테이블 크기에 비례해 늘리고 줄이는 기준입니다.
final double _designTableDiameter = seatingTableDiameter(const Size(1194, 762));

/// 카드가 콘텐츠 판 가장자리에 붙지 않도록 남기는 최소 여백입니다.
const double _boardEdge = 8;

/// 이 테이블 기준 간격입니다. 판이 작으면 위·아래 간격을 똑같이 줄입니다.
double elevenSeatGap({required Size boardSize, required Size cardSize}) {
  final geometry = _TableGeometry(boardSize);
  final preferred =
      elevenSeatTableGap * geometry.diameter / _designTableDiameter;
  // 위쪽 카드가 판 위로, 아래쪽 카드가 판 아래로 나가지 않는 가장 큰 간격입니다.
  final room = math.min(
    geometry.top - cardSize.height - _boardEdge,
    boardSize.height - geometry.bottom - cardSize.height - _boardEdge,
  );
  return math.max(0.0, math.min(preferred, room));
}

/// ELEVEN 자리 배치 카드의 좌측 상단 정규화 좌표입니다.
///
/// 첫 자리(seat 0)는 테이블 아래, 둘째 자리(seat 1)는 테이블 위입니다. 게임
/// 판(`ElevenTabletBoardView`)이 seat 0을 아래에, seat 1을 위(180도 회전)에
/// 그리므로, 자리 배치에서 본 위치가 게임 화면에서도 그대로 이어집니다.
/// 2인이 아니면 공용 면 자리 좌표를 씁니다(ELEVEN은 항상 2인입니다).
List<Offset> elevenSeatingCardTopLeftPositions({
  required int playerCount,
  required Size boardSize,
  required Size cardSize,
}) {
  if (playerCount != 2 || boardSize.isEmpty) {
    return sideSeatingCardTopLeftPositions(
      playerCount: playerCount,
      boardSize: boardSize,
      cardSize: cardSize,
    );
  }
  final geometry = _TableGeometry(boardSize);
  final gap = elevenSeatGap(boardSize: boardSize, cardSize: cardSize);
  final left = (boardSize.width - cardSize.width) / 2;
  return [
    Offset(left / boardSize.width, (geometry.bottom + gap) / boardSize.height),
    Offset(
      left / boardSize.width,
      (geometry.top - gap - cardSize.height) / boardSize.height,
    ),
  ];
}

/// 편집기가 그리는 테이블 원의 위·아래 끝입니다(ELEVEN 좌석 테마 기준).
class _TableGeometry {
  factory _TableGeometry(Size boardSize) {
    final diameter = seatingTableDiameter(boardSize);
    const theme = MosiSeatTheme.eleven;
    final visible = diameter * theme.tableFit;
    final centerY = boardSize.height / 2 + diameter * theme.tableDy;
    return _TableGeometry._(
      diameter,
      centerY - visible / 2,
      centerY + visible / 2,
    );
  }

  const _TableGeometry._(this.diameter, this.top, this.bottom);

  final double diameter;
  final double top;
  final double bottom;
}
