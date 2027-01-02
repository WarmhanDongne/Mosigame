// [mosi_alert.dart] 는 버튼을 누른 결과와 소식을 알리는 작은 알림 창을 그리는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 화면 가운데에 잠깐 떴다 사라지는 흰 창. 로비와 모든 게임이 함께 씁니다
//
// SnackBar 대신 [MosiAlert.show]를 씁니다. 인터넷 상태처럼 이어지는 알림은
// `mosi_connection_alert.dart`가 같은 창을 씁니다.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_focusable.dart';
import 'package:game_kit/mosi_ui/game_menu_style.dart';
import 'package:game_kit/mosi_ui/mosi_alert_style.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

export 'package:game_kit/mosi_ui/mosi_alert_style.dart' show MosiAlertKind;

/// 알림 창에 붙는 버튼입니다.
@immutable
class MosiAlertAction {
  const MosiAlertAction({
    required this.label,
    required this.onPressed,
    this.key,
  });

  final String label;
  final VoidCallback onPressed;
  final Key? key;
}

/// 작은 알림을 띄웁니다. 한 번에 하나만 보이고, 새 알림이 오면 바로 바뀝니다.
///
/// 화면을 닫으면서 알릴 때는 닫기 전에 [maybeOf]로 잡아 두고 [showMessage]를 부릅니다.
class MosiAlert {
  const MosiAlert._(this._overlay);

  final OverlayState _overlay;

  static OverlayEntry? _current;

  /// 가장 바깥 화면에 띄우므로 열려 있는 창 위에도 보입니다.
  static MosiAlert? maybeOf(BuildContext context) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    return overlay == null ? null : MosiAlert._(overlay);
  }

  static void show(
    BuildContext context,
    String message, {
    required MosiAlertKind kind,
    MosiAlertAction? action,
  }) => maybeOf(context)?.showMessage(message, kind: kind, action: action);

  void showMessage(
    String message, {
    required MosiAlertKind kind,
    MosiAlertAction? action,
  }) {
    if (message.isEmpty || !_overlay.mounted) return;
    _remove(_current);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TimedAlert(
        message: message,
        kind: kind,
        action: action,
        onGone: () => _remove(entry),
      ),
    );
    _current = entry;
    _overlay.insert(entry);
  }

  static void _remove(OverlayEntry? entry) {
    if (entry == null) return;
    // 같은 알림을 두 번 걷지 않도록, 지금 떠 있는 것만 걷습니다.
    if (!identical(_current, entry)) return;
    _current = null;
    if (entry.mounted) entry.remove();
  }
}

class _TimedAlert extends StatefulWidget {
  const _TimedAlert({
    required this.message,
    required this.kind,
    required this.action,
    required this.onGone,
  });

  final String message;
  final MosiAlertKind kind;
  final MosiAlertAction? action;
  final VoidCallback onGone;

  @override
  State<_TimedAlert> createState() => _TimedAlertState();
}

