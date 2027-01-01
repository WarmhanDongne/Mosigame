// [sort_menu.dart] 는 ELEVEN 휴대폰 손패의 “정렬” 버튼 파일이다.
//
// - [Package] : ELEVEN
// - [Widget] : 누르면 옆으로 숫자순·색깔순·내 순서가 펼쳐지는 버튼
//
// 펼쳐졌는지만 스스로 기억하고, 고른 정렬은 화면이 가진다. 시안 SortLab3의 7번이다.

// ========================[ import ]==========================
import 'package:flutter/material.dart';
import 'package:game_eleven/game_copy.dart';
import 'package:game_eleven/phone/providers/hand_order.dart';
import 'package:game_eleven/shared/noir/noir_motion.dart';
import 'package:game_eleven/shared/noir/noir_text.dart';
import 'package:game_eleven/shared/noir/noir_tokens.dart';
import 'package:game_kit/mosi_ui/mosi_pressable.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';

// ============================================================

class ElevenSortMenu extends StatefulWidget {
  const ElevenSortMenu({
    super.key,
    required this.order,
    required this.onChanged,
  });

  final ElevenHandOrder order;
  final ValueChanged<ElevenHandOrder> onChanged;

  @override
  State<ElevenSortMenu> createState() => _ElevenSortMenuState();
}

class _ElevenSortMenuState extends State<ElevenSortMenu> {
  bool _open = false;

  void _setOpen(bool open) {
    if (_open != open) setState(() => _open = open);
  }

  void _pick(ElevenHandSort sort) {
    _setOpen(false);
    widget.onChanged(widget.order.by(sort));
  }

  static String _name(ElevenHandSort sort) => switch (sort) {
    ElevenHandSort.number => ElevenScreenCopy.sortNumber,
    ElevenHandSort.color => ElevenScreenCopy.sortColor,
    ElevenHandSort.mine => ElevenScreenCopy.sortMine,
  };

  @override
  Widget build(BuildContext context) {
    const area = ElevenRoomLayout.sortArea;
    // 바깥을 누르면 접는다. 그 누르기는 그대로 전해져 타일을 바로 고를 수 있다.
    return TapRegion(
      onTapOutside: _open ? (_) => _setOpen(false) : null,
      child: SizedBox.fromSize(
        size: area.size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: ElevenRoomLayout.sort.left - area.left,
              top: ElevenRoomLayout.sort.top - area.top,
              child: _button(),
            ),
            if (_open)
              Positioned.fromRect(
                rect: ElevenRoomLayout.sortPanel.shift(-area.topLeft),
                child: _panel(context),
              ),
          ],
        ),
      ),
    );
  }

  Widget _button() {
    const size = ElevenRoomLayout.sort;
    final ink = _open ? ElevenRoomColors.button : ElevenRoomColors.whiteText;
    return Semantics(
      expanded: _open,
      child: MosiSurfaceButton(
        key: const ValueKey('eleven-phone-sort'),
        onPressed: () => _setOpen(!_open),
        semanticLabel: ElevenScreenCopy.sortSemantics(_name(widget.order.sort)),
        background: _open
            ? ElevenRoomColors.whiteText
            : ElevenRoomColors.button,
        borderColor: ElevenRoomColors.buttonLine,
        shadowColor: ElevenRoomColors.buttonLine,
        width: size.width,
        height: size.height,
        radius: ElevenRoomLayout.sortRadius,
        borderWidth: ElevenNoirBorder.regular,
        shadowDepth: ElevenRoomLayout.buttonDepth,
        shadowStraightDown: true,
        held: _open,
        child: _Face(
          icon: CustomPaint(
            size: const Size(28, 20),
            painter: _ArrowsIcon(ink),
          ),
          label: ElevenScreenCopy.sort,
          ink: ink,
        ),
      ),
    );
  }

  Widget _panel(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : ElevenRoomMotion.sortOpen,
    curve: ElevenRoomMotion.sortCurve,
    builder: (context, shown, child) => Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(ElevenRoomMotion.sortSlide * (shown - 1), 0),
        child: Transform.scale(
          scale: ElevenEase.mix(ElevenRoomMotion.sortScale, 1, shown),
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
    ),
    child: DecoratedBox(
      key: const ValueKey('eleven-phone-sort-panel'),
      decoration: BoxDecoration(
        color: ElevenRoomColors.button,
        borderRadius: BorderRadius.circular(ElevenRoomLayout.sortPanelRadius),
        border: Border.all(
          color: ElevenRoomColors.buttonLine,
          width: ElevenNoirBorder.regular,
        ),
        boxShadow: const [
          BoxShadow(
            color: ElevenRoomColors.panelShadow,
            offset: ElevenRoomLayout.sortPanelShadow,
            blurRadius: ElevenRoomLayout.sortPanelBlur,
          ),
          BoxShadow(
            color: ElevenRoomColors.buttonLine,
            offset: Offset(0, ElevenRoomLayout.buttonDepth),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: ElevenRoomLayout.sortOptionGap,
        children: [
          for (final sort in const [
            ElevenHandSort.number,
            ElevenHandSort.color,
            ElevenHandSort.mine,
          ])
            _option(sort),
        ],
      ),
    ),
  );

  Widget _option(ElevenHandSort sort) {
    final on = widget.order.sort == sort;
    final ink = on ? ElevenRoomColors.button : ElevenRoomColors.whiteText;
    final name = _name(sort);
    return Semantics(
      selected: on,
      child: MosiPressable(
        key: ValueKey('eleven-phone-sort-${sort.name}'),
        onPressed: () => _pick(sort),
        semanticLabel: name,
        builder: (context, pressed) => Container(
          width: ElevenRoomLayout.sortOption.width,
          height: ElevenRoomLayout.sortOption.height,
          decoration: BoxDecoration(
            color: on ? ElevenRoomColors.whiteText : null,
            borderRadius: BorderRadius.circular(
              ElevenRoomLayout.sortOptionRadius,
            ),
          ),
          child: _Face(
            icon: switch (sort) {
              ElevenHandSort.number => MosiText(
                '123',
                style: ElevenNoirText.number(
                  19,
                  color: ink,
                  letterSpacing: 1,
                  height: 1,
                ),
              ),
              ElevenHandSort.color => CustomPaint(
                size: const Size(30, 18),
                painter: _SortIcon(ink, mine: false),
              ),
              ElevenHandSort.mine => CustomPaint(
                size: const Size(38, 18),
                painter: _SortIcon(ink, mine: true),
              ),
            },
            label: name,
            ink: ink,
          ),
        ),
      ),
    );
  }
}

/// 그림 아래에 이름이 붙은 버튼 속입니다.
class _Face extends StatelessWidget {
  const _Face({required this.icon, required this.label, required this.ink});

  final Widget icon;
  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      SizedBox(height: 20, child: Center(child: icon)),
      const SizedBox(height: 2),
      MosiText(
        label,
        maxLines: 1,
        style: ElevenNoirText.body(
          13,
          weight: FontWeight.w900,
          color: ink,
          height: 1.15,
        ),
      ),
    ],
  );
}

