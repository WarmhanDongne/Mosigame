import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_design.dart';
import 'package:project00/platform/localization/platform_localizations.dart';
import 'package:project00/platform/theme/platform_paints.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';
import 'package:project00/platform/theme/platform_ui_effects.dart';

// [platform_popover.dart] 는 버튼을 누른 자리에 붙어 펼쳐지는 말풍선 창이다.
//
// 프로필 메뉴와 언어 선택이 같은 모양(흰 말풍선 · 잉크 테두리 · 아래 그림자 ·
// 뾰족한 꼬리)과 같은 방향 규칙을 씁니다.
// - 버튼이 화면 왼쪽 절반에 있으면(태블릿 로비 왼쪽 줄) 버튼 오른쪽 옆에
//   열리고, 꼬리가 왼쪽에서 버튼 가운데를 가리킵니다. 아래쪽을 버튼 아래쪽에
//   맞춰 위로 자랍니다.
// - 오른쪽 절반에 있으면(휴대폰 머리줄) 버튼 아래에 열리고, 꼬리가 위에서
//   버튼 가운데를 가리킵니다. 오른쪽 끝을 버튼 오른쪽 끝에 맞춥니다.

/// 말풍선 꼬리가 붙는 변입니다.
enum PlatformPopoverTail { top, left }

/// 누른 버튼([context]) 자리에서 원으로 퍼지며 말풍선 창을 엽니다.
///
/// [builder]는 버튼의 화면 위치(`anchor`)를 받아 [PlatformAnchoredPopover]로
/// 감싼 창을 돌려줍니다. 창 위젯이 직접 위치를 정하므로 미리보기·테스트에서
/// 창만 따로 띄워도 같은 자리에 놓입니다.
Future<T?> showPlatformPopover<T>({
  required BuildContext context,
  required Widget Function(BuildContext context, Rect? anchor) builder,
  bool animate = true,
}) {
  final media = MediaQuery.of(context);
  final measuredAnchor = mosiOriginOf(context);
  // 버튼이 아니라 화면 전체 context에서 직접 연 경우에는 버튼 위치로
  // 오인하지 않고 공용 오른쪽 위 기본 위치를 사용합니다.
  final anchor =
      measuredAnchor != null &&
          measuredAnchor.height <=
              PlatformUiDimensions.lobbyPopoverMaxAnchorHeight
      ? measuredAnchor
      : null;
  return showMosiRippleDialog<T>(
    context: context,
    origin:
        anchor?.center ?? Offset(media.size.width - 44, media.padding.top + 44),
    barrierLabel: context.l10n.close,
    animate: animate,
    barrierColor: PlatformPaints.resolve(
      MosiColorTheme.of(context),
      PlatformPaints.navyAlpha8C,
    ),
    builder: (dialogContext) => builder(dialogContext, anchor),
  );
}

/// [anchor] 버튼 옆(또는 아래)에 [PlatformPopoverBubble]을 놓는 전체 화면 틀입니다.
class PlatformAnchoredPopover extends StatelessWidget {
  const PlatformAnchoredPopover({
    super.key,
    required this.anchor,
    required this.width,
    required this.child,
    this.label,
  });

  /// 창을 연 버튼의 화면 위치입니다. 없으면 오른쪽 위 머리줄 자리에 붙습니다.
  final Rect? anchor;
  final double width;
  final Widget child;
  final String? label;