class _TimedAlertState extends State<_TimedAlert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: MosiAlertStyle.enter,
    reverseDuration: MosiAlertStyle.exit,
  );
  late final MosiAlertSlot _slot = MosiAlertSlot(rank: () => 9);
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _slot.open();
    _timer = Timer(_hold, _leave);
  }

  Duration get _hold {
    if (widget.action != null) return MosiAlertStyle.actionHold;
    return widget.kind == MosiAlertKind.failed ||
            widget.message.length > MosiAlertStyle.longText
        ? MosiAlertStyle.longHold
        : MosiAlertStyle.hold;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_motion.value > 0 || _leaving) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
    } else {
      unawaited(_motion.forward());
    }
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _timer?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) return widget.onGone();
    unawaited(_motion.reverse().then((_) => widget.onGone()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slot.close();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    return MosiAlertPlace(
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _motion, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: .8, end: 1).animate(
            CurvedAnimation(
              parent: _motion,
              curve: Curves.easeOutBack,
              reverseCurve: Curves.easeIn,
            ),
          ),
          child: MosiAlertCard(
            message: widget.message,
            kind: widget.kind,
            onTap: _leave,
            actions: [
              if (action != null)
                MosiAlertAction(
                  key: action.key,
                  label: action.label,
                  onPressed: () {
                    _leave();
                    action.onPressed();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 알림 창을 화면 가운데에 놓습니다. 창 밖은 그대로 누를 수 있습니다.
class MosiAlertPlace extends StatelessWidget {
  const MosiAlertPlace({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding:
          media.padding +
          EdgeInsets.only(bottom: media.viewInsets.bottom) +
          const EdgeInsets.all(MosiAlertStyle.margin),
      child: Center(
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

/// 가운데에 뜨는 작은 흰 창입니다. 위에서부터 그림, 글, 버튼입니다.
class MosiAlertCard extends StatelessWidget {
  const MosiAlertCard({
    super.key,
    required this.message,
    required this.kind,
    this.actions = const [],
    this.onTap,
  });

  final String message;
  final MosiAlertKind kind;

  /// 첫 버튼은 보라색, 다음 버튼은 옅은 색입니다.
  final List<MosiAlertAction> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tablet = MosiAlertStyle.isTablet(context);
    final size = tablet ? MosiAlertStyle.tabletText : MosiAlertStyle.phoneText;
    return Semantics(
      liveRegion: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: tablet
              ? MosiAlertStyle.tabletWidth
              : MosiAlertStyle.phoneWidth,
          padding: MosiAlertStyle.padding,
          decoration: BoxDecoration(
            color: MosiAlertStyle.surface,
            borderRadius: BorderRadius.circular(MosiAlertStyle.radius),
            boxShadow: MosiAlertStyle.shadow,
          ),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: MosiAlertBadge(kind: kind)),
                const SizedBox(height: MosiAlertStyle.gap),
                MosiText(
                  message,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GameMenuStyle.text(size, weight: FontWeight.w700),
                ),
                for (final (index, action) in actions.indexed) ...[
                  SizedBox(
                    height: index == 0
                        ? MosiAlertStyle.gap
                        : MosiAlertStyle.buttonGap,
                  ),
                  _AlertButton(
                    key: action.key,
                    action: action,
                    strong: index == 0,
                    fontSize: size - 1,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertButton extends StatelessWidget {
  const _AlertButton({
    super.key,
    required this.action,
    required this.strong,
    required this.fontSize,
  });

  final MosiAlertAction action;
  final bool strong;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Material(
    color: strong ? GameMenuStyle.primary : GameMenuStyle.primarySoft,
    borderRadius: BorderRadius.circular(MosiAlertStyle.buttonRadius),
    clipBehavior: Clip.antiAlias,
    child: MosiFocusable(
      onPressed: action.onPressed,
      child: InkWell(
        canRequestFocus: false,
        onTap: action.onPressed,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: MosiAlertStyle.buttonHeight,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MosiText(
            action.label,
            maxLines: 1,
            style: GameMenuStyle.text(
              fontSize,
              weight: FontWeight.w700,
              color: strong ? GameMenuStyle.surface : GameMenuStyle.primaryDeep,
            ),
          ),
        ),
      ),
    ),
  );
}

/// 화면 위에 그림만 남은 알림입니다. 누르면 다시 펴집니다.
class MosiAlertMini extends StatelessWidget {
  const MosiAlertMini({
    super.key,
    required this.message,
    required this.kind,
    required this.onTap,
  });

  final String message;
  final MosiAlertKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tablet = MosiAlertStyle.isTablet(context);
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(
          top:
              MediaQuery.paddingOf(context).top +
              (tablet
                  ? MosiAlertStyle.tabletMiniTop
                  : MosiAlertStyle.phoneMiniTop),
        ),
        child: Semantics(
          button: true,
          liveRegion: true,
          label: message,
          child: MosiFocusable(
            onPressed: onTap,
            child: GestureDetector(
              key: const ValueKey('mosi-alert-mini'),
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                width: MosiAlertStyle.miniSize,
                height: MosiAlertStyle.miniSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MosiAlertStyle.surface,
                  shape: BoxShape.circle,
                  boxShadow: MosiAlertStyle.miniShadow,
                ),
                child: MosiAlertBadge(
                  kind: kind,
                  size: MosiAlertStyle.miniIconSize,
                  glyphSize: MosiAlertStyle.miniGlyphSize,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 색 동그라미 안의 흰 선 그림입니다.
class MosiAlertBadge extends StatelessWidget {
  const MosiAlertBadge({
    super.key,
    required this.kind,
    this.size = MosiAlertStyle.iconSize,
    this.glyphSize = MosiAlertStyle.glyphSize,
  });

  final MosiAlertKind kind;
  final double size;
  final double glyphSize;

  @override
  Widget build(BuildContext context) {
    final glyph = CustomPaint(
      size: Size.square(glyphSize),
      painter: _AlertGlyphPainter(kind),
    );
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: kind.color, shape: BoxShape.circle),
      child: kind == MosiAlertKind.working ? _Spin(child: glyph) : glyph,
    );
  }
}

class _Spin extends StatefulWidget {
  const _Spin({required this.child});

  final Widget child;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RotationTransition(turns: _turn, child: widget.child);
}

/// 24×24 좌표로 그린 알림 그림입니다.
class _AlertGlyphPainter extends CustomPainter {
  const _AlertGlyphPainter(this.kind);

  final MosiAlertKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = MosiAlertStyle.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final dot = Paint()..color = MosiAlertStyle.surface;
    switch (kind) {
      case MosiAlertKind.done:
        canvas.drawPath(
          Path()
            ..moveTo(6, 12.6)
            ..lineTo(10.1, 16.7)
            ..lineTo(18.2, 8),
          line,
        );
      case MosiAlertKind.news:
        canvas
          ..drawLine(const Offset(12, 11.2), const Offset(12, 16.8), line)
          ..drawCircle(const Offset(12, 7.4), 1.5, dot);
      case MosiAlertKind.failed:
        canvas
          ..drawLine(const Offset(12, 6.6), const Offset(12, 13), line)
          ..drawCircle(const Offset(12, 17), 1.5, dot);
      case MosiAlertKind.unstable || MosiAlertKind.offline:
        const center = Offset(12, 17.6);
        for (final radius in const [10.4, 6.0]) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: radius),
            -math.pi * .75,
            math.pi * .5,
            false,
            line,
          );
        }
        canvas.drawCircle(center, 1.5, dot);
        if (kind == MosiAlertKind.offline) {
          canvas.drawLine(const Offset(5, 5), const Offset(19, 19), line);
        }
      case MosiAlertKind.working:
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(12, 12), radius: 7.5),
          -math.pi / 2,
          math.pi * 1.5,
          false,
          line,
        );
    }
  }

  @override
  bool shouldRepaint(_AlertGlyphPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

/// 가운데 자리는 하나입니다. 여러 곳이 동시에 알리면 가장 급한 하나만 보입니다.
///
/// [rank]가 높은 쪽이 먼저이고, 같으면 나중에 연 쪽입니다.
class MosiAlertSlot {
  MosiAlertSlot({required this.rank, this.onChanged});

  final int Function() rank;
  final VoidCallback? onChanged;

  static final List<MosiAlertSlot> _open = [];

  void open() {
    if (_open.contains(this)) return;
    _open.add(this);
    _tell();
  }

  void close() {
    if (_open.remove(this)) _tell();
  }

  bool get isFront {
    MosiAlertSlot? front;
    var best = -1;
    for (final slot in _open) {
      final rank = slot.rank();
      if (rank < best) continue;
      best = rank;
      front = slot;
    }
    return identical(front, this);
  }

  /// 그리는 중에 다른 알림을 다시 그릴 수 없으므로 다음 프레임에 알립니다.
  void _tell() {
    if (_open.isEmpty) return;
    final others = [
      for (final slot in _open)
        if (!identical(slot, this) && slot.onChanged != null) slot,
    ];
    if (others.isEmpty) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        for (final slot in others) {
          if (_open.contains(slot)) slot.onChanged!();
        }
      })
      ..ensureVisualUpdate();
  }
}
