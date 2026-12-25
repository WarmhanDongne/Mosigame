import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 구체 갤러리의 기하 계산입니다. 시안(HTML 3D 변환)과 같은 수식을 씁니다.
///
/// 위젯이 아니라 순수 계산이라 테스트에서 값만으로 검증할 수 있습니다.
abstract final class LobbySphereGeometry {
  /// 구의 반지름(시안 px)입니다. 표지는 이 거리만큼 바깥으로 밀려 납니다.
  static const double radius = 990;

  /// 표지 한 장과 설명 카드의 크기(시안 px)입니다.
  static const double tile = 280;
  static const double card = 400;

  /// 기존 정사각형 비율을 유지하면서 네 언어를 모두 담는 언어판 크기입니다.
  static const double languageCardSize = 456;

  /// 원근 거리입니다. 카메라는 캔버스 중앙에 있습니다.
  static const double perspective = 1600;

  /// 적도 빈 판 사이의 각도입니다. QR 화면은 이 간격에 맞춰 한 판을 정중앙에 둡니다.
  static const double gridStepDegrees = 18;

  static double alignToGrid(double rotationY) =>
      (rotationY / gridStepDegrees).roundToDouble() * gridStepDegrees;

  /// 바라보는 거리입니다. zoom이 커질수록 구에 가까이 갑니다.
  static double depth(double zoom) => -radius + 480 * zoom;

  /// 게임 표지가 놓이는 자리입니다. 시안의 여섯 자리가 앞에 오고, 게임이 더
  /// 많으면 같은 규칙으로 윗줄·옆줄을 이어서 씁니다.
  static const List<List<double>> slotOrder = <List<double>>[
    <double>[0, 0],
    <double>[0, -18],
    <double>[0, 18],
    <double>[-18, -18],
    <double>[-18, 0],
    <double>[-18, 18],
    <double>[18, -18],
    <double>[18, 0],
    <double>[18, 18],
    <double>[0, -36],
    <double>[0, 36],
    <double>[-18, -36],
    <double>[-18, 36],
    <double>[18, -36],
    <double>[18, 36],
  ];

  /// 표지 [count]장을 놓을 자리표(위도:경도 → 표지 번호)입니다.
  static Map<String, int> gameSlots(int count) => <String, int>{
    for (var i = 0; i < count && i < slotOrder.length; i++)
      '${slotOrder[i][0].round()}:${slotOrder[i][1].round()}': i,
  };

  /// 표지 번호를 바라보기 위한 회전량(위도, 경도)입니다.
  static List<double> slotAngle(int index) =>
      slotOrder[index.clamp(0, slotOrder.length - 1)];

  /// 상점 표지가 놓이는 자리입니다. 상점은 구를 눕혀서 봅니다.
  static const Map<String, int> storeSlots = <String, int>{
    '9:-9': 0,
    '9:9': 1,
    '-9:-9': 2,
    '-9:9': 3,
  };

  /// 상점에서 표지 번호를 바라보기 위한 회전량입니다.
  static const List<List<double>> storeAngles = <List<double>>[
    <double>[9, -9],
    <double>[9, 9],
    <double>[-9, -9],
    <double>[-9, 9],
  ];

  static const double _deg = math.pi / 180;

  /// 위도에 따라 한 줄에 몇 장이 들어가는지입니다. 적도가 가장 촘촘합니다.
  static List<List<double>> _band(double angle) {
    if (angle <= 36) {
      return <List<double>>[
        <double>[20, 1],
      ];
    }
    if (angle < 54) {
      return <List<double>>[
        <double>[20, (54 - angle) / 18],
        <double>[10, (angle - 36) / 18],
      ];
    }
    if (angle < 72) {
      return <List<double>>[
        <double>[10, (72 - angle) / 18],
        <double>[5, (angle - 54) / 18],
      ];
    }
    return <List<double>>[
      <double>[5, 1],
    ];
  }

