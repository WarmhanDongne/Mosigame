// [pieces.dart] 는 짐꾼·돌·칩·뗏목 조각이 그림 한 장 어디에 있는지 적은 파일이다.
//
// 프로토타입의 3D 무대를 바로 위에서 내려다보고 찍은 `pieces.webp`의 칸 표입니다. 그림을 다시
// 뽑으면 이 표도 함께 만들어지므로 손으로 고치지 않습니다.
import 'dart:ui';

/// 그림 조각 하나입니다. [at]은 물체 중심에서 조각 왼쪽 위까지의 거리(판 단위)입니다.
class HeavyPiece {
  const HeavyPiece(this.source, this.at);
  final Rect source;
  final Offset at;

  /// 판 단위 1의 그림 길이입니다.
  static const pixelsPerUnit = 128.0;
  Size get size => source.size / pixelsPerUnit;
}

abstract final class HeavyPieces {
  static const crabBody = HeavyPiece(
    Rect.fromLTWH(0, 530, 710, 461),
    Offset(-2.7516, -1.7984),
  );
  static const crabClawL = HeavyPiece(
    Rect.fromLTWH(1406, 993, 117, 208),
    Offset(-2.0484, -2.6109),
  );
  static const crabClawR = HeavyPiece(
    Rect.fromLTWH(0, 1227, 115, 205),
    Offset(1.2016, -2.5797),
  );
  static const crabEyeL = HeavyPiece(
    Rect.fromLTWH(604, 1434, 63, 76),
    Offset(-0.6656, -2.1578),
  );
  static const crabEyeR = HeavyPiece(
    Rect.fromLTWH(669, 1434, 63, 76),
    Offset(0.1859, -2.1578),
  );
  static const crabPupil = HeavyPiece(
    Rect.fromLTWH(734, 1434, 37, 37),
    Offset(-0.5641, -2.1031),
  );
  static const raft = HeavyPiece(
    Rect.fromLTWH(1175, 530, 306, 278),
    Offset(-1.1687, -1.1141),
  );
  static const shell = HeavyPiece(
    Rect.fromLTWH(936, 993, 228, 227),
    Offset(-0.8172, -0.8953),
  );
  static const tray = HeavyPiece(
    Rect.fromLTWH(712, 530, 461, 461),
    Offset(-1.6969, -1.9078),
  );
  static const turtleBody = HeavyPiece(
    Rect.fromLTWH(0, 0, 481, 528),
    Offset(-1.8656, -1.8969),
  );
  static const turtleFinA = HeavyPiece(
    Rect.fromLTWH(937, 1227, 155, 143),
    Offset(-2.3578, -2.0375),
  );
  static const turtleFinB = HeavyPiece(
    Rect.fromLTWH(628, 1227, 139, 159),
    Offset(1.1344, -2.225),
  );
  static const turtleFinC = HeavyPiece(
    Rect.fromLTWH(497, 1434, 105, 99),
    Offset(-2.1625, 1.0641),
  );
  static const turtleFinD = HeavyPiece(
    Rect.fromLTWH(398, 1434, 97, 107),
    Offset(1.2984, 1.15),
  );
  static const turtleHead = HeavyPiece(
    Rect.fromLTWH(317, 1227, 135, 181),
    Offset(-0.3813, -2.8422),
  );
  static const turtlePupil = HeavyPiece(
    Rect.fromLTWH(804, 1434, 24, 26),
    Offset(-0.225, -2.4984),
  );
  static const whaleBody = HeavyPiece(
    Rect.fromLTWH(483, 0, 471, 525),
    Offset(-1.8031, -2.2406),
  );
  static const whaleFinL = HeavyPiece(
    Rect.fromLTWH(1383, 1227, 135, 132),
    Offset(-2.4281, -0.0922),
  );
  static const whaleFinR = HeavyPiece(
    Rect.fromLTWH(0, 1434, 135, 132),
    Offset(1.4078, -0.0922),
  );
  static const whalePupil = HeavyPiece(
    Rect.fromLTWH(773, 1434, 29, 31),
    Offset(-1.2406, -1.6),
  );
  static const whaleTail = HeavyPiece(
    Rect.fromLTWH(1166, 993, 238, 217),
    Offset(-0.8656, 1.1656),
  );
  static const stones = [
    HeavyPiece(Rect.fromLTWH(271, 1434, 125, 120), Offset(-0.4047, -0.5375)),
    HeavyPiece(Rect.fromLTWH(137, 1434, 132, 122), Offset(-0.4672, -0.5453)),
    HeavyPiece(Rect.fromLTWH(1242, 1227, 139, 135), Offset(-0.4672, -0.6078)),
    HeavyPiece(Rect.fromLTWH(1094, 1227, 146, 141), Offset(-0.5141, -0.6156)),
    HeavyPiece(Rect.fromLTWH(769, 1227, 166, 157), Offset(-0.6078, -0.6469)),
    HeavyPiece(Rect.fromLTWH(454, 1227, 172, 164), Offset(-0.5922, -0.7094)),
    HeavyPiece(Rect.fromLTWH(117, 1227, 198, 189), Offset(-0.725, -0.8188)),
  ];

  /// 빨강·초록·파랑·무지개 칩을 놓은 받침입니다.
  static const mats = [
    HeavyPiece(Rect.fromLTWH(0, 993, 232, 232), Offset(-0.8797, -0.9344)),
    HeavyPiece(Rect.fromLTWH(234, 993, 232, 232), Offset(-0.8797, -0.9344)),
    HeavyPiece(Rect.fromLTWH(468, 993, 232, 232), Offset(-0.8797, -0.9344)),
    HeavyPiece(Rect.fromLTWH(702, 993, 232, 232), Offset(-0.8797, -0.9344)),
  ];
}
