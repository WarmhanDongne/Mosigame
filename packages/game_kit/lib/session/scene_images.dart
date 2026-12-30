import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// 무대 그림 몇 장을 읽어 두고, 다 읽히면 알립니다.
///
/// 한 장이라도 읽지 못하면 [failed]가 되고, [retry]로 다시 읽습니다.
class SceneImages extends ChangeNotifier {
  SceneImages(this.assets) {
    _load();
  }

  final List<String> assets;
  final _images = <String, ui.Image>{};
  bool _failed = false;
  bool _disposed = false;

  bool get ready => _images.length == assets.length;
  bool get failed => _failed && !ready;
  ui.Image operator [](int index) => _images[assets[index]]!;

  void retry() {
    _failed = false;
    _load();
  }

  void _load() {
    for (final asset in assets) {
      if (_images.containsKey(asset)) continue;
      final stream = AssetImage(asset).resolve(ImageConfiguration.empty);
      late final ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          stream.removeListener(listener);
          if (_disposed) return info.dispose();
          _images[asset] = info.image.clone();
          info.dispose();
          if (ready) notifyListeners();
        },
        onError: (error, _) {
          stream.removeListener(listener);
          debugPrint('무대 그림을 읽지 못했습니다: $asset ($error)');
          if (_disposed) return;
          _failed = true;
          notifyListeners();
        },
      );
      stream.addListener(listener);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }
}
