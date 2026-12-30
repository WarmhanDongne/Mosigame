import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:project00/platform/theme/platform_ui_dimensions.dart';

/// 세로·분할 화면에서 본문과 방 패널을 이어 주는 스크롤 영역입니다.
const tabletLobbyStackedScrollKey = ValueKey('tablet-lobby-stacked-scroll');

/// 선반과 상세가 공유하는 틀입니다. 본문이 바뀌어도 방 패널은 같은 위치에 남습니다.
///
/// 왼쪽 세로 줄([rail]) → 머리줄과 본문 → 방 패널 순서로 놓습니다. 머리줄은
/// 본문 위에만 있으므로 방 패널은 화면 위쪽 여백까지 채웁니다.
class TabletLobbyLayout extends StatelessWidget {
  const TabletLobbyLayout({
    super.key,
    this.header,
    required this.content,
    required this.roomPanel,
    this.rail,
    this.corner,
    this.prototype = false,
  });

  /// 본문 위 머리줄입니다. 왼쪽 줄에 로고가 있는 선반 화면에서는 비웁니다.
  final Widget? header;
  final Widget content;
  final Widget roomPanel;

  /// 본문 왼쪽 위에 얹는 위젯입니다(로고 메뉴). 자리를 차지하지 않고 본문
  /// 위에 겹쳐 놓입니다.
  final Widget? corner;

  /// 새 태블릿 시안처럼 본문이 화면 전체를 소유하는 모드입니다. 기존
  /// 선반·방 패널 분할은 상세 화면과 구버전 호출부에서 그대로 유지합니다.
  final bool prototype;

  /// 왼쪽 세로 줄입니다. 화면 왼쪽 끝에 위아래로 꽉 차게 붙습니다.
  /// 작은 화면이면 `compact`가 참이고, `inset`은 본문 바깥 여백(줄 안
  /// 위아래 여백을 본문과 맞출 때 씁니다)입니다.
  final Widget Function(BuildContext context, bool compact, double inset)? rail;

  /// 왼쪽 줄 판의 폭입니다(아이콘 + 좌우 안쪽 여백 + 테두리).
  static double railExtent({required bool compact}) =>
      PlatformUiDimensions.tabletLobbyRailIconSize +
      PlatformUiDimensions.tabletLobbyRailSidePadding * 2 +
      PlatformUiDimensions.tabletLobbyRailBorderWidth;

  @override
  Widget build(BuildContext context) {
    if (prototype) return content;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 1000 || constraints.maxHeight < 700;
        final padding = compact ? 16.0 : 32.0;
        final safeBottom = MediaQuery.paddingOf(context).bottom;
        final gap = compact ? 16.0 : 32.0;
        final availableWidth = constraints.maxWidth - padding * 2;
        // 방 패널 폭: QR(206·162) 둘레에 작은 간격을 두고 플레이어 줄이 들어가는 폭입니다.
        final roomPanelWidth = compact ? 264.0 : 300.0;
        // 기기 폭 자체가 아니라 방 패널을 뺀 뒤 본문이 실제로 쓸 수 있는
        // 폭으로 좌우/상하 배치를 결정합니다. 세로·분할 화면에서 상세
        // 화면이 지나치게 좁아지는 것을 막습니다.
        final railWidth = rail == null ? 0.0 : railExtent(compact: compact);
        final contentWidth = availableWidth - railWidth - roomPanelWidth - gap;
        final stacked = contentWidth < 520;
        Widget withHeader(Widget body) => header == null
            ? body
            : Column(
                children: [
                  header!,
                  SizedBox(height: gap),
                  Expanded(child: body),
                ],
              );
        final cornered = corner == null
            ? content
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: content),
                  Positioned(left: 0, top: 0, child: corner!),
                ],
              );
        final Widget main;
        if (stacked) {
          main = Padding(
            padding: EdgeInsets.fromLTRB(
              padding,
              padding,
              padding,
              padding + safeBottom,
            ),
            child: LayoutBuilder(
              builder: (context, viewport) {
                final contentHeight = math.max(
                  440.0,
                  math.min(620.0, viewport.maxHeight * .62),
                );
                final roomHeight = math.max(
                  480.0,
                  math.min(650.0, viewport.maxHeight * .68),
                );
                return SingleChildScrollView(
                  key: tabletLobbyStackedScrollKey,
                  child: Column(
                    children: [
                      SizedBox(
                        height: contentHeight,
                        child: withHeader(cornered),
                      ),
                      SizedBox(height: gap),
                      SizedBox(height: roomHeight, child: roomPanel),
                    ],
                  ),
                );
              },
            ),
          );
        } else {
          // 넓은 화면은 방 패널을 화면 오른쪽 끝에 위아래로 꽉 차게 붙입니다.
          // 패널은 [TabletLobbyRoomSlot]을 보고 흰 카드 대신 판으로 그립니다.
          main = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    rail == null ? padding : gap,
                    padding,
                    gap,
                    padding + safeBottom,
                  ),
                  child: withHeader(cornered),
                ),
              ),
              SizedBox(
                width: roomPanelWidth + padding,
                child: TabletLobbyRoomSlot(
                  edge: true,
                  padding: EdgeInsets.fromLTRB(
                    TabletLobbyRoomSlot.sidePadding,
                    padding,
                    TabletLobbyRoomSlot.sidePadding,
                    padding + safeBottom,
                  ),
                  child: roomPanel,
                ),
              ),
            ],
          );
        }
        if (rail == null) return main;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: railWidth, child: rail!(context, compact, padding)),
            Expanded(child: main),
          ],
        );
      },
    );
  }
}

/// 방 패널이 놓인 자리입니다. [edge]면 화면 오른쪽 끝에 붙은 판 자리이고,
/// 패널은 흰 카드 대신 판으로 그리며 [padding]을 안쪽 여백으로 씁니다.
class TabletLobbyRoomSlot extends InheritedWidget {
  const TabletLobbyRoomSlot({
    super.key,
    required this.edge,
    required this.padding,
    required super.child,
  });

  final bool edge;
  final EdgeInsets padding;

  /// 판 안 좌우 여백입니다(흰 카드 안 여백과 같습니다).
  static const double sidePadding = 20;

  static TabletLobbyRoomSlot? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabletLobbyRoomSlot>();

  @override
  bool updateShouldNotify(TabletLobbyRoomSlot oldWidget) =>
      edge != oldWidget.edge || padding != oldWidget.padding;
}
