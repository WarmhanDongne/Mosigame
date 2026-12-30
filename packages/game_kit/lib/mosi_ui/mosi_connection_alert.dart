// [mosi_connection_alert.dart] 는 로비와 게임에서 인터넷 연결 상태를 알리는 작은 창을 그리는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 끊김 → 다시 연결 중 → 복구 세 단계를 작은 알림 창으로 보여 줌
//
// 이어지는 알림은 게임을 가리지 않게 잠시 뒤 화면 위에 그림만 남깁니다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:game_kit/localization/game_locale.dart';
import 'package:game_kit/mosi_ui/mosi_alert.dart';
import 'package:game_kit/mosi_ui/mosi_alert_style.dart';
import 'package:game_kit/recovery/widgets/connection_notice_host.dart';

export 'package:game_kit/mosi_ui/mosi_alert.dart'
    show MosiAlertAction, MosiAlertKind;
export 'package:game_kit/recovery/widgets/connection_notice_host.dart'
    show ConnectionNoticePhase;

/// 알림이 지금 무엇을 보여 주는지입니다.
typedef MosiConnectionPhase = ConnectionNoticePhase;

/// 단계별 문구입니다. 앱이 언어에 맞춰 넘깁니다.
@immutable
class MosiConnectionLabels {
  const MosiConnectionLabels({
    required this.lost,
    required this.reconnecting,
    required this.restored,
  });

  /// 단계가 바뀌어도 같은 글을 보여 줍니다.
  const MosiConnectionLabels.same(String text)
    : lost = text,
      reconnecting = text,
      restored = text;

  final String lost;
  final String reconnecting;
  final String restored;
}

/// 다시 시도 버튼에 쓰는 말입니다.
abstract final class MosiConnectionCopy {
  static String get retry => GameLocale.select(
    ko: '다시 시도',
    en: 'Try again',
    zhHans: '重试',
    zhHant: '重試',
  );

  static String get reconnect => GameLocale.select(
    ko: '다시 연결',
    en: 'Reconnect',
    zhHans: '重新连接',
    zhHant: '重新連線',
  );
}

/// 화면 가운데에 연결 상태를 알립니다.
///
/// 1. 연결이 끊기고 [graceDelay] 동안 돌아오지 않으면 '끊김'이 뜹니다. 잠깐
///    흔들렸다 바로 돌아오면 띄우지 않습니다.
/// 2. [lostHold] 뒤에도 끊겨 있으면 '다시 연결하는 중' 그림만 위에 남습니다.
/// 3. 연결이 돌아오면 '다시 연결됐어요'를 [restoredHold] 동안 보여 줍니다.
class MosiConnectionAlertHost extends StatelessWidget {
  const MosiConnectionAlertHost({
    super.key,
    required this.child,
    required this.connectionChanges,
    required this.labels,
    this.graceDelay = const Duration(milliseconds: 1500),
    this.lostHold = const Duration(seconds: 3),
    this.restoredHold = MosiAlertStyle.hold,
  });

  final Widget child;

  /// 서버 연결 여부입니다(`.info/connected`). null이면 알리지 않습니다.
  final Stream<bool>? connectionChanges;
  final MosiConnectionLabels labels;
  final Duration graceDelay;
  final Duration lostHold;
  final Duration restoredHold;

  @override
  Widget build(BuildContext context) => ConnectionNoticeHost(
    connectionChanges: connectionChanges,
    graceDelay: graceDelay,
    lostHold: lostHold,
    restoredHold: restoredHold,
    builder: (context, phase, _) =>
        MosiConnectionAlert(phase: phase, labels: labels),
    child: child,
  );
}

/// 상태가 풀릴 때까지 이어지는 알림 한 개입니다. 부모를 가득 채워 놓습니다.
class MosiConnectionAlert extends StatefulWidget {
  const MosiConnectionAlert({
    super.key,
    required this.phase,
    required this.labels,
    this.kind,
    this.actions = const [],
    this.foldAfter = MosiAlertStyle.foldAfter,
  });