  /// 화면 가장자리와 말풍선 사이에 남기는 최소 여백입니다.
  static const double edge = 16;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final gap = PlatformUiDimensions.lobbyPopoverGap;
    final button =
        anchor ??
        Rect.fromLTWH(
          screen.width - edge - 44,
          media.padding.top + edge,
          44,
          44,
        );
    final besideButton = button.center.dx < screen.width / 2;
    final safeTop = media.padding.top + edge;
    final safeBottom = screen.height - media.padding.bottom - edge;
    final Widget positioned;
    if (besideButton) {
      final left = button.right + gap;
      final bubbleWidth = math.max(
        0.0,
        math.min(width, screen.width - left - edge),
      );
      final opensDownward = button.center.dy < (safeTop + safeBottom) / 2;
      if (opensDownward) {
        final top = math.max(safeTop, button.top - gap);
        positioned = Positioned(
          left: left,
          top: top,
          width: bubbleWidth,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max(0, safeBottom - top),
            ),
            child: PlatformPopoverBubble(
              tail: PlatformPopoverTail.left,
              tailOffsetFromStart: button.center.dy - top,
              child: child,
            ),
          ),
        );
      } else {
        final bottom = math.max(
          media.padding.bottom + edge,
          screen.height - button.bottom,
        );
        positioned = Positioned(
          left: left,
          bottom: bottom,
          width: bubbleWidth,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.max(0, screen.height - bottom - safeTop),
            ),
            child: PlatformPopoverBubble(
              tail: PlatformPopoverTail.left,
              // 말풍선 아래쪽에서 버튼 가운데까지의 거리입니다.
              tailOffsetFromEnd: screen.height - bottom - button.center.dy,
              child: child,
            ),
          ),
        );
      }
    } else {
      final right = math.max(edge, screen.width - button.right);
      final bubbleWidth = math.max(
        0.0,
        math.min(width, screen.width - right - edge),
      );
      final top = button.bottom + gap;
      positioned = Positioned(
        top: top,
        right: right,
        width: bubbleWidth,
        child: PlatformPopoverBubble(
          tail: PlatformPopoverTail.top,
          // 말풍선 오른쪽 끝에서 버튼 가운데까지의 거리입니다.
          tailOffsetFromEnd: screen.width - right - button.center.dx,
          child: child,
        ),
      );
    }
    return Semantics(
      scopesRoute: true,
      namesRoute: label != null,
      explicitChildNodes: true,
      label: label,
      child: Stack(children: [positioned]),
    );
  }
}

/// 흰 말풍선 모양입니다: 잉크 테두리, 아래 그림자, 뾰족한 꼬리.
///
/// 내용은 둥근 모서리 밖으로 나가지 않게 잘라 냅니다.
class PlatformPopoverBubble extends StatelessWidget {
  const PlatformPopoverBubble({
    super.key,
    required this.child,
    this.tail = PlatformPopoverTail.top,
    this.tailOffsetFromEnd,
    this.tailOffsetFromStart,
  });

  final Widget child;
  final PlatformPopoverTail tail;

  /// 꼬리 가운데가 [tail] 변의 끝(위쪽 꼬리는 오른쪽 끝, 왼쪽 꼬리는
  /// 아래쪽 끝)에서 떨어진 거리입니다. 없으면 [tailInset] 자리에 둡니다.
  final double? tailOffsetFromEnd;

  /// 왼쪽 꼬리 가운데가 말풍선 위쪽에서 떨어진 거리입니다. 위쪽 화면에서
  /// 아래로 여는 말풍선이 누른 버튼을 가리킬 때 사용합니다.
  final double? tailOffsetFromStart;

  static const double radius = 20;
  static const double borderWidth = 3;
  static const double tailSize = 16;

  /// 꼬리가 둥근 모서리에 걸리지 않도록 끝에서 띄우는 최소 거리입니다.
  static const double tailInset = 26;

  @override
  Widget build(BuildContext context) {
    final ink = context.mosiColor(MosiColors.ink);
    final white = context.mosiColor(MosiColors.white);
    final side = BorderSide(color: ink, width: borderWidth);
    final tailCenter = math.max(tailInset, tailOffsetFromEnd ?? tailInset);
    // 꼬리는 네모를 45° 돌려 만들고, 바깥으로 나온 두 변에만 테두리를 그립니다.
    // (돌리면 왼쪽+위 변이 위쪽 꼭짓점, 왼쪽+아래 변이 왼쪽 꼭짓점이 됩니다.)
    final square = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: tailSize,
        height: tailSize,
        decoration: BoxDecoration(
          color: white,
          border: tail == PlatformPopoverTail.top
              ? Border(left: side, top: side)
              : Border(left: side, bottom: side),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(radius),
            border: Border.fromBorderSide(side),
            boxShadow: [
              BoxShadow(color: ink, offset: PlatformUiEffects.shadow0x7),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - borderWidth),
            child: child,
          ),
        ),
        if (tail == PlatformPopoverTail.top)
          Positioned(
            top: -tailSize / 2 - 1,
            right: tailCenter - tailSize / 2,
            child: square,
          )
        else if (tailOffsetFromStart != null)
          Positioned(
            left: -tailSize / 2 - 1,
            top: math.max(tailInset, tailOffsetFromStart!) - tailSize / 2,
            child: square,
          )
        else
          Positioned(
            left: -tailSize / 2 - 1,
            bottom: tailCenter - tailSize / 2,
            child: square,
          ),
      ],
    );
  }
}
