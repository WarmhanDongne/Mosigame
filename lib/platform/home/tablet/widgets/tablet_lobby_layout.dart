import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 세로·분할 화면에서 본문과 방 패널을 이어 주는 스크롤 영역입니다.
const tabletLobbyStackedScrollKey = ValueKey('tablet-lobby-stacked-scroll');

/// 선반과 상세가 공유하는 틀입니다. 본문이 바뀌어도 방 패널은 같은 위치에 남습니다.
class TabletLobbyLayout extends StatelessWidget {
  const TabletLobbyLayout({
    super.key,
    required this.header,
    required this.content,
    required this.roomPanel,
  });

  final Widget header;
  final Widget content;
  final Widget roomPanel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 1000 || constraints.maxHeight < 700;
        final padding = compact ? 16.0 : 32.0;
        final gap = compact ? 16.0 : 32.0;
        final availableWidth = constraints.maxWidth - padding * 2;
        // 방 패널 폭: QR(206·162) 둘레에 작은 간격을 두고 플레이어 줄이 들어가는 폭입니다.
        final roomPanelWidth = compact ? 264.0 : 300.0;
        // 기기 폭 자체가 아니라 방 패널을 뺀 뒤 본문이 실제로 쓸 수 있는
        // 폭으로 좌우/상하 배치를 결정합니다. 세로·분할 화면에서 상세
        // 화면이 지나치게 좁아지는 것을 막습니다.
        final contentWidth = availableWidth - roomPanelWidth - gap;
        final stacked = contentWidth < 520;
        return Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            children: [
              header,
              SizedBox(height: gap),
              Expanded(
                child: stacked
                    ? LayoutBuilder(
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
                                SizedBox(height: contentHeight, child: content),
                                SizedBox(height: gap),
                                SizedBox(height: roomHeight, child: roomPanel),
                              ],
                            ),
                          );
                        },
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: content),
                          SizedBox(width: gap),
                          SizedBox(width: roomPanelWidth, child: roomPanel),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
