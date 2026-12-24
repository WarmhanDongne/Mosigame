import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// 휴대폰에서 '내 자리 보기'를 누른 사람을 잠깐 알려 줍니다.
///
/// 처음 받은 값은 화면을 열기 전의 기록이므로 움직이지 않습니다.
class TabletSeatSignals extends StatefulWidget {
  const TabletSeatSignals({
    super.key,
    required this.signals,
    required this.builder,
  });

  /// uid마다 마지막으로 누른 서버 시각입니다.
  final Stream<Map<String, int>> signals;
  final Widget Function(
    BuildContext context,
    ValueListenable<Set<String>> waving,
  )
  builder;

  /// 캐릭터가 손을 들고 있는 시간입니다.
  static const Duration wave = Duration(milliseconds: 1800);

  @override
  State<TabletSeatSignals> createState() => _TabletSeatSignalsState();
}

class _TabletSeatSignalsState extends State<TabletSeatSignals> {
  final ValueNotifier<Set<String>> _waving = ValueNotifier<Set<String>>(
    const <String>{},
  );
  final Map<String, Timer> _timers = <String, Timer>{};
  StreamSubscription<Map<String, int>>? _subscription;
  Map<String, int>? _seen;

  @override
  void initState() {
    super.initState();
    _subscription = widget.signals.listen(_onSignals, onError: (_) {});
  }

  void _onSignals(Map<String, int> signals) {
    final seen = _seen;
    _seen = signals;
    if (seen == null) return;
    for (final MapEntry(key: uid, value: at) in signals.entries) {
      if (seen[uid] == at) continue;
      _timers.remove(uid)?.cancel();
      _waving.value = {..._waving.value, uid};
      _timers[uid] = Timer(TabletSeatSignals.wave, () {
        _timers.remove(uid);
        _waving.value = {..._waving.value}..remove(uid);
      });
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _waving.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _waving);
}
