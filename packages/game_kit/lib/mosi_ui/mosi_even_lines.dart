import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// 여러 줄로 나뉜 글의 줄 길이를 비슷하게 맞춥니다.
///
/// 글은 칸을 가득 채운 뒤 남은 몇 글자만 마지막 줄로 내려갑니다. 여기서는 줄 수가
/// 늘지 않는 가장 좁은 폭을 찾아 그 폭으로 줄을 나눕니다. 차지하는 자리와 글자
/// 크기는 그대로라 둘레의 배치는 바뀌지 않습니다. `MosiText`가 알아서 씁니다.
class MosiEvenLines extends SingleChildRenderObjectWidget {
  const MosiEvenLines({
    super.key,
    required this.textAlign,
    required Widget super.child,
  });

  /// 좁힌 글을 원래 칸의 어느 쪽에 붙일지입니다. 글의 맞춤과 같은 값입니다.
  final TextAlign textAlign;

  /// 이보다 긴 글은 본문으로 보고 그대로 둡니다.
  static const maxLines = 6;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenLines(textAlign);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderEvenLines).textAlign = textAlign;
}

class _RenderEvenLines extends RenderShiftedBox {
  _RenderEvenLines(this._textAlign) : super(null);

  TextAlign _textAlign;
  set textAlign(TextAlign value) {
    if (_textAlign == value) return;
    _textAlign = value;
    markNeedsLayout();
  }

  static RenderParagraph? _paragraph(RenderObject? at) {
    if (at == null || at is RenderParagraph) return at as RenderParagraph?;
    RenderParagraph? found;
    at.visitChildren((child) => found ??= _paragraph(child));
    return found;
  }

  /// 줄 수를 지키면서 가장 좁힌 폭입니다. 손댈 필요가 없으면 null입니다.
  static double? _evenWidth(RenderParagraph text, double width) {
    if (!width.isFinite ||
        width <= 0 ||
        !text.softWrap ||
        text.textWidthBasis == TextWidthBasis.longestLine) {
      return null;
    }
    var plain = true;
    text.text.visitChildren((span) => plain = span is! PlaceholderSpan);
    if (!plain) return null;
    final painter = TextPainter(
      text: text.text,
      textDirection: text.textDirection,
      textScaler: text.textScaler,
      locale: text.locale,
      strutStyle: text.strutStyle,
      textHeightBehavior: text.textHeightBehavior,
    );
    int lines(double w) {
      painter.layout(maxWidth: w);
      return painter.computeLineMetrics().length;
    }

    try {
      final count = lines(width);
      if (count < 2 || count > (text.maxLines ?? MosiEvenLines.maxLines)) {
        return null;
      }
      if (count > MosiEvenLines.maxLines) return null;
      // 가장 긴 단어보다 좁히면 단어 가운데가 끊깁니다.
      var low = math.min(width, math.max(width / 2, painter.minIntrinsicWidth));
      if (lines(low) == count) return low.ceilToDouble();
      var high = width;
      while (high - low > 1) {
        final middle = (low + high) / 2;
        lines(middle) == count ? high = middle : low = middle;
      }
      return high;
    } finally {
      painter.dispose();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child?.getDryLayout(constraints) ?? constraints.smallest;

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child?.getDryBaseline(constraints, baseline);

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(child.size);
    final data = child.parentData! as BoxParentData..offset = Offset.zero;
    final text = _paragraph(child);
    final even = text == null ? null : _evenWidth(text, constraints.maxWidth);
    if (text == null || even == null || even >= constraints.maxWidth) return;
    child.layout(
      BoxConstraints(maxWidth: even, maxHeight: constraints.maxHeight),
      parentUsesSize: true,
    );
    final left = text.textDirection == TextDirection.ltr;
    final room = size.width - child.size.width;
    data.offset = Offset(switch (_textAlign) {
      TextAlign.center => room / 2,
      TextAlign.left => 0,
      TextAlign.right => room,
      TextAlign.end => left ? room : 0,
      TextAlign.start || TextAlign.justify => left ? 0 : room,
    }, 0);
  }
}
