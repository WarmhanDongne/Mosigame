import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:game_eleven/shared/models/tiles.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';

/// 선공 뽑기 → 본 게임 연결(DrawToGameV2) 한 번의 시간표입니다.
///
/// 실제 태블릿 판(`board_state.dart`)과 Preview가 같은 시계를 씁니다. 값은
/// [ElevenTabletBoardView]의 연결 인자로 그대로 넘깁니다.
///
/// - 0: 시작 장면(T03-F4-D 끝, 뽑힌 덱 자리는 점선)
/// - 1: 자리 카드 접기(1.44초), 1.92초에 뽑은 카드가 덱 자리로 돌아옴
/// - 2: 덱 카드 날기(2.64초, 돌아온 카드는 2.88초부터, 카드마다 40ms씩 늦게)
/// - 3: 납작해지며 사라짐(4.56초), 4.80초에 칸 열림
/// - -1: 끝(6.24초). 남은 타일·링은 0.24초 뒤 0.72초 동안 나타난다.
class ElevenDrawToGameClock extends ChangeNotifier {
  final List<Timer> _timers = [];

  int _step = -1;
  bool _returned = true;
  bool _boardOpen = true;
  bool _introFade = false;
  Set<int> _taken = const {};
  final Set<int> _flown = {};
  final Set<int> _flattened = {};

  int get step => _step;
  bool get active => _step >= 0;

  /// 뽑힌 두 카드가 덱 자리로 돌아오기 시작했는지.
  bool get returned => _returned;
  bool get boardOpen => _boardOpen;
  bool get introFade => _introFade;

  /// 출발한 덱 자리. 판 위젯에 그대로 넘깁니다.
  Set<int> get flownSlots => Set.unmodifiable(_flown);

  /// 납작해지기 시작한 덱 자리.
  Set<int> get flattenedSlots => Set.unmodifiable(_flattened);

  /// 덱 자리 [slot]이 날기 시작하는 시각입니다. 모든 카드는 자기 순서만큼 늦게
  /// `flyEnd + 40ms·slot`에 도착합니다.
  static Duration flyStartOf(int slot, {required bool taken}) =>
      (taken
          ? ElevenV2DrawToGameMotion.returnFlyAt
          : ElevenV2DrawToGameMotion.flyAt) +
      ElevenV2DrawToGameMotion.flyStagger * slot;

  static Duration arriveOf(int slot) =>
      ElevenV2DrawToGameMotion.flyEnd +
      ElevenV2DrawToGameMotion.flyStagger * slot;

  /// 연결 전체 길이(남은 타일·링이 다 나타날 때까지).
  static final Duration total =
      ElevenV2DrawToGameMotion.openEnd +
      ElevenV2DrawToGameMotion.extrasDelay +
      ElevenV2DrawToGameMotion.extrasFade;

  /// [takenSlots]: 두 사람이 뽑은 덱 자리. 시작 장면은 알리지 않습니다. 호출한 쪽이
  /// 같은 프레임에서 다시 그립니다(상태 변경 콜백 안에서 호출되기 때문).
  void start(Set<int> takenSlots) {
    _begin(takenSlots);
    for (final (time, change) in _events()) {
      _timers.add(
        Timer(time, () {
          change();
          notifyListeners();
        }),
      );
    }
  }

  /// 시계를 멈춘 채 [elapsed] 시점의 장면으로 둡니다(Preview·검수 정지 프레임).
  /// 이 값으로 그릴 때는 판 위젯의 `animate`를 끕니다.
  void seek(Set<int> takenSlots, Duration elapsed) {
    _begin(takenSlots);
    for (final (time, change) in _events()) {
      if (time <= elapsed) change();
    }
    notifyListeners();
  }

  void _begin(Set<int> takenSlots) {
    _cancelTimers();
    _taken = Set.unmodifiable(takenSlots);
    _step = 0;
    _returned = false;
    _boardOpen = false;
    _introFade = false;
    _flown.clear();
    _flattened.clear();
  }

  /// 시각 순서대로 정렬한 연결 사건들입니다.
  List<(Duration, VoidCallback)> _events() {
    final events = <(Duration, VoidCallback)>[];
    void at(Duration time, VoidCallback change) => events.add((time, change));
    _schedule(at);
    // 같은 시각이면 등록 순서를 지킵니다(List.sort는 안정 정렬이 아니므로 직접 처리).
    final indexed = [for (var i = 0; i < events.length; i++) (i, events[i])];
    indexed.sort((x, y) {
      final byTime = x.$2.$1.compareTo(y.$2.$1);
      return byTime != 0 ? byTime : x.$1.compareTo(y.$1);
    });
    return [for (final (_, event) in indexed) event];
  }

  void _schedule(void Function(Duration, VoidCallback) at) {
    at(ElevenV2DrawToGameMotion.foldAt, () => _step = 1);
    at(ElevenV2DrawToGameMotion.returnAt, () => _returned = true);
    at(ElevenV2DrawToGameMotion.flyAt, () => _step = 2);
    for (var slot = 0; slot < elevenDrawSlotCount; slot++) {
      at(
        flyStartOf(slot, taken: _taken.contains(slot)),
        () => _flown.add(slot),
      );
      at(arriveOf(slot), () => _flattened.add(slot));
    }
    at(ElevenV2DrawToGameMotion.flyEnd, () => _step = 3);
    at(ElevenV2DrawToGameMotion.openAt, () => _boardOpen = true);
    at(ElevenV2DrawToGameMotion.openEnd, () {
      _step = -1;
      _introFade = true;
    });
    at(total, () => _introFade = false);
  }

  /// 연결을 멈추고 본 게임 최종 상태로 둡니다. [notify]가 false면 알리지 않습니다
  /// (build 도중 호출할 때).
  void reset({bool notify = true}) {
    _cancelTimers();
    final changed = _step != -1 || !_boardOpen || _introFade || !_returned;
    _step = -1;
    _returned = true;
    _boardOpen = true;
    _introFade = false;
    _taken = const {};
    _flown.clear();
    _flattened.clear();
    if (notify && changed) notifyListeners();
  }

  void _cancelTimers() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }
}
