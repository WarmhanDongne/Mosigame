// [settled_picture.dart] 는 게임판에서 가만히 있는 부분을 한 번만 그려 두는 파일이다.
//
// - [Package] : 공용(파이널콜·러시안 룰렛)
// - [Class] : 멈춘 부분의 그림 보관([SettledPicture])
//
// 캐릭터가 숨 쉬는 동안 무대는 매 프레임 다시 그려집니다. 바닥·원판·놓인 카드처럼
// 그대로인 부분까지 매번 다시 그리면 태블릿이 뜨거워지므로 그림 한 장으로 남깁니다.
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// 무대의 한 부분을 화면 해상도 그대로 한 장 그려 두고 다시 씁니다.
///
/// 쓰는 쪽은 모양을 정하는 값을 모두 `look`으로 넘깁니다. 값이 바뀌는 동안에는 직접
/// 그리고, 두 번 이어 같을 때만 그림으로 남깁니다. 움직이는 연출 중에 매 프레임 새
/// 그림을 만들지 않기 위해서입니다.
///
/// 화면 전체를 남기면 화면 한 장만큼(태블릿 약 16MB) 메모리를 쓰므로 무대마다 바탕은
/// 하나만 둡니다.
class SettledPicture {
  ui.Image? _image;
  List<Object?>? _imageLook;
  List<Object?>? _lastLook;
  Offset _origin = Offset.zero;
  int _paintedCount = 0;

  /// 그림을 새로 만든 횟수입니다.
  @visibleForTesting
  int get paintedCount => _paintedCount;

  @visibleForTesting
  bool get hasImage => _image != null;

  /// [bounds] 안에 [draw]를 그립니다. [bounds] 밖으로 나간 부분은 그림으로 남길 때
  /// 잘립니다. [pixelRatio]는 좌표 1이 차지하는 실제 화소 수입니다.
  void paint(
    Canvas canvas, {
    required Rect bounds,
    required double pixelRatio,
    required List<Object?> look,
    required void Function(Canvas canvas) draw,
  }) {
    final next = <Object?>[bounds, pixelRatio, ...look];
    if (_image == null || !listEquals(next, _imageLook)) {
      final settled = listEquals(next, _lastLook);
      _lastLook = next;
      if (!settled ||
          bounds.isEmpty ||
          !bounds.isFinite ||
          !pixelRatio.isFinite ||
          pixelRatio <= 0) {
        draw(canvas);
        return;
      }
      _record(bounds, pixelRatio, draw);
      _imageLook = next;
    }
    final image = _image!;
    try {
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        _origin & Size(image.width / pixelRatio, image.height / pixelRatio),
        Paint()..filterQuality = FilterQuality.low,
      );
    } on ui.PictureRasterizationException {
      // 화면이 꺼진 사이처럼 그림을 만들지 못했으면 직접 그리고 다음에 다시 만듭니다.
      clear();
      draw(canvas);
    }
  }

  void _record(
    Rect bounds,
    double pixelRatio,
    void Function(Canvas canvas) draw,
  ) {
    // 화소 경계에 맞춰야 다시 그릴 때 흐려지지 않습니다.
    final left = (bounds.left * pixelRatio).floor();
    final top = (bounds.top * pixelRatio).floor();
    _origin = Offset(left / pixelRatio, top / pixelRatio);
    final recorder = ui.PictureRecorder();
    draw(
      Canvas(recorder)
        ..translate(-left.toDouble(), -top.toDouble())
        ..scale(pixelRatio),
    );
    final picture = recorder.endRecording();
    _image?.dispose();
    _image = picture.toImageSync(
      (bounds.right * pixelRatio).ceil() - left,
      (bounds.bottom * pixelRatio).ceil() - top,
    );
    picture.dispose();
    _paintedCount += 1;
  }

  /// 남겨 둔 그림을 놓습니다. 다음에 그릴 때 다시 만듭니다.
  void clear() {
    _image?.dispose();
    _image = null;
    _imageLook = null;
    _lastLook = null;
  }

  void dispose() => clear();
}
