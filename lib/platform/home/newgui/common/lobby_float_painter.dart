import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:game_kit/characters/character_mood.dart';
import 'package:project00/platform/home/newgui/common/lobby_float_field.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/theme/lobby_float_tokens.dart';

/// 떠다니는 캐릭터의 그림을 필요한 것만 읽어 둡니다.
///
/// 방에 있는 캐릭터만 읽고, 더 이상 쓰지 않는 그림은 바로 놓아 메모리를 아낍니다.
/// 한 장이 펼치면 8MB쯤 되므로 앱의 그림 보관함에도 남기지 않습니다.
class LobbyFloatImages extends ChangeNotifier {
  final Map<String?, _FloatImage> _images = <String?, _FloatImage>{};

  static String _assetOf(LobbyPlayerView player) =>
      player.floatAsset ?? player.characterAsset;

  ui.Image? imageOf(LobbyPlayerView player) => _images[_assetOf(player)]?.image;

  /// 표정과 고깔모자가 든 그림입니다. 아직이면 평소 그림을 씁니다.
  ui.Image? moodsOf(LobbyPlayerView player) => _images[player.moodAsset]?.image;

  void sync(
    Iterable<LobbyPlayerView> players,
    ImageConfiguration configuration,
  ) {
    final wanted = <String>{
      for (final player in players) ...<String>[
        _assetOf(player),
        ?player.moodAsset,
      ],
    };
    _images.removeWhere((asset, image) {
      if (wanted.contains(asset)) return false;
      image.dispose();
      return true;
    });
    for (final asset in wanted) {
      _images.putIfAbsent(
        asset,
        () => _FloatImage(AssetImage(asset), configuration, notifyListeners),
      );
    }
  }

  @override
  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    super.dispose();
  }
}

class _FloatImage {
  _FloatImage(this._provider, this._configuration, VoidCallback onReady)
    : _stream = _provider.resolve(_configuration) {
    _listener = ImageStreamListener(
      (info, _) {
        _info?.dispose();
        _info = info;
        onReady();
      },
      // 그림을 못 읽어도 로비는 그대로 쓸 수 있습니다. 이름표만 떠다닙니다.
      onError: (_, _) {},
    );
    _stream.addListener(_listener);
  }

  final AssetImage _provider;
  final ImageConfiguration _configuration;
  final ImageStream _stream;
  late final ImageStreamListener _listener;
  ImageInfo? _info;

  ui.Image? get image => _info?.image;

  void dispose() {
    _stream.removeListener(_listener);
    _info?.dispose();
    _info = null;
    unawaited(_forget());
  }

  /// 보관함에서도 뺍니다. 자리 배치처럼 같은 그림을 쓰는 화면이 남아 있으면 그
  /// 화면이 놓을 때까지는 다시 읽지 않고 함께 씁니다(`includeLive: false`).
  Future<void> _forget() async {
    final key = await _provider.obtainKey(_configuration);
    PaintingBinding.instance.imageCache.evict(key, includeLive: false);
  }
}

/// 떠다니는 캐릭터를 그립니다.
///
/// [heldOnly]가 참이면 손에 잡힌 한 명만, 거짓이면 나머지를 그립니다. 잡힌
/// 캐릭터를 버튼보다 위에 그리기 위해 두 층으로 나눕니다.
class LobbyFloatPainter extends CustomPainter {
  LobbyFloatPainter({
    required this.field,
    required this.images,
    required this.scale,
    this.heldOnly = false,
  }) : super(repaint: Listenable.merge(<Listenable>[field, images]));

  final LobbyFloatField field;
  final LobbyFloatImages images;

  /// 시안 px를 화면 px로 바꾸는 비율입니다.
  final double scale;
  final bool heldOnly;

  @override
  void paint(Canvas canvas, Size size) {
    for (final floater in field.floaters) {
      if (floater.held != heldOnly) continue;
      final image = images.imageOf(floater.player);
      if (image == null) continue;
      final pose = field.poseOf(floater);
      final paint = Paint()..filterQuality = FilterQuality.medium;
      if (pose.gray > .001) paint.colorFilter = _desaturate(pose.gray);
      canvas
        ..save()
        ..translate(pose.center.dx * scale, pose.center.dy * scale)
        ..rotate(pose.rotation)
        ..scale(pose.scaleX * scale, pose.scaleY * scale);
      final moods = images.moodsOf(floater.player);
      final mood = pose.mood;
      if (pose.shake != Offset.zero) {
        canvas.translate(
          pose.shake.dx * LobbyFloatSpec.cell,
          pose.shake.dy * LobbyFloatSpec.cell,
        );
      }
      if (floater.player.floatAsset == null) {
        _paintFace(canvas, image, paint);
      } else if (mood != null && moods != null) {
        _paintMood(canvas, moods, paint, mood.index);
      } else {
        _paintCell(canvas, image, paint, pose);
      }
      if (floater.player.birthday && moods != null) {
        _paintMood(
          canvas,
          moods,
          paint,
          CharacterMoodSheet.hatCell,
          lift: CharacterMoodSheet.hatLift,
        );
      }
      canvas.restore();
    }
  }

  void _paintCell(
    Canvas canvas,
    ui.Image image,
    Paint paint,
    LobbyFloatPose pose,
  ) {
    final width = image.width / LobbyFloatSpec.sheetColumns;
    final height = image.height / LobbyFloatSpec.sheetRows;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(pose.column * width, pose.row * height, width, height),
      Rect.fromCenter(
        center: Offset.zero,
        width: LobbyFloatSpec.cell,
        height: LobbyFloatSpec.cell,
      ),
      paint,
    );
  }

  void _paintMood(
    Canvas canvas,
    ui.Image image,
    Paint paint,
    int cell, {
    double lift = 0,
  }) {
    final width = image.width / CharacterMoodSheet.columns;
    final height = image.height / CharacterMoodSheet.rows;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(
        cell % CharacterMoodSheet.columns * width,
        cell ~/ CharacterMoodSheet.columns * height,
        width,
        height,
      ),
      Rect.fromCenter(
        center: Offset(0, -lift * LobbyFloatSpec.cell),
        width: LobbyFloatSpec.cell,
        height: LobbyFloatSpec.cell,
      ),
      paint,
    );
  }

  /// 움직임 그림이 없는 예전 캐릭터는 동그란 얼굴 한 장으로 띄웁니다.
  void _paintFace(Canvas canvas, ui.Image image, Paint paint) {
    final target = Rect.fromCenter(
      center: Offset.zero,
      width: LobbyFloatSpec.fallbackDiameter,
      height: LobbyFloatSpec.fallbackDiameter,
    );
    canvas
      ..clipPath(Path()..addOval(target))
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        target,
        paint,
      );
  }

  /// [amount]만큼 색을 빼고 살짝 밝힙니다.
  static ColorFilter _desaturate(double amount) {
    const weights = <double>[.299, .587, .114];
    final gain = LobbyFloatSpec.grayGain * amount;
    final lift = LobbyFloatSpec.grayLift * 255 * amount;
    return ColorFilter.matrix(<double>[
      for (var row = 0; row < 3; row++) ...<double>[
        for (var column = 0; column < 3; column++)
          weights[column] * gain + (row == column ? 1 - amount : 0),
        0,
        lift,
      ],
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  bool shouldRepaint(LobbyFloatPainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate.heldOnly != heldOnly ||
      !identical(oldDelegate.field, field) ||
      !identical(oldDelegate.images, images);
}