Paint _line(Color ink, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = ink;

/// “정렬” 버튼 그림: 위로 가는 화살표와 아래로 가는 화살표.
class _ArrowsIcon extends CustomPainter {
  const _ArrowsIcon(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(8, 17)
      ..lineTo(8, 3)
      ..moveTo(3.5, 7.5)
      ..lineTo(8, 3)
      ..lineTo(12.5, 7.5)
      ..moveTo(20, 3)
      ..lineTo(20, 17)
      ..moveTo(15.5, 12.5)
      ..lineTo(20, 17)
      ..lineTo(24.5, 12.5),
    _line(ink, 2.6),
  );

  @override
  bool shouldRepaint(_ArrowsIcon old) => old.ink != ink;
}

/// 정렬 종류 그림: 흑·백 두 칸, 또는 좌우로 옮기는 타일.
class _SortIcon extends CustomPainter {
  const _SortIcon(this.ink, {required this.mine});

  final Color ink;
  final bool mine;

  @override
  void paint(Canvas canvas, Size size) {
    RRect box(double left, double top, double width, double height) =>
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, width, height),
          const Radius.circular(ElevenRoomLayout.sortGlyphRadius),
        );
    if (mine) {
      final line = _line(ink, 2.2);
      canvas
        ..drawPath(
          Path()
            ..moveTo(8, 5)
            ..lineTo(4, 9)
            ..lineTo(8, 13)
            ..moveTo(30, 5)
            ..lineTo(34, 9)
            ..lineTo(30, 13),
          line,
        )
        ..drawRRect(box(13.5, 1.5, 11, 15), line);
      return;
    }
    final line = _line(ink, 1.5);
    for (final (left, fill) in const [
      (.8, ElevenRoomColors.whiteText),
      (17.2, ElevenRoomColors.white),
    ]) {
      final tile = box(left, .8, 12, 16.4);
      canvas
        ..drawRRect(tile, Paint()..color = fill)
        ..drawRRect(tile, line);
    }
  }

  @override
  bool shouldRepaint(_SortIcon old) => old.ink != ink || old.mine != mine;
}
