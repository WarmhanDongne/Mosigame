import 'dart:collection';

import 'package:flutter/foundation.dart';

/// 서버가 한꺼번에 알려 준 변화를 장면으로 나눠 차례차례 보여 주는 순서표입니다.
///
/// 장면은 [then]이나 [until]로 세우고, 화면의 시계가 매 프레임 [tick]을 부릅니다.
class SceneQueue {
  final _scenes = Queue<_Scene>();
  double _hold = 0;
  bool _waiting = false;

  bool get isEmpty => _scenes.isEmpty && _hold <= 0 && !_waiting;

  /// [run]을 부르고 [hold]초 뒤에 다음 장면으로 넘어갑니다.
  void then(double hold, VoidCallback run) =>
      _scenes.add(_Scene(hold, (_) => run(), waits: false));

  /// [run]이 완료 신호를 부른 뒤에야 넘어갑니다. 신호가 일찍 와도 [hold]초는 지킵니다.
  void until(double hold, void Function(VoidCallback done) run) =>
      _scenes.add(_Scene(hold, run, waits: true));

  void clear() {
    _scenes.clear();
    _hold = 0;
    _waiting = false;
  }

  void tick(double dt) {
    _hold -= dt;
    while (_hold <= 0 && !_waiting && _scenes.isNotEmpty) {
      final scene = _scenes.removeFirst();
      _waiting = scene.waits;
      var called = false;
      scene.run(() {
        if (called) return;
        called = true;
        _waiting = false;
      });
      _hold = scene.hold;
    }
  }
}

class _Scene {
  const _Scene(this.hold, this.run, {required this.waits});
  final double hold;
  final void Function(VoidCallback done) run;
  final bool waits;
}
