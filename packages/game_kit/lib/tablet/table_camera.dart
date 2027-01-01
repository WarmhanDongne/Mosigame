import 'dart:math' as math;
import 'dart:ui';

/// 게임판을 바로 위에서 내려다보는 카메라입니다. 판 단위를 화면 좌표로 바꿉니다.
///
/// 프로토타입의 3D 카메라(높이 27.2, 시야각 27도)와 같아서, 거기서 찍은 그림 조각이
/// 같은 크기와 자리에 놓입니다.
class TableCamera {
  const TableCamera(this.size, {this.at = Offset.zero, this.zoom = 1});

  static const design = Size(1194, 834);
  static const _height = 27.2;
  static const _focal = 417 / .24008;

  final Size size;

  /// 내려다보는 자리입니다.
  final Offset at;

  /// 카메라 높이의 배율입니다. 1보다 작으면 가까워집니다.
  final double zoom;

  /// 기준 화면([design])이 다 보이게 맞춘 배율입니다.
  double get fit =>
      math.min(size.width / design.width, size.height / design.height);

  /// 높이 [y]에 있는 판 단위 1의 화면 길이입니다.
  double scaleAt(double y) => fit * _focal / (_height * zoom - y);

  Offset project(double x, double z, [double y = 0]) =>
      size.center(Offset.zero) + Offset(x - at.dx, z - at.dy) * scaleAt(y);
}
