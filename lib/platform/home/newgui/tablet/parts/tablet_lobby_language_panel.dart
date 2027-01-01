import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:game_kit/mosi_ui/mosi_text.dart';
import 'package:project00/platform/home/newgui/common/lobby_canvas.dart';
import 'package:project00/platform/home/newgui/common/lobby_controls.dart';
import 'package:project00/platform/home/newgui/common/lobby_models.dart';
import 'package:project00/platform/home/newgui/common/lobby_strings.dart';
import 'package:project00/platform/theme/lobby_prototype_style.dart';

/// 구 위에 뜨는 언어 선택 판입니다.
class TabletLobbyLanguagePanel extends StatelessWidget {
  const TabletLobbyLanguagePanel({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<LobbyLanguageOption> options;
  final String selected;
  final ValueChanged<LobbyLanguageOption> onSelect;

  /// 네 언어의 목록이 모두 들어가는 카드 한 변입니다.
  static const double _contentSize = 560;

  @override
  Widget build(BuildContext context) {
    final m = LobbyMetrics.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    // 카드 크기는 구가 정합니다. 화면이 커서 글이 카드보다 커지면 넓게 그린 뒤
    // 통째로 줄여 담습니다.
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        child: SizedBox.square(
          dimension: math.max(box.maxWidth, m.px(_contentSize)),
          child: Container(
            padding: EdgeInsets.all(m.px(28)),
            decoration: BoxDecoration(
              color: LobbyProtoStyle.surfaceA(.96),
              borderRadius: BorderRadius.circular(m.px(28)),
              border: Border.all(color: LobbyProtoStyle.border),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: LobbyProtoStyle.primaryA(.12),
                  blurRadius: m.px(36),
                  offset: Offset(0, m.px(12)),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MosiText(
                  TabletLobbyText.lang,
                  style: LobbyProtoStyle.text(
                    m.px(24),
                    weight: FontWeight.w900,
                    locale: locale,
                  ),
                ),
                SizedBox(height: m.px(2)),
                MosiText(
                  TabletLobbyText.langSub,
                  style: LobbyProtoStyle.text(
                    m.px(14),
                    color: LobbyProtoStyle.textMuted,
                    locale: locale,
                  ),
                ),
                SizedBox(height: m.px(14)),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      for (final option in options)
                        LobbyLanguageTile(
                          option: option,
                          selected: option.code == selected,
                          onPressed: () => onSelect(option),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
