import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:game_kit/core/time/server_clock.dart';

/// 서버 시각을 기준으로 화면을 나누는 휴대폰이, 정해진 시각마다 다시 그리게 합니다.
///
/// [builder]에 지금 서버 시각을 넘기고, [moments] 중 아직 오지 않은 가장 가까운 시각에
/// 한 번 더 부릅니다.
class ServerMomentBuilder extends StatefulWidget {
  const ServerMomentBuilder({
    super.key,
    required this.moments,
    required this.builder,
  });

  /// 화면이 바뀌는 서버 시각(ms)들입니다. 0과 지난 시각은 무시합니다.
  final List<int> moments;
  final Widget Function(BuildContext context, int now) builder;

  @override
  State<ServerMomentBuilder> createState() => _ServerMomentBuilderState();
}

class _ServerMomentBuilderState extends State<ServerMomentBuilder> {
  Timer? _timer;

  void _arm(int now) {
    _timer?.cancel();
    int? next;
    for (final moment in widget.moments) {
      if (moment > now && (next == null || moment < next)) next = moment;
    }
    if (next == null) return;
    _timer = Timer(Duration(milliseconds: next - now + 20), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ServerClock.nowMillis();
    _arm(now);
    return widget.builder(context, now);
  }
}