  /// 구에 놓인 판을 모두 계산해 **먼 것부터** 정렬해 돌려줍니다.
  static List<LobbySphereTile> tiles({
    required LobbySphereMotion motion,
    required int slotCount,
    required int selected,
  }) {
    final rings = <List<double>>[];
    final latitudeOffset = motion.store ? 0.0 : motion.latitude;
    if (motion.blank || !motion.store) {
      for (final lat in const <double>[
        0,
        18,
        -18,
        36,
        -36,
        54,
        -54,
        72,
        -72,
        90,
        -90,
      ]) {
        for (final band in _band((lat + latitudeOffset).abs())) {
          rings.add(<double>[lat, band[0], band[1], lat + latitudeOffset]);
        }
      }
    } else {
      for (final ring in const <List<double>>[
        <double>[9, 20],
        <double>[-9, 20],
        <double>[27, 20],
        <double>[-27, 20],
        <double>[45, 10],
        <double>[-45, 10],
        <double>[63, 5],
        <double>[-63, 5],
        <double>[81, 5],
        <double>[-81, 5],
      ]) {
        rings.add(<double>[ring[0], ring[1], 1, ring[0]]);
      }
    }

    final slots = gameSlots(slotCount);
    final result = <LobbySphereTile>[];
    for (final ring in rings) {
      final lat = ring[0];
      final count = ring[1].round();
      final weight = ring[2];
      final drawnLat = ring[3];
      for (var k = 0; k < count; k++) {
        var lon = k * 360 / count + (motion.store ? 9 : 0);
        if (lon > 180) lon -= 360;
        final nx = math.cos(drawnLat * _deg) * math.sin(lon * _deg);
        final ny = -math.sin(drawnLat * _deg);
        final nz = math.cos(drawnLat * _deg) * math.cos(lon * _deg);
        // 상점은 로비 회전을 상쇄한 뒤 storeY로 구를 돌립니다. 보이는 정도와
        // 터치 가능 여부도 실제 카드 변환과 같은 storeY를 사용합니다.
        final viewY = motion.store ? motion.storeY : motion.rotationY;
        final viewX = motion.store
            ? motion.rotationX + 90 + motion.storeX
            : motion.rotationX;
        final nz1 = -nx * math.sin(viewY * _deg) + nz * math.cos(viewY * _deg);
        final face = ny * math.sin(viewX * _deg) + nz1 * math.cos(viewX * _deg);
        final visible =
            (((face - 0.15) / 0.55).clamp(0.0, 1.0)) * motion.dip * weight;
        if (visible <= 0.004) continue;

        final key = '${lat.round()}:${lon.round()}';
        final index = motion.store ? storeSlots[key] : slots[key];
        final transform = tileTransform(
          motion: motion,
          longitude: lon,
          latitude: drawnLat,
          distance: radius,
        );
        final showCover =
            index != null &&
            index < slotCount &&
            !(motion.blank && !motion.store);
        final zoomed = motion.zoom > 0.05;
        final dim = showCover && index != selected
            ? (zoomed ? 1 - 0.45 * motion.fade : 1 - motion.fade)
            : 1.0;
        if (showCover && motion.fade > 0 && index != selected && !zoomed) {
          // 선택하지 않은 표지가 사라지는 동안 빈 판이 그 자리를 메웁니다.
          result.add(
            LobbySphereTile(
              id: (lat, count, k, true),
              index: null,
              selected: false,
              opacity: visible * motion.fade * (1 - 0.45 * motion.fade),
              transform: tileTransform(
                motion: motion,
                longitude: lon,
                latitude: drawnLat,
                distance: radius - 1,
              ),
              depth: _depth(motion, lon, drawnLat, radius - 1),
            ),
          );
        }
        result.add(
          LobbySphereTile(
            id: (lat, count, k, false),
            index: showCover ? index : null,
            selected: showCover && index == selected,
            opacity: showCover
                ? visible * dim
                : visible *
                      (motion.blank && !motion.store ? 0.55 : 1) *
                      (1 - 0.45 * motion.fade),
            transform: transform,
            depth: _depth(motion, lon, drawnLat, radius),
          ),
        );
      }
    }
    result.sort((a, b) => a.depth.compareTo(b.depth));
    return result;
  }

