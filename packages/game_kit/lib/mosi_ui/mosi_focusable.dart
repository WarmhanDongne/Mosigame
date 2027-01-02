// [mosi_focusable.dart] 는 리모컨과 키보드로 화면을 조작하게 하는 파일이다.
//
// - [Package] : 게임 공통 기반
// - [Widget] : 고를 수 있는 자리([MosiFocusable])와 앱 전체의 리모컨 받기([MosiRemoteControl])
//
// 손으로 누르는 기기에서는 테두리가 보이지 않습니다. 방향키를 누르는 순간부터 보입니다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_kit/core/layout/device_layout.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:game_kit/mosi_ui/mosi_ui_style.dart';

/// 방향키로 옮겨 와 확인을 누를 수 있는 자리입니다. 고른 자리에는 테두리가 생깁니다.
class MosiFocusable extends StatefulWidget {
  const MosiFocusable({
    super.key,
    required this.onPressed,
    required this.child,
    this.focusNode,
    this.autofocus = false,
    this.onArrow,
  });

  /// null이면 고를 수 없습니다.
  final VoidCallback? onPressed;
  final Widget child;
  final FocusNode? focusNode;
  final bool autofocus;

  /// 방향키를 먼저 받습니다. false를 돌려주면 그쪽의 다음 자리로 옮겨 갑니다.
  final bool Function(TraversalDirection direction)? onArrow;

  @override
  State<MosiFocusable> createState() => _MosiFocusableState();
}

class _MosiFocusableState extends State<MosiFocusable> {
  bool _shown = false;

  void _arrow(DirectionalFocusIntent intent) {
    if (widget.onArrow!(intent.direction)) return;
    FocusManager.instance.primaryFocus?.focusInDirection(intent.direction);
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.onPressed != null,
    focusNode: widget.focusNode,
    autofocus: widget.autofocus,
    // 이름과 누르기는 부르는 쪽의 Semantics가 맡습니다.
    includeFocusSemantics: false,
    onShowFocusHighlight: (shown) => setState(() => _shown = shown),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => widget.onPressed?.call(),
      ),
      if (widget.onArrow != null)
        DirectionalFocusIntent: CallbackAction<DirectionalFocusIntent>(
          onInvoke: _arrow,
        ),
    },
    child: CustomPaint(
      foregroundPainter: _shown
          ? _FocusRing(MosiColorTheme.of(context).focus)
          : null,
      child: widget.child,
    ),
  );
}

/// 어떤 바탕에서도 보이게 흰 줄 안에 강조색 줄을 겹친 테두리입니다.
class _FocusRing extends CustomPainter {
  const _FocusRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(MosiUiStyle.focusGap),
      const Radius.circular(MosiUiStyle.focusRadius),
    );
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..drawRRect(
        shape,
        line
          ..color = MosiColors.white
          ..strokeWidth = MosiUiStyle.focusWidth * 2,
      )
      ..drawRRect(
        shape,
        line
          ..color = color
          ..strokeWidth = MosiUiStyle.focusWidth,
      );
  }

  @override
  bool shouldRepaint(_FocusRing old) => old.color != color;
}

/// 앱 전체를 감싸 리모컨을 받습니다.
///
/// 화면이나 팝업이 막 바뀌어 고른 것이 없을 때는 첫 키가 첫 번째 자리를 고릅니다.
/// 그래서 무엇이 골라졌는지 보기 전에 확인이 눌리지 않습니다.
class MosiRemoteControl extends StatefulWidget {
  const MosiRemoteControl({super.key, required this.child});

  final Widget child;

  /// 리모컨이나 키보드로 조작하는 중인지입니다.
  static bool get active =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  /// 지금 화면에서 고른 자리가 없는지입니다.
  static bool get idle => switch (FocusManager.instance.primaryFocus) {
    null || FocusScopeNode() => true,
    _ => false,
  };

  @override
  State<MosiRemoteControl> createState() => _MosiRemoteControlState();
}

class _MosiRemoteControlState extends State<MosiRemoteControl> {
  static final _keys = {
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.select,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.gameButtonA,
  };

  @override
  void initState() {
    super.initState();
    if (!DeviceLayout.isTv) return;
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent ||
        !_keys.contains(event.logicalKey) ||
        !MosiRemoteControl.idle) {
      return KeyEventResult.ignored;
    }
    final moved = FocusManager.instance.primaryFocus?.nextFocus() ?? false;
    return moved ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final child = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: widget.child,
    );
    if (!DeviceLayout.isTv) return child;
    // 위아래 키가 소리 크기 막대에 갇히지 않고 다음 자리로 넘어갑니다.
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(navigationMode: NavigationMode.directional),
      child: child,
    );
  }
}