  final MosiConnectionPhase phase;
  final MosiConnectionLabels labels;

  /// 비우면 단계에 맞는 그림을 씁니다.
  final MosiAlertKind? kind;
  final List<MosiAlertAction> actions;

  /// 이 시간 뒤에 그림만 남깁니다. null이면 접지 않고, 0이면 처음부터 그림만
  /// 보입니다. 입력을 막는 화면처럼 비켜 줄 까닭이 없을 때 null로 둡니다.
  final Duration? foldAfter;

  @override
  State<MosiConnectionAlert> createState() => _MosiConnectionAlertState();
}

class _MosiConnectionAlertState extends State<MosiConnectionAlert> {
  late final MosiAlertSlot _slot = MosiAlertSlot(
    rank: () => (_current ? 2 : 0) + (widget.actions.isEmpty ? 0 : 1),
    onChanged: () {
      if (mounted) setState(() {});
    },
  );
  Timer? _timer;
  bool _current = true;
  bool _folded = false;

  bool get _folds =>
      widget.foldAfter != null && widget.phase != MosiConnectionPhase.restored;

  @override
  void initState() {
    super.initState();
    if (widget.phase != MosiConnectionPhase.hidden) _slot.open();
    _folded = _folds && widget.foldAfter == Duration.zero;
    _arm();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 다른 화면에 덮인 곳의 알림이 지금 보는 화면의 알림을 막지 않게 합니다.
    _current = ModalRoute.of(context)?.isCurrent ?? true;
  }

  @override
  void didUpdateWidget(MosiConnectionAlert oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase == MosiConnectionPhase.hidden) {
      _slot.close();
      _timer?.cancel();
      _folded = false;
      return;
    }
    _slot.open();
    final asks =
        widget.actions.isNotEmpty && oldWidget.actions.isEmpty ||
        oldWidget.phase == MosiConnectionPhase.hidden;
    // 끊김에서 다시 연결 중으로 넘어갈 때는 처음 뜬 때부터 셉니다.
    if (asks || oldWidget.foldAfter != widget.foldAfter) {
      _folded = _folds && widget.foldAfter == Duration.zero;
      _arm();
    }
  }

  void _arm() {
    _timer?.cancel();
    final after = widget.foldAfter;
    if (!_folds || _folded || after == null) return;
    _timer = Timer(after, () {
      if (mounted) setState(() => _folded = true);
    });
  }

  void _open() {
    setState(() => _folded = false);
    _timer?.cancel();
    _timer = Timer(MosiAlertStyle.foldAfter, () {
      if (mounted) setState(() => _folded = true);
    });
  }

  void _fold() {
    _timer?.cancel();
    setState(() => _folded = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slot.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = widget.phase;
    if (phase == MosiConnectionPhase.hidden || !_slot.isFront) {
      return const SizedBox.shrink();
    }
    final (message, usual) = switch (phase) {
      MosiConnectionPhase.reconnecting => (
        widget.labels.reconnecting,
        MosiAlertKind.working,
      ),
      MosiConnectionPhase.restored => (
        widget.labels.restored,
        MosiAlertKind.done,
      ),
      _ => (widget.labels.lost, MosiAlertKind.offline),
    };
    final kind = widget.kind ?? usual;
    final folded = _folded && _folds;
    final child = folded
        ? MosiAlertMini(message: message, kind: kind, onTap: _open)
        : MosiAlertPlace(
            child: MosiAlertCard(
              message: message,
              kind: kind,
              actions: widget.actions,
              onTap: _folds ? _fold : widget.actions.firstOrNull?.onPressed,
            ),
          );
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox.expand(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(folded),
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: MosiAlertStyle.enter,
        curve: Curves.easeOutBack,
        builder: (_, value, child) => Opacity(
          opacity: value.clamp(0, 1),
          child: Transform.scale(scale: .8 + .2 * value, child: child),
        ),
        child: child,
      ),
    );
  }
}