  /// 구 표면 한 장의 변환입니다. 원근까지 포함한 최종 행렬입니다.
  static Matrix4 tileTransform({
    required LobbySphereMotion motion,
    required double longitude,
    required double latitude,
    double distance = radius,
    double scale = 1,
  }) {
    final matrix = Matrix4.identity()..setEntry(3, 2, -1 / perspective);
    _applyView(matrix, motion);
    matrix
      ..rotateY(longitude * _deg)
      ..rotateX(latitude * _deg)
      ..translateByDouble(0, 0, distance, 1);
    if (scale != 1) matrix.scaleByDouble(scale, scale, 1, 1);
    return matrix;
  }

  static void _applyView(Matrix4 matrix, LobbySphereMotion motion) {
    matrix
      ..translateByDouble(0, 0, depth(motion.zoom), 1)
      ..rotateX(motion.rotationX * _deg)
      ..rotateY(motion.rotationY * _deg);
    if (motion.store) {
      matrix
        ..rotateY(-motion.rotationY * _deg)
        ..rotateX(90 * _deg)
        ..rotateX(motion.storeX * _deg)
        ..rotateY(motion.storeY * _deg);
    }
  }

  static double _depth(
    LobbySphereMotion motion,
    double longitude,
    double latitude,
    double distance,
  ) {
    final matrix = Matrix4.identity();
    _applyView(matrix, motion);
    matrix
      ..rotateY(longitude * _deg)
      ..rotateX(latitude * _deg)
      ..translateByDouble(0, 0, distance, 1);
    return matrix.getTranslation().z;
  }

  /// 구 위에 떠 있는 설명 카드·언어판의 보이는 정도입니다.
  static double cardVisibility({
    required double longitude,
    required double rotationY,
  }) {
    final front = math.cos((longitude + rotationY) * _deg);
    return ((front - 0.15) / 0.55).clamp(0.0, 1.0);
  }
}

/// 구가 지금 어떻게 놓여 있는지입니다.
@immutable
class LobbySphereMotion {
  const LobbySphereMotion({
    this.rotationX = 0,
    this.rotationY = 0,
    this.zoom = 0,
    this.latitude = 0,
    this.dip = 1,
    this.fade = 0,
    this.store = false,
    this.storeX = 0,
    this.storeY = 0,
    this.blank = true,
  });

  /// 위아래 회전(도)입니다.
  final double rotationX;

  /// 좌우 회전(도)입니다.
  final double rotationY;

  /// 구에 다가간 정도입니다.
  final double zoom;

  /// 고른 표지를 가운데로 올리는 위도 보정입니다.
  final double latitude;

  /// 화면을 넘길 때 잠깐 어두워지는 정도입니다.
  final double dip;

  /// 고른 표지만 남기고 나머지가 사라진 정도입니다.
  final double fade;

  /// 상점처럼 구를 눕혀서 보는 중인지입니다.
  final bool store;
  final double storeX;
  final double storeY;

  /// 표지를 감추고 빈 판만 보여 줄지입니다(입장·설명·언어 화면).
  final bool blank;
}

/// 구에 놓인 판 한 장입니다.
@immutable
class LobbySphereTile {
  const LobbySphereTile({
    required this.id,
    required this.index,
    required this.selected,
    required this.opacity,
    required this.transform,
    required this.depth,
  });

  /// 구에서 이 판이 놓인 자리입니다. 앞뒤 순서가 바뀌어도 같은 판을 알아봅니다.
  final Object id;

  /// 표지 번호입니다. null이면 빈 판입니다.
  final int? index;
  final bool selected;
  final double opacity;
  final Matrix4 transform;
  final double depth;
}
